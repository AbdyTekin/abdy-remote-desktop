#ifndef RUNNER_HOST_SHELL_H_
#define RUNNER_HOST_SHELL_H_

#include <flutter/binary_messenger.h>
#include <flutter/encodable_value.h>
#include <flutter/method_channel.h>
#include <windows.h>

#include <memory>
#include <optional>
#include <string>

#include "caret.h"
#include "gdiplus_util.h"
#include "session_pill.h"
#include "tray_icon.h"

// Everything the Dart side needs that requires a window handle, a message loop or COM:
// tray icon, session bar, window visibility, clipboard, pickers and system counters.
// Its Dart counterpart is lib/src/system/native_shell.dart.
class HostShell {
 public:
  HostShell(HWND window, flutter::BinaryMessenger* messenger);
  ~HostShell();
  HostShell(const HostShell&) = delete;
  HostShell& operator=(const HostShell&) = delete;

  // Sees every message of the main window first. A value means it was handled.
  std::optional<LRESULT> HandleMessage(UINT message, WPARAM wparam, LPARAM lparam);

 private:
  using Call = flutter::MethodCall<flutter::EncodableValue>;
  using Result = flutter::MethodResult<flutter::EncodableValue>;

  void OnCall(const Call& call, std::unique_ptr<Result> result);
  void Send(const std::string& event, const std::string& argument = "");
  void ShowWindow();

  const HWND window_;
  GdiplusSession gdiplus_;
  flutter::MethodChannel<flutter::EncodableValue> channel_;
  TrayIcon tray_;
  SessionPill pill_;
  bool on_ac_power_ = false;
  HANDLE network_watch_ = nullptr;
  CaretReader caret_;
  std::unique_ptr<Result> caret_result_;
};

#endif  // RUNNER_HOST_SHELL_H_
