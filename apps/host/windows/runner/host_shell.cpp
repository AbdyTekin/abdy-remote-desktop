#include "host_shell.h"

#include <dwmapi.h>
#include <flutter/standard_method_codec.h>
#include <wtsapi32.h>

#include "clipboard.h"
#include "file_dialogs.h"
#include "single_instance.h"
#include "system_info.h"
#include "system_power.h"

using flutter::EncodableList;
using flutter::EncodableMap;
using flutter::EncodableValue;

namespace {

constexpr UINT kNetworkMessage = WM_APP + 2;
constexpr UINT kCaretMessage = WM_APP + 3;

std::wstring ToWide(const std::string& text) {
  if (text.empty()) return {};
  const int length = ::MultiByteToWideChar(CP_UTF8, 0, text.data(),
                                           static_cast<int>(text.size()), nullptr, 0);
  std::wstring result(length, L'\0');
  ::MultiByteToWideChar(CP_UTF8, 0, text.data(), static_cast<int>(text.size()), result.data(),
                        length);
  return result;
}

std::string ToUtf8(const std::wstring& text) {
  if (text.empty()) return {};
  const int length =
      ::WideCharToMultiByte(CP_UTF8, 0, text.data(), static_cast<int>(text.size()), nullptr, 0,
                            nullptr, nullptr);
  std::string result(length, '\0');
  ::WideCharToMultiByte(CP_UTF8, 0, text.data(), static_cast<int>(text.size()), result.data(),
                        length, nullptr, nullptr);
  return result;
}

// Typed access to the argument map; a missing or mistyped value gives the default.
class Arguments {
 public:
  explicit Arguments(const EncodableValue* value)
      : map_(value ? std::get_if<EncodableMap>(value) : nullptr) {}

  std::wstring Text(const char* key) const { return ToWide(Get<std::string>(key)); }
  std::string Raw(const char* key) const { return Get<std::string>(key); }
  bool Flag(const char* key) const { return Get<bool>(key); }
  double Number(const char* key) const { return Get<double>(key); }
  EncodableList List(const char* key) const { return Get<EncodableList>(key); }

 private:
  template <typename T>
  T Get(const char* key) const {
    if (!map_) return T();
    const auto it = map_->find(EncodableValue(key));
    if (it == map_->end()) return T();
    const T* value = std::get_if<T>(&it->second);
    return value ? *value : T();
  }

  const EncodableMap* map_;
};

EncodableValue OptionalText(const std::optional<std::wstring>& text) {
  return text ? EncodableValue(ToUtf8(*text)) : EncodableValue();
}

bool OnAcPower() {
  SYSTEM_POWER_STATUS status = {};
  return ::GetSystemPowerStatus(&status) && status.ACLineStatus != 0;
}

// Matches the title bar to the page color, so the window reads as one surface.
void ApplyTitleBar(HWND window, bool dark) {
  const BOOL dark_mode = dark;
  ::DwmSetWindowAttribute(window, DWMWA_USE_IMMERSIVE_DARK_MODE, &dark_mode, sizeof(dark_mode));
  const COLORREF caption = dark ? RGB(0x16, 0x21, 0x1F) : RGB(0xF3, 0xF5, 0xF0);
  ::DwmSetWindowAttribute(window, DWMWA_CAPTION_COLOR, &caption, sizeof(caption));
}

}  // namespace

HostShell::HostShell(HWND window, flutter::BinaryMessenger* messenger)
    : window_(window),
      channel_(messenger, "ard/shell", &flutter::StandardMethodCodec::GetInstance()),
      tray_(window, [this] { ShowWindow(); }, [this](const std::string& id) { Send("menu", id); }),
      pill_([this] { Send("endSession"); }),
      on_ac_power_(OnAcPower()) {
  channel_.SetMethodCallHandler(
      [this](const Call& call, std::unique_ptr<Result> result) { OnCall(call, std::move(result)); });
  ::AddClipboardFormatListener(window_);
  ::WTSRegisterSessionNotification(window_, NOTIFY_FOR_THIS_SESSION);
  network_watch_ = WatchNetwork(window_, kNetworkMessage);
}

HostShell::~HostShell() {
  StopWatchingNetwork(network_watch_);
  ::SetThreadExecutionState(ES_CONTINUOUS);
  ::WTSUnRegisterSessionNotification(window_);
  ::RemoveClipboardFormatListener(window_);
  channel_.SetMethodCallHandler(nullptr);
}

void HostShell::Send(const std::string& event, const std::string& argument) {
  channel_.InvokeMethod(event, std::make_unique<EncodableValue>(argument));
}

void HostShell::ShowWindow() {
  ::ShowWindow(window_, ::IsIconic(window_) ? SW_RESTORE : SW_SHOW);
  // Windows only lets the active program take the foreground. Becoming topmost for a
  // moment at least puts the window above the others, which an approval request needs.
  ::SetWindowPos(window_, HWND_TOPMOST, 0, 0, 0, 0, SWP_NOMOVE | SWP_NOSIZE);
  ::SetWindowPos(window_, HWND_NOTOPMOST, 0, 0, 0, 0, SWP_NOMOVE | SWP_NOSIZE);
  if (!::SetForegroundWindow(window_)) {
    FLASHWINFO flash = {sizeof(flash), window_, FLASHW_TRAY | FLASHW_TIMERNOFG, 3, 0};
    ::FlashWindowEx(&flash);
  }
}

