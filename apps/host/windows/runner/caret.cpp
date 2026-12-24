#include "caret.h"

#include <oleacc.h>
#include <wrl/client.h>

using Microsoft::WRL::ComPtr;

namespace {

bool IsUseful(const RECT& rect) { return rect.bottom > rect.top && rect.right >= rect.left; }

// The classic caret, which edit fields, Office and consoles have.
std::optional<RECT> SystemCaret(const GUITHREADINFO& info) {
  if (!info.hwndCaret || !IsUseful(info.rcCaret)) return std::nullopt;
  POINT corners[2] = {{info.rcCaret.left, info.rcCaret.top},
                      {info.rcCaret.right, info.rcCaret.bottom}};
  for (POINT& corner : corners) {
    // Programs that don't know about scaled displays think in their own, smaller pixels.
    if (!::ClientToScreen(info.hwndCaret, &corner)) return std::nullopt;
    ::LogicalToPhysicalPointForPerMonitorDPI(info.hwndCaret, &corner);
  }
  return RECT{corners[0].x, corners[0].y, corners[1].x, corners[1].y};
}

// Browsers and other programs that draw their own caret report it to screen readers.
std::optional<RECT> AccessibleCaret(const GUITHREADINFO& info) {
  if (!info.hwndFocus) return std::nullopt;
  ComPtr<IAccessible> caret;
  if (FAILED(::AccessibleObjectFromWindow(info.hwndFocus, static_cast<DWORD>(OBJID_CARET),
                                          IID_PPV_ARGS(&caret))) ||
      !caret) {
    return std::nullopt;
  }
  VARIANT self = {};
  self.vt = VT_I4;
  self.lVal = CHILDID_SELF;
  LONG left = 0, top = 0, width = 0, height = 0;
  if (caret->accLocation(&left, &top, &width, &height, self) != S_OK || height <= 0) {
    return std::nullopt;
  }
  return RECT{left, top, left + width, top + height};
}

}  // namespace

std::optional<RECT> FindCaret() {
  GUITHREADINFO info = {};
  info.cbSize = sizeof(info);
  if (!::GetGUIThreadInfo(0, &info)) return std::nullopt;
  if (const auto caret = SystemCaret(info)) return caret;
  return AccessibleCaret(info);
}

CaretReader::~CaretReader() {
  // A hanging program can't be waited for; Windows ends the thread with the process.
  std::lock_guard<std::mutex> lock(mutex_);
  if (!thread_.joinable()) return;
  if (running_) {
    thread_.detach();
  } else {
    thread_.join();
  }
}

bool CaretReader::Start(HWND window, UINT message) {
  {
    std::lock_guard<std::mutex> lock(mutex_);
    if (running_) return false;
    running_ = true;
  }
  if (thread_.joinable()) thread_.join();
  thread_ = std::thread([this, window, message] {
    ::CoInitializeEx(nullptr, COINIT_MULTITHREADED);
    const auto found = FindCaret();
    ::CoUninitialize();
    std::lock_guard<std::mutex> lock(mutex_);
    result_ = found;
    running_ = false;
    ::PostMessageW(window, message, 0, 0);
  });
  return true;
}

std::optional<RECT> CaretReader::Take() {
  std::lock_guard<std::mutex> lock(mutex_);
  return result_;
}
