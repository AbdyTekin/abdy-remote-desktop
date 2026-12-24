#include "single_instance.h"

#include "profile.h"

SingleInstance::SingleInstance() {
  const std::wstring name = ProfileScoped(L"Local\\dev.abdy.ard_host");
  mutex_ = ::CreateMutexW(nullptr, FALSE, name.c_str());
  is_first_ = mutex_ != nullptr && ::GetLastError() != ERROR_ALREADY_EXISTS;
}

SingleInstance::~SingleInstance() {
  if (mutex_) ::CloseHandle(mutex_);
}

void SingleInstance::SignalFirst() {
  // This process was just started by the user, so it may hand the foreground over.
  ::AllowSetForegroundWindow(ASFW_ANY);
  ::PostMessageW(HWND_BROADCAST, ShowMessage(), 0, 0);
}

UINT SingleInstance::ShowMessage() {
  static const UINT message =
      ::RegisterWindowMessageW(ProfileScoped(L"dev.abdy.ard_host.show").c_str());
  return message;
}
