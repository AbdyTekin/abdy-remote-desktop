#ifndef RUNNER_FILE_DIALOGS_H_
#define RUNNER_FILE_DIALOGS_H_

#include <windows.h>

#include <optional>
#include <string>

std::optional<std::wstring> PickFolder(HWND owner, const std::wstring& title);

// Lets the user pick a program. A Start Menu shortcut is resolved to the .exe it points
// to, so arguments stored in the shortcut are never used.
std::optional<std::wstring> PickApp(HWND owner, const std::wstring& title,
                                    const std::wstring& filter_name);

#endif  // RUNNER_FILE_DIALOGS_H_
