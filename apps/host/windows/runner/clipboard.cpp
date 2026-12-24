#include "clipboard.h"

#include <algorithm>
#include <cstring>

namespace {

// Another program can hold the clipboard for a moment, so opening it is retried briefly.
class ScopedClipboard {
 public:
  explicit ScopedClipboard(HWND owner) {
    for (int i = 0; i < 5 && !open_; ++i) {
      if (i > 0) ::Sleep(10);
      open_ = ::OpenClipboard(owner) != FALSE;
    }
  }
  ~ScopedClipboard() {
    if (open_) ::CloseClipboard();
  }
  ScopedClipboard(const ScopedClipboard&) = delete;
  ScopedClipboard& operator=(const ScopedClipboard&) = delete;
  bool is_open() const { return open_; }

 private:
  bool open_ = false;
};

// These formats hold a DWORD; 0 means "keep this out".
bool IsDenied(const wchar_t* format_name) {
  const UINT format = ::RegisterClipboardFormatW(format_name);
  if (!::IsClipboardFormatAvailable(format)) return false;
  HANDLE handle = ::GetClipboardData(format);
  if (!handle || ::GlobalSize(handle) < sizeof(DWORD)) return false;
  const void* data = ::GlobalLock(handle);
  if (!data) return false;
  DWORD value = 1;
  std::memcpy(&value, data, sizeof(value));
  ::GlobalUnlock(handle);
  return value == 0;
}

}  // namespace

std::optional<std::wstring> ReadClipboardText(HWND owner) {
  ScopedClipboard clipboard(owner);
  if (!clipboard.is_open()) return std::nullopt;
  if (::IsClipboardFormatAvailable(
          ::RegisterClipboardFormatW(L"ExcludeClipboardContentFromMonitorProcessing")) ||
      IsDenied(L"CanIncludeInClipboardHistory") || IsDenied(L"CanUploadToCloudClipboard")) {
    return std::nullopt;
  }
  HANDLE handle = ::GetClipboardData(CF_UNICODETEXT);
  if (!handle) return std::nullopt;
  const auto* data = static_cast<const wchar_t*>(::GlobalLock(handle));
  if (!data) return std::nullopt;
  // The size comes from another program, which doesn't have to end the text properly.
  const size_t capacity = ::GlobalSize(handle) / sizeof(wchar_t);
  const size_t length = ::wcsnlen(data, std::min(capacity, kMaxClipboardLength + 1));
  std::optional<std::wstring> text;
  if (length <= kMaxClipboardLength) text.emplace(data, length);
  ::GlobalUnlock(handle);
  return text;
}

bool WriteClipboardText(HWND owner, const std::wstring& text) {
  ScopedClipboard clipboard(owner);
  if (!clipboard.is_open()) return false;
  const size_t bytes = (text.size() + 1) * sizeof(wchar_t);
  HGLOBAL memory = ::GlobalAlloc(GMEM_MOVEABLE, bytes);
  if (!memory) return false;
  void* target = ::GlobalLock(memory);
  if (!target) {
    ::GlobalFree(memory);
    return false;
  }
  std::memcpy(target, text.c_str(), bytes);
  ::GlobalUnlock(memory);
  ::EmptyClipboard();
  if (!::SetClipboardData(CF_UNICODETEXT, memory)) {
    ::GlobalFree(memory);
    return false;
  }
  return true;
}
