#include "tray_icon.h"

#include <windowsx.h>

#include <memory>

#include "gdiplus_util.h"
#include "resource.h"

namespace {
constexpr UINT kIconId = 1;
}  // namespace

TrayIcon::TrayIcon(HWND window, std::function<void()> on_open,
                   std::function<void(const std::string&)> on_menu)
    : window_(window),
      on_open_(std::move(on_open)),
      on_menu_(std::move(on_menu)),
      taskbar_created_(::RegisterWindowMessageW(L"TaskbarCreated")) {}

TrayIcon::~TrayIcon() {
  if (added_) {
    NOTIFYICONDATAW data = BaseData();
    ::Shell_NotifyIconW(NIM_DELETE, &data);
  }
  if (icon_) ::DestroyIcon(icon_);
}

NOTIFYICONDATAW TrayIcon::BaseData() const {
  NOTIFYICONDATAW data = {};
  data.cbSize = sizeof(data);
  data.hWnd = window_;
  data.uID = kIconId;
  return data;
}

void TrayIcon::Update(TrayState state, const std::wstring& tooltip,
                      std::vector<TrayMenuItem> menu) {
  menu_ = std::move(menu);
  tooltip_ = tooltip;
  if (!icon_ || state != state_) {
    state_ = state;
    HICON previous = icon_;
    icon_ = DrawIcon();
    Refresh();
    if (previous) ::DestroyIcon(previous);
  } else {
    Refresh();
  }
}

void TrayIcon::Add() {
  NOTIFYICONDATAW data = BaseData();
  data.uFlags = NIF_MESSAGE | NIF_ICON | NIF_TIP | NIF_SHOWTIP;
  data.uCallbackMessage = kCallbackMessage;
  data.hIcon = icon_;
  ::wcsncpy_s(data.szTip, tooltip_.c_str(), _TRUNCATE);
  added_ = ::Shell_NotifyIconW(NIM_ADD, &data) != FALSE;
  if (added_) {
    data.uVersion = NOTIFYICON_VERSION_4;
    ::Shell_NotifyIconW(NIM_SETVERSION, &data);
  }
}

void TrayIcon::Refresh() {
  if (!added_) {
    Add();
    return;
  }
  NOTIFYICONDATAW data = BaseData();
  data.uFlags = NIF_ICON | NIF_TIP | NIF_SHOWTIP;
  data.hIcon = icon_;
  ::wcsncpy_s(data.szTip, tooltip_.c_str(), _TRUNCATE);
  ::Shell_NotifyIconW(NIM_MODIFY, &data);
}

void TrayIcon::Notify(const std::wstring& title, const std::wstring& body) {
  if (!added_) return;
  NOTIFYICONDATAW data = BaseData();
  data.uFlags = NIF_INFO | NIF_REALTIME;
  // Quiet hours are respected; the pill, not this message, is the session indicator.
  data.dwInfoFlags = NIIF_USER | NIIF_LARGE_ICON | NIIF_RESPECT_QUIET_TIME | NIIF_NOSOUND;
  data.hBalloonIcon = ::LoadIconW(::GetModuleHandleW(nullptr), MAKEINTRESOURCEW(IDI_APP_ICON));
  ::wcsncpy_s(data.szInfoTitle, title.c_str(), _TRUNCATE);
  ::wcsncpy_s(data.szInfo, body.c_str(), _TRUNCATE);
  ::Shell_NotifyIconW(NIM_MODIFY, &data);
}

bool TrayIcon::HandleMessage(UINT message, WPARAM wparam, LPARAM lparam) {
  if (message == taskbar_created_) {
    // Explorer restarted and forgot every icon.
    added_ = false;
    if (icon_) Add();
    return true;
  }
  if (message != kCallbackMessage) return false;
  switch (LOWORD(lparam)) {
    case NIN_SELECT:
    case NIN_KEYSELECT:
    case NIN_BALLOONUSERCLICK:
      on_open_();
      break;
    case WM_CONTEXTMENU:
      ShowMenu();
      break;
  }
  return true;
}

