#ifndef RUNNER_PROFILE_H_
#define RUNNER_PROFILE_H_

#include <string>

// Name of the isolated profile from ARD_PROFILE, or an empty string for normal use.
// Only [a-z0-9-] survives, because the name ends up in a mutex and a folder name.
std::wstring ProfileName();

// Appends the profile to |base| so that a test run never meets the real app.
std::wstring ProfileScoped(const std::wstring& base);

#endif  // RUNNER_PROFILE_H_
