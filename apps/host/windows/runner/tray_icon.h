#ifndef RUNNER_TRAY_ICON_H_
#define RUNNER_TRAY_ICON_H_

#include <windows.h>
#include <shellapi.h>

#include <functional>
#include <string>
#include <vector>

struct TrayMenuItem {
  std::string id;      // Empty for a separator.
  std::wstring label;
  bool is_default = false;
};

enum class TrayState { kOffline, kReady, kSession };

// Notification area icon with a menu and short notifications.
class TrayIcon {
 public:
  static constexpr UINT kCallbackMessage = WM_APP + 1;

  TrayIcon(HWND window, std::function<void()> on_open,
           std::function<void(const std::string&)> on_menu);
  ~TrayIcon();
  TrayIcon(const TrayIcon&) = delete;
  TrayIcon& operator=(const TrayIcon&) = delete;

  void Update(TrayState state, const std::wstring& tooltip,
              std::vector<TrayMenuItem> menu);
  void Notify(const std::wstring& title, const std::wstring& body);

  // Returns true when the message belonged to the icon.
  bool HandleMessage(UINT message, WPARAM wparam, LPARAM lparam);

 private:
  NOTIFYICONDATAW BaseData() const;
  void Add();
  void Refresh();
  void ShowMenu();
  HICON DrawIcon() const;

  const HWND window_;
  const std::function<void()> on_open_;
  const std::function<void(const std::string&)> on_menu_;
  const UINT taskbar_created_;
  TrayState state_ = TrayState::kOffline;
  std::wstring tooltip_;
  std::vector<TrayMenuItem> menu_;
  HICON icon_ = nullptr;
  bool added_ = false;
};

#endif  // RUNNER_TRAY_ICON_H_
