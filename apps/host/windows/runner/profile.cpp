#include "profile.h"

#include <windows.h>

std::wstring ProfileName() {
  wchar_t buffer[64] = {};
  const DWORD length = ::GetEnvironmentVariableW(L"ARD_PROFILE", buffer, 64);
  std::wstring name;
  if (length == 0 || length >= 64) return name;
  for (const wchar_t c : std::wstring(buffer, length)) {
    if ((c >= L'a' && c <= L'z') || (c >= L'0' && c <= L'9') || c == L'-') {
      name.push_back(c);
    }
  }
  return name;
}

std::wstring ProfileScoped(const std::wstring& base) {
  const std::wstring profile = ProfileName();
  return profile.empty() ? base : base + L"." + profile;
}
