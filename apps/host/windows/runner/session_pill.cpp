#include "session_pill.h"

#include <dwmapi.h>
#include <windowsx.h>

#include "gdiplus_util.h"

#ifndef WDA_EXCLUDEFROMCAPTURE
#define WDA_EXCLUDEFROMCAPTURE 0x00000011
#endif

namespace {

constexpr wchar_t kClassName[] = L"ARD_SESSION_PILL";
constexpr UINT_PTR kGuardTimer = 1;
constexpr UINT kGuardInterval = 1000;

// Sizes in logical pixels.
constexpr int kHeight = 40;
constexpr int kTopMargin = 8;
constexpr int kPadding = 14;
constexpr int kDot = 8;
constexpr int kGap = 10;
constexpr int kButtonPadding = 14;
constexpr int kButtonInset = 6;
constexpr int kMaxTextWidth = 380;
constexpr float kFontSize = 13.0f;

RECT PrimaryWorkArea() {
  MONITORINFO info = {};
  info.cbSize = sizeof(info);
  ::GetMonitorInfoW(::MonitorFromPoint({0, 0}, MONITOR_DEFAULTTOPRIMARY), &info);
  return info.rcWork;
}

void AddRoundRect(Gdiplus::GraphicsPath* path, const Gdiplus::RectF& r, float radius) {
  const float d = radius * 2;
  path->AddArc(r.X, r.Y, d, d, 180, 90);
  path->AddArc(r.GetRight() - d, r.Y, d, d, 270, 90);
  path->AddArc(r.GetRight() - d, r.GetBottom() - d, d, d, 0, 90);
  path->AddArc(r.X, r.GetBottom() - d, d, d, 90, 90);
  path->CloseFigure();
}

}  // namespace

SessionPill::SessionPill(std::function<void()> on_end) : on_end_(std::move(on_end)) {}

SessionPill::~SessionPill() {
  if (window_) {
    ::SetWindowLongPtrW(window_, GWLP_USERDATA, 0);
    ::DestroyWindow(window_);
  }
}

bool SessionPill::EnsureWindow() {
  if (window_) return true;
  HINSTANCE instance = ::GetModuleHandleW(nullptr);
  WNDCLASSW window_class = {};
  window_class.lpszClassName = kClassName;
  window_class.hInstance = instance;
  window_class.hCursor = ::LoadCursorW(nullptr, IDC_ARROW);
  window_class.style = CS_DROPSHADOW;
  window_class.lpfnWndProc = SessionPill::WndProc;
  ::RegisterClassW(&window_class);

  window_ = ::CreateWindowExW(WS_EX_TOPMOST | WS_EX_TOOLWINDOW | WS_EX_NOACTIVATE, kClassName,
                              text_.c_str(), WS_POPUP, 0, 0, 1, 1, nullptr, nullptr, instance,
                              this);
  if (!window_) return false;

  // The person on the phone already knows; the bar would only cover the picture there.
  ::SetWindowDisplayAffinity(window_, WDA_EXCLUDEFROMCAPTURE);
  const DWM_WINDOW_CORNER_PREFERENCE corners = DWMWCP_ROUND;
  ::DwmSetWindowAttribute(window_, DWMWA_WINDOW_CORNER_PREFERENCE, &corners, sizeof(corners));
  const COLORREF border = RGB(0x3A, 0x4C, 0x47);
  ::DwmSetWindowAttribute(window_, DWMWA_BORDER_COLOR, &border, sizeof(border));
  return true;
}

bool SessionPill::Show(const std::wstring& text, const std::wstring& button, bool screen) {
  text_ = text;
  button_ = button;
  screen_ = screen;
  if (!EnsureWindow()) return false;
  ::SetWindowTextW(window_, text_.c_str());
  Layout();
  ::ShowWindow(window_, SW_SHOWNOACTIVATE);
  // The timer keeps the bar on top, so the bar isn't dependable without it.
  const bool guarded = ::SetTimer(window_, kGuardTimer, kGuardInterval, nullptr) != 0;
  RECT rect = {};
  return guarded && ::IsWindowVisible(window_) && ::GetWindowRect(window_, &rect) &&
         !::IsRectEmpty(&rect) && ::MonitorFromRect(&rect, MONITOR_DEFAULTTONULL) != nullptr;
}

void SessionPill::Hide() {
  if (!window_) return;
  ::KillTimer(window_, kGuardTimer);
  pressed_ = dragging_ = hover_ = false;
  ::ShowWindow(window_, SW_HIDE);
}

