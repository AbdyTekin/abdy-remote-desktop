// winsock2.h has to come before windows.h, which the own header includes.
#include <winsock2.h>
#include <ws2ipdef.h>

#include "system_info.h"

#include <endpointvolume.h>
#include <iphlpapi.h>
#include <mmdeviceapi.h>
#include <netioapi.h>
#include <ntddndis.h>
#include <wrl/client.h>

#include <algorithm>
#include <cstdio>

using flutter::EncodableList;
using flutter::EncodableMap;
using flutter::EncodableValue;
using Microsoft::WRL::ComPtr;

namespace {

uint64_t ToUint64(const FILETIME& time) {
  return (static_cast<uint64_t>(time.dwHighDateTime) << 32) | time.dwLowDateTime;
}

void Put(EncodableMap* map, const char* key, uint64_t value) {
  (*map)[EncodableValue(key)] = EncodableValue(static_cast<int64_t>(value));
}

bool IsUsable(const MIB_IF_ROW2& row) {
  return row.InterfaceAndOperStatusFlags.HardwareInterface &&
         row.OperStatus == IfOperStatusUp && row.MediaConnectState == MediaConnectStateConnected &&
         (row.Type == IF_TYPE_ETHERNET_CSMACD || row.Type == IF_TYPE_IEEE80211);
}

// The adapter that carries the traffic. A VPN such as Tailscale can own the default
// route, so a virtual adapter is replaced with the physical one below it.
bool FindActiveInterface(MIB_IF_ROW2* result) {
  sockaddr_in target = {};
  target.sin_family = AF_INET;
  target.sin_addr.S_un.S_addr = 0x08080808;  // Only a routing table lookup, nothing is sent.
  DWORD index = 0;
  if (::GetBestInterfaceEx(reinterpret_cast<sockaddr*>(&target), &index) == NO_ERROR) {
    *result = {};
    result->InterfaceIndex = index;
    if (::GetIfEntry2(result) == NO_ERROR && IsUsable(*result)) return true;
  }
  PMIB_IF_TABLE2 table = nullptr;
  if (::GetIfTable2(&table) != NO_ERROR) return false;
  bool found = false;
  for (ULONG i = 0; i < table->NumEntries && !found; ++i) {
    if (IsUsable(table->Table[i])) {
      *result = table->Table[i];
      found = true;
    }
  }
  ::FreeMibTable(table);
  return found;
}

ComPtr<IAudioEndpointVolume> DefaultVolume() {
  ComPtr<IMMDeviceEnumerator> enumerator;
  ComPtr<IMMDevice> device;
  ComPtr<IAudioEndpointVolume> volume;
  if (FAILED(::CoCreateInstance(__uuidof(MMDeviceEnumerator), nullptr, CLSCTX_ALL,
                                IID_PPV_ARGS(&enumerator))) ||
      FAILED(enumerator->GetDefaultAudioEndpoint(eRender, eConsole, &device)) ||
      FAILED(device->Activate(__uuidof(IAudioEndpointVolume), CLSCTX_ALL, nullptr,
                              reinterpret_cast<void**>(volume.GetAddressOf())))) {
    return nullptr;
  }
  return volume;
}

}  // namespace

