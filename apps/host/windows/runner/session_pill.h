#ifndef RUNNER_SESSION_PILL_H_
#define RUNNER_SESSION_PILL_H_

#include <windows.h>

#include <functional>
#include <string>

// Small always-on-top bar that names the connected phone while a session runs (FR-06).
//
// It is a plain Win32 window on purpose: it stays visible when the Flutter window is
// hidden, never takes the keyboard focus and can't be closed. Only the end of the
// session, which its button triggers, removes it.
class SessionPill {
 public:
  explicit SessionPill(std::function<void()> on_end);
  ~SessionPill();
  SessionPill(const SessionPill&) = delete;
  SessionPill& operator=(const SessionPill&) = delete;

  // |screen| is true while the desktop is streamed, false for a data-only connection.
  // Returns false when the bar isn't on the screen; then no session may run.
  bool Show(const std::wstring& text, const std::wstring& button, bool screen);
  void Hide();

  HWND window() const { return window_; }

 private:
  static LRESULT CALLBACK WndProc(HWND window, UINT message, WPARAM wparam,
                                  LPARAM lparam) noexcept;
  LRESULT HandleMessage(UINT message, WPARAM wparam, LPARAM lparam) noexcept;

  bool EnsureWindow();
  void Layout();
  void Paint(HDC dc);
  void SetHover(bool hover);
  bool OverButton(POINT point) const;
  void MoveTo(int x);

  const std::function<void()> on_end_;
  HWND window_ = nullptr;
  std::wstring text_;
  std::wstring button_;
  bool screen_ = true;
  bool hover_ = false;
  bool pressed_ = false;
  bool dragging_ = false;
  int drag_offset_ = 0;
  // Horizontal position as a fraction of the free width, so it survives a new resolution.
  double anchor_ = 0.5;
  UINT dpi_ = 96;
  SIZE size_ = {};
  RECT button_rect_ = {};
};

#endif  // RUNNER_SESSION_PILL_H_
