#ifndef RUNNER_SYSTEM_POWER_H_
#define RUNNER_SYSTEM_POWER_H_

#include <windows.h>

// Puts the PC to sleep (FR-44). Returns false when Windows refused.
bool SleepSystem(HWND window);

#endif  // RUNNER_SYSTEM_POWER_H_