void SessionPill::Layout() {
  dpi_ = ::GetDpiForWindow(window_);
  const auto scale = [this](int value) { return ::MulDiv(value, dpi_, 96); };

  HDC dc = ::GetDC(window_);
  float text_width = 0;
  float button_width = 0;
  {
    Gdiplus::Graphics graphics(dc);
    Gdiplus::Font regular(L"Segoe UI", kFontSize * dpi_ / 96, Gdiplus::FontStyleRegular,
                          Gdiplus::UnitPixel);
    Gdiplus::Font bold(L"Segoe UI Semibold", kFontSize * dpi_ / 96, Gdiplus::FontStyleRegular,
                       Gdiplus::UnitPixel);
    Gdiplus::RectF bounds;
    graphics.MeasureString(text_.c_str(), -1, &regular, Gdiplus::PointF(0, 0), &bounds);
    text_width = std::min(bounds.Width + 2, static_cast<float>(scale(kMaxTextWidth)));
    graphics.MeasureString(button_.c_str(), -1, &bold, Gdiplus::PointF(0, 0), &bounds);
    button_width = bounds.Width;
  }
  ::ReleaseDC(window_, dc);

  const int button_total = static_cast<int>(button_width) + 2 * scale(kButtonPadding);
  size_.cx = scale(kPadding) + scale(kDot) + scale(kGap) + static_cast<int>(text_width) +
             scale(kGap) + button_total + scale(kButtonInset);
  size_.cy = scale(kHeight);
  button_rect_ = {size_.cx - scale(kButtonInset) - button_total, scale(kButtonInset),
                  size_.cx - scale(kButtonInset), size_.cy - scale(kButtonInset)};

  const RECT area = PrimaryWorkArea();
  const int free_width = std::max<int>(0, area.right - area.left - size_.cx);
  ::SetWindowPos(window_, HWND_TOPMOST, area.left + static_cast<int>(free_width * anchor_),
                 area.top + scale(kTopMargin), size_.cx, size_.cy, SWP_NOACTIVATE);
  ::InvalidateRect(window_, nullptr, FALSE);
}

void SessionPill::MoveTo(int x) {
  const RECT area = PrimaryWorkArea();
  const int free_width = std::max<int>(1, area.right - area.left - size_.cx);
  const int offset = std::clamp<int>(x - area.left, 0, free_width);
  anchor_ = static_cast<double>(offset) / free_width;
  ::SetWindowPos(window_, HWND_TOPMOST, area.left + offset,
                 area.top + ::MulDiv(kTopMargin, dpi_, 96), 0, 0, SWP_NOACTIVATE | SWP_NOSIZE);
}

void SessionPill::Paint(HDC dc) {
  using Gdiplus::RectF;
  Gdiplus::Bitmap buffer(size_.cx, size_.cy, PixelFormat32bppRGB);
  Gdiplus::Graphics graphics(&buffer);
  graphics.SetSmoothingMode(Gdiplus::SmoothingModeAntiAlias);
  graphics.SetTextRenderingHint(Gdiplus::TextRenderingHintClearTypeGridFit);
  graphics.Clear(brand::kInk);

  const float s = dpi_ / 96.0f;
  const float middle = size_.cy / 2.0f;
  Gdiplus::SolidBrush dot(screen_ ? brand::kHotLight : brand::kTealLight);
  graphics.FillEllipse(&dot, kPadding * s, middle - kDot * s / 2, kDot * s, kDot * s);

  Gdiplus::StringFormat format;
  format.SetLineAlignment(Gdiplus::StringAlignmentCenter);
  format.SetTrimming(Gdiplus::StringTrimmingEllipsisCharacter);
  format.SetFormatFlags(Gdiplus::StringFormatFlagsNoWrap);
  Gdiplus::Font regular(L"Segoe UI", kFontSize * s, Gdiplus::FontStyleRegular,
                        Gdiplus::UnitPixel);
  Gdiplus::SolidBrush paper(brand::kPaper);
  const float text_left = (kPadding + kDot + kGap) * s;
  graphics.DrawString(text_.c_str(), -1, &regular,
                      RectF(text_left, 0, button_rect_.left - kGap * s / 2 - text_left,
                            static_cast<float>(size_.cy)),
                      &format, &paper);

  const RectF button(static_cast<float>(button_rect_.left), static_cast<float>(button_rect_.top),
                     static_cast<float>(button_rect_.right - button_rect_.left),
                     static_cast<float>(button_rect_.bottom - button_rect_.top));
  Gdiplus::GraphicsPath path;
  AddRoundRect(&path, button, 5 * s);
  Gdiplus::SolidBrush fill(hover_ ? brand::kHotHover : brand::kHot);
  graphics.FillPath(&fill, &path);
  Gdiplus::Font bold(L"Segoe UI Semibold", kFontSize * s, Gdiplus::FontStyleRegular,
                     Gdiplus::UnitPixel);
  format.SetAlignment(Gdiplus::StringAlignmentCenter);
  Gdiplus::SolidBrush white(Gdiplus::Color(255, 255, 255, 255));
  graphics.DrawString(button_.c_str(), -1, &bold, button, &format, &white);

  Gdiplus::Graphics screen(dc);
  screen.DrawImage(&buffer, 0, 0, size_.cx, size_.cy);
}