void HostShell::OnCall(const Call& call, std::unique_ptr<Result> result) {
  const std::string& method = call.method_name();
  const Arguments args(call.arguments());

  if (method == "showWindow") {
    ShowWindow();
    result->Success();
  } else if (method == "hideWindow") {
    ::ShowWindow(window_, SW_HIDE);
    result->Success();
  } else if (method == "setDarkFrame") {
    ApplyTitleBar(window_, args.Flag("dark"));
    result->Success();
  } else if (method == "quit") {
    result->Success();
    ::DestroyWindow(window_);
  } else if (method == "updateTray") {
    std::vector<TrayMenuItem> menu;
    for (const EncodableValue& entry : args.List("menu")) {
      const Arguments item(&entry);
      menu.push_back({item.Raw("id"), item.Text("label"), item.Flag("default")});
    }
    const std::string state = args.Raw("state");
    tray_.Update(state == "session" ? TrayState::kSession
                 : state == "ready" ? TrayState::kReady
                                    : TrayState::kOffline,
                 args.Text("tooltip"), std::move(menu));
    result->Success();
  } else if (method == "notify") {
    tray_.Notify(args.Text("title"), args.Text("body"));
    result->Success();
  } else if (method == "showPill") {
    if (pill_.Show(args.Text("text"), args.Text("button"), args.Flag("screen"))) {
      result->Success();
    } else {
      result->Error("pill_failed", "The session bar can't be shown");
    }
  } else if (method == "hidePill") {
    pill_.Hide();
    result->Success();
  } else if (method == "pickFolder") {
    result->Success(OptionalText(PickFolder(window_, args.Text("title"))));
  } else if (method == "pickApp") {
    result->Success(OptionalText(PickApp(window_, args.Text("title"), args.Text("filter"))));
  } else if (method == "readClipboard") {
    result->Success(OptionalText(ReadClipboardText(window_)));
  } else if (method == "writeClipboard") {
    result->Success(EncodableValue(WriteClipboardText(window_, args.Text("text"))));
  } else if (method == "systemSnapshot") {
    result->Success(EncodableValue(ReadSystemSnapshot()));
  } else if (method == "wiredMacAddresses") {
    result->Success(EncodableValue(WiredMacAddresses()));
  } else if (method == "setVolume") {
    result->Success(EncodableValue(SetSystemVolume(args.Number("level"))));
  } else if (method == "isOnAcPower") {
    result->Success(EncodableValue(on_ac_power_));
  } else if (method == "keepAwake") {
    // The display has to stay on as well: Windows locks after turning it off, and a
    // locked PC can't be controlled from the phone (K-01).
    ::SetThreadExecutionState(args.Flag("on")
                                  ? ES_CONTINUOUS | ES_SYSTEM_REQUIRED | ES_DISPLAY_REQUIRED
                                  : ES_CONTINUOUS);
    result->Success();
  } else if (method == "caretPosition") {
    if (caret_.Start(window_, kCaretMessage)) {
      caret_result_ = std::move(result);
    } else {
      result->Success();
    }
  } else if (method == "sleep") {
    result->Success(EncodableValue(SleepSystem(window_)));
  } else {
    result->NotImplemented();
  }
}

std::optional<LRESULT> HostShell::HandleMessage(UINT message, WPARAM wparam, LPARAM lparam) {
  if (tray_.HandleMessage(message, wparam, lparam)) return 0;
  if (message == SingleInstance::ShowMessage()) {
    ShowWindow();
    return 0;
  }
  switch (message) {
    case kCaretMessage: {
      const auto rect = caret_.Take();
      if (!caret_result_) return 0;
      if (rect) {
        // The middle of the line, so that the line stays in view and not only its top.
        caret_result_->Success(EncodableValue(EncodableList{
            EncodableValue(static_cast<int64_t>(rect->left)),
            EncodableValue(static_cast<int64_t>((rect->top + rect->bottom) / 2))}));
      } else {
        caret_result_->Success();
      }
      caret_result_ = nullptr;
      return 0;
    }
    case kNetworkMessage:
      Send("networkChanged");
      return 0;
    case WM_CLOSE:
      // Closing only hides: the PC has to stay reachable. Quit is in the tray menu.
      ::ShowWindow(window_, SW_HIDE);
      Send("windowClosed");
      return 0;
    case WM_CLIPBOARDUPDATE:
      Send("clipboardChanged");
      return 0;
    case WM_DISPLAYCHANGE:
      Send("displaysChanged");
      return std::nullopt;
    case WM_WTSSESSION_CHANGE:
      if (wparam == WTS_SESSION_LOCK) Send("locked");
      if (wparam == WTS_SESSION_UNLOCK) Send("unlocked");
      return 0;
    case WM_POWERBROADCAST:
      if (wparam == PBT_APMRESUMEAUTOMATIC) Send("resumed");
      if (wparam == PBT_APMPOWERSTATUSCHANGE && OnAcPower() != on_ac_power_) {
        on_ac_power_ = !on_ac_power_;
        Send("powerSourceChanged");
      }
      return TRUE;
    case WM_QUERYENDSESSION:
      Send("systemShutdown");
      return TRUE;
  }
  return std::nullopt;
}