void TrayIcon::ShowMenu() {
  HMENU menu = ::CreatePopupMenu();
  if (!menu) return;
  const std::vector<TrayMenuItem> items = menu_;
  for (size_t i = 0; i < items.size(); ++i) {
    if (items[i].id.empty()) {
      ::AppendMenuW(menu, MF_SEPARATOR, 0, nullptr);
    } else {
      ::AppendMenuW(menu, MF_STRING, i + 1, items[i].label.c_str());
      if (items[i].is_default) {
        ::SetMenuDefaultItem(menu, static_cast<UINT>(i + 1), FALSE);
      }
    }
  }
  POINT cursor;
  ::GetCursorPos(&cursor);
  // Without the foreground window the menu would stay open after a click elsewhere.
  ::SetForegroundWindow(window_);
  const int chosen = ::TrackPopupMenuEx(
      menu, TPM_RETURNCMD | TPM_NONOTIFY | TPM_RIGHTBUTTON | TPM_BOTTOMALIGN, cursor.x,
      cursor.y, window_, nullptr);
  ::PostMessageW(window_, WM_NULL, 0, 0);
  ::DestroyMenu(menu);
  if (chosen > 0) on_menu_(items[chosen - 1].id);
}

// The state has to be visible at a glance, so it is drawn onto the app icon: faded when
// the server can't be reached, with an orange dot while a session runs (FR-06).
HICON TrayIcon::DrawIcon() const {
  const UINT dpi = ::GetDpiForWindow(window_);
  const int size = ::GetSystemMetricsForDpi(SM_CXSMICON, dpi ? dpi : 96);
  HICON base = static_cast<HICON>(::LoadImageW(::GetModuleHandleW(nullptr),
                                               MAKEINTRESOURCEW(IDI_APP_ICON), IMAGE_ICON,
                                               size * 2, size * 2, LR_DEFAULTCOLOR));
  if (!base) return nullptr;

  // Bitmap(HICON) loses the alpha channel, so the icon is drawn into a 32-bit section.
  BITMAPINFO info = {};
  info.bmiHeader.biSize = sizeof(info.bmiHeader);
  info.bmiHeader.biWidth = size * 2;
  info.bmiHeader.biHeight = -size * 2;
  info.bmiHeader.biPlanes = 1;
  info.bmiHeader.biBitCount = 32;
  void* bits = nullptr;
  HDC dc = ::CreateCompatibleDC(nullptr);
  HBITMAP section = ::CreateDIBSection(dc, &info, DIB_RGB_COLORS, &bits, nullptr, 0);
  HGDIOBJ previous = ::SelectObject(dc, section);
  ::DrawIconEx(dc, 0, 0, base, size * 2, size * 2, 0, nullptr, DI_NORMAL);
  ::GdiFlush();

  HICON result = nullptr;
  {
    Gdiplus::Bitmap source(size * 2, size * 2, size * 2 * 4, PixelFormat32bppPARGB,
                           static_cast<BYTE*>(bits));
    Gdiplus::Bitmap target(size, size, PixelFormat32bppARGB);
    Gdiplus::Graphics graphics(&target);
    graphics.SetInterpolationMode(Gdiplus::InterpolationModeHighQualityBicubic);
    graphics.SetSmoothingMode(Gdiplus::SmoothingModeAntiAlias);
    graphics.SetPixelOffsetMode(Gdiplus::PixelOffsetModeHalf);
    Gdiplus::ImageAttributes attributes;
    // Without this the edge pixels are blended with black.
    attributes.SetWrapMode(Gdiplus::WrapModeTileFlipXY);
    if (state_ == TrayState::kOffline) {
      Gdiplus::ColorMatrix fade = {{{0.3f, 0.3f, 0.3f, 0, 0},
                                    {0.59f, 0.59f, 0.59f, 0, 0},
                                    {0.11f, 0.11f, 0.11f, 0, 0},
                                    {0, 0, 0, 0.7f, 0},
                                    {0.22f, 0.22f, 0.22f, 0, 1}}};
      attributes.SetColorMatrix(&fade);
    }
    graphics.DrawImage(&source, Gdiplus::Rect(0, 0, size, size), 0, 0, size * 2, size * 2,
                       Gdiplus::UnitPixel, &attributes);
    if (state_ == TrayState::kSession) {
      const float dot = size * 0.56f;
      const float ring = size * 0.09f;
      const float at = size - dot;
      Gdiplus::SolidBrush edge(brand::kPaper);
      Gdiplus::SolidBrush fill(brand::kHot);
      graphics.FillEllipse(&edge, at, at, dot, dot);
      graphics.FillEllipse(&fill, at + ring, at + ring, dot - 2 * ring, dot - 2 * ring);
    }
    target.GetHICON(&result);
  }
  ::SelectObject(dc, previous);
  ::DeleteObject(section);
  ::DeleteDC(dc);
  ::DestroyIcon(base);
  return result;
}