bool SessionPill::OverButton(POINT point) const { return ::PtInRect(&button_rect_, point); }

void SessionPill::SetHover(bool hover) {
  if (hover_ == hover) return;
  hover_ = hover;
  ::InvalidateRect(window_, nullptr, FALSE);
}

LRESULT CALLBACK SessionPill::WndProc(HWND window, UINT message, WPARAM wparam,
                                      LPARAM lparam) noexcept {
  if (message == WM_NCCREATE) {
    auto* create = reinterpret_cast<CREATESTRUCTW*>(lparam);
    auto* pill = static_cast<SessionPill*>(create->lpCreateParams);
    pill->window_ = window;
    ::SetWindowLongPtrW(window, GWLP_USERDATA, reinterpret_cast<LONG_PTR>(pill));
  }
  auto* pill = reinterpret_cast<SessionPill*>(::GetWindowLongPtrW(window, GWLP_USERDATA));
  return pill ? pill->HandleMessage(message, wparam, lparam)
              : ::DefWindowProcW(window, message, wparam, lparam);
}

LRESULT SessionPill::HandleMessage(UINT message, WPARAM wparam, LPARAM lparam) noexcept {
  const POINT point = {GET_X_LPARAM(lparam), GET_Y_LPARAM(lparam)};
  switch (message) {
    case WM_MOUSEACTIVATE:
      return MA_NOACTIVATE;
    case WM_CLOSE:
      // Alt+F4 or a task killer must not remove the indicator.
      return 0;
    case WM_ERASEBKGND:
      return 1;
    case WM_PAINT: {
      PAINTSTRUCT paint;
      HDC dc = ::BeginPaint(window_, &paint);
      Paint(dc);
      ::EndPaint(window_, &paint);
      return 0;
    }
    case WM_PRINTCLIENT:
      // Lets PrintWindow draw the bar for the documentation; screen capture can't see it.
      Paint(reinterpret_cast<HDC>(wparam));
      return 0;
    case WM_TIMER:
      // Another topmost window may have covered the bar, or something may have hidden it.
      ::SetWindowPos(window_, HWND_TOPMOST, 0, 0, 0, 0,
                     SWP_NOMOVE | SWP_NOSIZE | SWP_NOACTIVATE | SWP_SHOWWINDOW);
      return 0;
    case WM_LBUTTONDOWN:
      ::SetCapture(window_);
      if (OverButton(point)) {
        pressed_ = true;
      } else {
        dragging_ = true;
        drag_offset_ = point.x;
      }
      return 0;
    case WM_MOUSEMOVE: {
      if (dragging_) {
        POINT cursor;
        ::GetCursorPos(&cursor);
        MoveTo(cursor.x - drag_offset_);
        return 0;
      }
      SetHover(OverButton(point));
      TRACKMOUSEEVENT track = {sizeof(track), TME_LEAVE, window_, 0};
      ::TrackMouseEvent(&track);
      return 0;
    }
    case WM_MOUSELEAVE:
      SetHover(false);
      return 0;
    case WM_LBUTTONUP: {
      const bool end = pressed_ && OverButton(point);
      pressed_ = dragging_ = false;
      ::ReleaseCapture();
      if (end) on_end_();
      return 0;
    }
    case WM_CAPTURECHANGED:
      pressed_ = dragging_ = false;
      return 0;
    case WM_DPICHANGED:
    case WM_DISPLAYCHANGE:
    case WM_SETTINGCHANGE:
      if (::IsWindowVisible(window_)) Layout();
      return 0;
    case WM_NCDESTROY:
      window_ = nullptr;
      return 0;
  }
  return ::DefWindowProcW(window_, message, wparam, lparam);
}
