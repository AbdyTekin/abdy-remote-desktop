#include "file_dialogs.h"

#include <shobjidl.h>
#include <wrl/client.h>

using Microsoft::WRL::ComPtr;

namespace {

std::optional<std::wstring> ShowDialog(IFileOpenDialog* dialog, HWND owner) {
  if (FAILED(dialog->Show(owner))) return std::nullopt;  // Also the result of Cancel.
  ComPtr<IShellItem> item;
  if (FAILED(dialog->GetResult(&item))) return std::nullopt;
  PWSTR path = nullptr;
  if (FAILED(item->GetDisplayName(SIGDN_FILESYSPATH, &path))) return std::nullopt;
  std::wstring result(path);
  ::CoTaskMemFree(path);
  return result;
}

ComPtr<IFileOpenDialog> CreateDialogBox(const std::wstring& title, DWORD extra_options) {
  ComPtr<IFileOpenDialog> dialog;
  if (FAILED(::CoCreateInstance(CLSID_FileOpenDialog, nullptr, CLSCTX_INPROC_SERVER,
                                IID_PPV_ARGS(&dialog)))) {
    return nullptr;
  }
  DWORD options = 0;
  dialog->GetOptions(&options);
  dialog->SetOptions(options | FOS_FORCEFILESYSTEM | extra_options);
  dialog->SetTitle(title.c_str());
  return dialog;
}

}  // namespace

std::optional<std::wstring> PickFolder(HWND owner, const std::wstring& title) {
  auto dialog = CreateDialogBox(title, FOS_PICKFOLDERS | FOS_PATHMUSTEXIST);
  return dialog ? ShowDialog(dialog.Get(), owner) : std::nullopt;
}

std::optional<std::wstring> PickApp(HWND owner, const std::wstring& title,
                                    const std::wstring& filter_name) {
  auto dialog = CreateDialogBox(title, FOS_FILEMUSTEXIST);
  if (!dialog) return std::nullopt;
  const COMDLG_FILTERSPEC filter = {filter_name.c_str(), L"*.exe;*.lnk"};
  dialog->SetFileTypes(1, &filter);
  return ShowDialog(dialog.Get(), owner);
}
