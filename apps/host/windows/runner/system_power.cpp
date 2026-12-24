#include "system_power.h"

#include <powrprof.h>

namespace {

bool EnableShutdownPrivilege() {
  HANDLE token = nullptr;
  if (!::OpenProcessToken(::GetCurrentProcess(), TOKEN_ADJUST_PRIVILEGES | TOKEN_QUERY, &token)) {
    return false;
  }
  TOKEN_PRIVILEGES privileges = {};
  privileges.PrivilegeCount = 1;
  privileges.Privileges[0].Attributes = SE_PRIVILEGE_ENABLED;
  const bool enabled =
      ::LookupPrivilegeValueW(nullptr, SE_SHUTDOWN_NAME, &privileges.Privileges[0].Luid) &&
      ::AdjustTokenPrivileges(token, FALSE, &privileges, 0, nullptr, nullptr) &&
      ::GetLastError() == ERROR_SUCCESS;
  ::CloseHandle(token);
  return enabled;
}

}  // namespace

bool SleepSystem(HWND window) {
  // Our own request would keep a modern standby PC from sleeping.
  ::SetThreadExecutionState(ES_CONTINUOUS);
  SYSTEM_POWER_CAPABILITIES capabilities = {};
  if (::GetPwrCapabilities(&capabilities) && capabilities.AoAc) {
    // These PCs have no classic sleep state; they sleep once the display is off.
    return ::PostMessageW(window, WM_SYSCOMMAND, SC_MONITORPOWER, 2) != FALSE;
  }
  EnableShutdownPrivilege();
  return ::SetSuspendState(FALSE, FALSE, FALSE) != FALSE;
}
