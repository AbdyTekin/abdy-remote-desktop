#ifndef RUNNER_CLIPBOARD_H_
#define RUNNER_CLIPBOARD_H_

#include <windows.h>

#include <optional>
#include <string>

// Longest text that is read. The protocol sends at most 100,000 characters, and line ends
// can take two here, so anything longer would be copied for nothing.
inline constexpr size_t kMaxClipboardLength = 200000;

// Text on the clipboard. Empty when there is no text, when it is too long, or when the app that copied it
// asked not to be recorded, as password managers do.
std::optional<std::wstring> ReadClipboardText(HWND owner);

bool WriteClipboardText(HWND owner, const std::wstring& text);

#endif  // RUNNER_CLIPBOARD_H_