EncodableMap ReadSystemSnapshot() {
  EncodableMap map;

  FILETIME idle, kernel, user;
  if (::GetSystemTimes(&idle, &kernel, &user)) {
    // Kernel time includes idle time.
    Put(&map, "cpuIdle", ToUint64(idle));
    Put(&map, "cpuTotal", ToUint64(kernel) + ToUint64(user));
  }

  MEMORYSTATUSEX memory = {};
  memory.dwLength = sizeof(memory);
  if (::GlobalMemoryStatusEx(&memory)) {
    Put(&map, "memTotal", memory.ullTotalPhys);
    Put(&map, "memFree", memory.ullAvailPhys);
  }

  SYSTEM_POWER_STATUS power = {};
  if (::GetSystemPowerStatus(&power)) {
    map[EncodableValue("onAcPower")] = EncodableValue(power.ACLineStatus != 0);
    const bool has_battery = !(power.BatteryFlag & 128) && power.BatteryLifePercent <= 100;
    if (has_battery) {
      map[EncodableValue("batteryPercent")] =
          EncodableValue(static_cast<int64_t>(power.BatteryLifePercent));
    }
  }

  MIB_IF_ROW2 network = {};
  if (FindActiveInterface(&network)) {
    map[EncodableValue("network")] =
        EncodableValue(network.Type == IF_TYPE_IEEE80211 ? "wifi" : "ethernet");
    Put(&map, "networkId", network.InterfaceLuid.Value);
    Put(&map, "received", network.InOctets);
    Put(&map, "sent", network.OutOctets);
  }

  Put(&map, "uptimeMs", ::GetTickCount64());

  wchar_t windows_dir[MAX_PATH] = {};
  ULARGE_INTEGER free_bytes = {}, total_bytes = {};
  if (::GetSystemWindowsDirectoryW(windows_dir, MAX_PATH)) {
    windows_dir[3] = L'\0';  // Keeps "C:\".
    if (::GetDiskFreeSpaceExW(windows_dir, &free_bytes, &total_bytes, nullptr)) {
      Put(&map, "diskFree", free_bytes.QuadPart);
      Put(&map, "diskTotal", total_bytes.QuadPart);
    }
  }

  if (auto volume = DefaultVolume()) {
    float level = 0;
    BOOL muted = FALSE;
    if (SUCCEEDED(volume->GetMasterVolumeLevelScalar(&level)) &&
        SUCCEEDED(volume->GetMute(&muted))) {
      map[EncodableValue("volume")] = EncodableValue(static_cast<double>(level));
      map[EncodableValue("muted")] = EncodableValue(muted != FALSE);
    }
  }
  return map;
}

bool SetSystemVolume(double level) {
  auto volume = DefaultVolume();
  if (!volume) return false;
  const float clamped = static_cast<float>(std::clamp(level, 0.0, 1.0));
  if (FAILED(volume->SetMasterVolumeLevelScalar(clamped, nullptr))) return false;
  if (clamped > 0) volume->SetMute(FALSE, nullptr);
  return true;
}

EncodableList WiredMacAddresses() {
  EncodableList result;
  PMIB_IF_TABLE2 table = nullptr;
  if (::GetIfTable2(&table) != NO_ERROR) return result;
  for (ULONG i = 0; i < table->NumEntries && result.size() < 8; ++i) {
    const MIB_IF_ROW2& row = table->Table[i];
    // The physical medium separates real network cards from Bluetooth and VPN adapters
    // that also call themselves Ethernet.
    if (row.Type != IF_TYPE_ETHERNET_CSMACD || !row.InterfaceAndOperStatusFlags.HardwareInterface ||
        row.InterfaceAndOperStatusFlags.FilterInterface ||
        row.PhysicalMediumType != NdisPhysicalMedium802_3 || row.PhysicalAddressLength != 6) {
      continue;
    }
    char text[18];
    const UCHAR* mac = row.PermanentPhysicalAddress;
    std::snprintf(text, sizeof(text), "%02X:%02X:%02X:%02X:%02X:%02X", mac[0], mac[1], mac[2],
                  mac[3], mac[4], mac[5]);
    const EncodableValue value{std::string(text)};
    if (std::find(result.begin(), result.end(), value) == result.end()) result.push_back(value);
  }
  ::FreeMibTable(table);
  return result;
}

namespace {

struct NetworkWatch {
  HWND window;
  UINT message;
  HANDLE handle;
};

// Runs on a thread of the system, so it only passes the news on.
void WINAPI OnAddressChange(void* context, MIB_UNICASTIPADDRESS_ROW*, MIB_NOTIFICATION_TYPE type) {
  const auto* watch = static_cast<NetworkWatch*>(context);
  // Lifetimes and the like change all the time.
  if (type == MibAddInstance || type == MibDeleteInstance) {
    ::PostMessageW(watch->window, watch->message, 0, 0);
  }
}

}  // namespace

HANDLE WatchNetwork(HWND window, UINT message) {
  auto* watch = new NetworkWatch{window, message, nullptr};
  if (::NotifyUnicastIpAddressChange(AF_UNSPEC, OnAddressChange, watch, FALSE, &watch->handle) !=
      NO_ERROR) {
    delete watch;
    return nullptr;
  }
  return watch;
}

void StopWatchingNetwork(HANDLE handle) {
  auto* watch = static_cast<NetworkWatch*>(handle);
  if (!watch) return;
  // Waits for a callback in progress.
  ::CancelMibChangeNotify2(watch->handle);
  delete watch;
}
