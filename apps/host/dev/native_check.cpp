// Checks two native parts of the runner on their own.
//
// The clipboard is tested in a private window station, which has its own clipboard, so the
// one of the signed-in user is never touched. The session bar is painted into a picture,
// because screen capture can't see it.
//
// From a Visual Studio developer prompt in apps/host:
//   cl /std:c++17 /EHsc /utf-8 /DUNICODE /D_UNICODE /DNOMINMAX /I windows\runner
//      dev\native_check.cpp windows\runner\clipboard.cpp windows\runner\session_pill.cpp
//      user32.lib gdi32.lib gdiplus.lib dwmapi.lib
//   native_check.exe <folder for the pictures>
#include <windows.h>

#include <cstdio>
#include <string>

#include "clipboard.h"
#include "gdiplus_util.h"
#include "session_pill.h"

namespace {

int failures = 0;

void Check(const char* name, bool ok) {
  if (!ok) ++failures;
  std::printf("%s  %s\n", ok ? "ok  " : "FAIL", name);
}

void PutFlag(const wchar_t* format, const DWORD* value) {
  HGLOBAL memory = ::GlobalAlloc(GMEM_MOVEABLE, sizeof(DWORD));
  *static_cast<DWORD*>(::GlobalLock(memory)) = value ? *value : 1;
  ::GlobalUnlock(memory);
  ::SetClipboardData(::RegisterClipboardFormatW(format), memory);
}

// Puts a text on the clipboard together with a marker, like a password manager does.
void CopyMarked(HWND window, const wchar_t* format, DWORD value) {
  WriteClipboardText(window, L"secret");
  ::OpenClipboard(window);
  PutFlag(format, &value);
  ::CloseClipboard();
}

DWORD WINAPI CheckClipboard(void*) {
  HWINSTA station = ::CreateWindowStationW(nullptr, 0, GENERIC_ALL, nullptr);
  wchar_t name[64] = {};
  const bool is_private = station && ::SetProcessWindowStation(station) &&
                          ::GetUserObjectInformationW(::GetProcessWindowStation(), UOI_NAME, name,
                                                      sizeof(name), nullptr) &&
                          ::lstrcmpiW(name, L"WinSta0") != 0;
  Check("private window station", is_private);
  if (!is_private) return 0;
  HDESK desktop = ::CreateDesktopW(L"check", nullptr, nullptr, 0, GENERIC_ALL, nullptr);
  ::SetThreadDesktop(desktop);
  HWND window = ::CreateWindowW(L"STATIC", L"", 0, 0, 0, 1, 1, nullptr, nullptr, nullptr, nullptr);
  // Programs of the same sign-in share this station, so it may hold an earlier run's text.
  ::OpenClipboard(window);
  ::EmptyClipboard();
  ::CloseClipboard();
  Check("nothing to read when empty", !ReadClipboardText(window));
  const std::wstring text = L"ğüşıİöç\r\n\U0001F642";
  Check("writes", WriteClipboardText(window, text));
  Check("reads the same text", ReadClipboardText(window) == text);
  CopyMarked(window, L"ExcludeClipboardContentFromMonitorProcessing", 1);
  Check("respects ExcludeClipboardContentFromMonitorProcessing", !ReadClipboardText(window));
  CopyMarked(window, L"CanIncludeInClipboardHistory", 0);
  Check("respects CanIncludeInClipboardHistory = 0", !ReadClipboardText(window));
  CopyMarked(window, L"CanUploadToCloudClipboard", 0);
  Check("respects CanUploadToCloudClipboard = 0", !ReadClipboardText(window));
  CopyMarked(window, L"CanUploadToCloudClipboard", 1);
  Check("allows CanUploadToCloudClipboard = 1", ReadClipboardText(window) == L"secret");
  const std::wstring longest(kMaxClipboardLength, L'x');
  WriteClipboardText(window, longest);
  Check("reads the longest text", ReadClipboardText(window) == longest);
  WriteClipboardText(window, longest + L"x");
  Check("doesn't copy a longer one", !ReadClipboardText(window));
  // Another program may forget the zero at the end.
  ::OpenClipboard(window);
  ::EmptyClipboard();
  HGLOBAL open_end = ::GlobalAlloc(GMEM_MOVEABLE, 16);
  const size_t characters = ::GlobalSize(open_end) / sizeof(wchar_t);
  ::wmemset(static_cast<wchar_t*>(::GlobalLock(open_end)), L'y', characters);
  ::GlobalUnlock(open_end);
  ::SetClipboardData(CF_UNICODETEXT, open_end);
  ::CloseClipboard();
  // Windows may have replaced the last character with the missing zero.
  const auto unended = ReadClipboardText(window);
  Check("stops at the end of the memory",
        unended && unended->size() + 1 >= characters && unended->size() <= characters &&
            unended->find_first_not_of(L'y') == std::wstring::npos);
  ::DestroyWindow(window);
  return 0;
}

void SavePill(SessionPill* pill, const std::wstring& path) {
  RECT rect;
  ::GetClientRect(pill->window(), &rect);
  Gdiplus::Bitmap bitmap(rect.right, rect.bottom, PixelFormat32bppRGB);
  {
    Gdiplus::Graphics graphics(&bitmap);
    HDC dc = graphics.GetHDC();
    ::SendMessageW(pill->window(), WM_PRINTCLIENT, reinterpret_cast<WPARAM>(dc), PRF_CLIENT);
    graphics.ReleaseHDC(dc);
  }
  const CLSID png = {0x557cf406, 0x1a04, 0x11d3, {0x9a, 0x73, 0x00, 0x00, 0xf8, 0x1e, 0xf3, 0x2e}};
  Check("session bar painted", bitmap.Save(path.c_str(), &png) == Gdiplus::Ok);
}

LRESULT CALLBACK RefuseWindow(HWND window, UINT message, WPARAM wparam, LPARAM lparam) {
  return message == WM_NCCREATE ? FALSE : ::DefWindowProcW(window, message, wparam, lparam);
}

// Windows can refuse a window. The session must hear about it, so Show() has to fail.
void CheckPillFailure() {
  GdiplusSession gdiplus;
  WNDCLASSW broken = {};
  broken.lpszClassName = L"ARD_SESSION_PILL";
  broken.hInstance = ::GetModuleHandleW(nullptr);
  broken.lpfnWndProc = RefuseWindow;
  ::RegisterClassW(&broken);
  SessionPill pill([] {});
  Check("reports a bar that can't be shown", !pill.Show(L"x", L"y", true));
  ::UnregisterClassW(broken.lpszClassName, broken.hInstance);
}

void CheckPill(const std::wstring& folder) {
  GdiplusSession gdiplus;
  int ended = 0;
  SessionPill pill([&ended] { ++ended; });
  Check("reports a bar that is shown", pill.Show(L"Telefon ekranı görüyor", L"Bitir", true));
  SavePill(&pill, folder + L"\\session-bar-screen.png");
  pill.Show(L"Telefon bağlı, ekran paylaşılmıyor", L"Bitir", false);
  SavePill(&pill, folder + L"\\session-bar-data.png");
  pill.Show(L"Çok uzun bir adı olan ve bu yüzden kısaltılması gereken telefon ekranı görüyor",
            L"Bitir", true);
  SavePill(&pill, folder + L"\\session-bar-long.png");

  DWORD affinity = 0;
  ::GetWindowDisplayAffinity(pill.window(), &affinity);
  Check("hidden from screen capture", affinity == 0x11);
  ::SendMessageW(pill.window(), WM_CLOSE, 0, 0);
  Check("can't be closed", ::IsWindowVisible(pill.window()));
  RECT rect;
  ::GetClientRect(pill.window(), &rect);
  const LPARAM button = MAKELPARAM(rect.right - 30, rect.bottom / 2);
  const LPARAM text = MAKELPARAM(40, rect.bottom / 2);
  ::SendMessageW(pill.window(), WM_LBUTTONDOWN, 0, button);
  ::SendMessageW(pill.window(), WM_LBUTTONUP, 0, text);
  Check("leaving the button cancels the click", ended == 0);
  ::SendMessageW(pill.window(), WM_LBUTTONDOWN, 0, button);
  ::SendMessageW(pill.window(), WM_LBUTTONUP, 0, button);
  Check("one click ends the session", ended == 1);
  pill.Hide();
}

}  // namespace

int wmain(int argc, wchar_t** argv) {
  ::SetProcessDpiAwarenessContext(DPI_AWARENESS_CONTEXT_PER_MONITOR_AWARE_V2);
  CheckPillFailure();
  if (argc > 1) CheckPill(argv[1]);
  // Last, and in a fresh thread: a thread with windows can't change its desktop.
  HANDLE thread = ::CreateThread(nullptr, 0, CheckClipboard, nullptr, 0, nullptr);
  ::WaitForSingleObject(thread, INFINITE);
  std::printf(failures == 0 ? "RESULT ok\n" : "RESULT %d failed\n", failures);
  return failures;
}
