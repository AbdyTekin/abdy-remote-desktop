#ifndef RUNNER_CLIPBOARD_H_
#define RUNNER_CLIPBOARD_H_

#include <windows.h>

#include <optional>
#include <string>

// Text on the clipboard. Empty when there is no text, or when the app that copied it
// asked not to be recorded, as password managers do.
std::optional<std::wstring> ReadClipboardText(HWND owner);

bool WriteClipboardText(HWND owner, const std::wstring& text);

#endif  // RUNNER_CLIPBOARD_H_
