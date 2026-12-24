#ifndef RUNNER_SYSTEM_INFO_H_
#define RUNNER_SYSTEM_INFO_H_

#include <flutter/encodable_value.h>

#include <string>
#include <vector>

// Raw counters for the PC panel (FR-40). Rates and percentages are computed in Dart,
// where they can be tested.
flutter::EncodableMap ReadSystemSnapshot();

// MAC addresses of physical wired adapters, for Wake-on-LAN (FR-08).
flutter::EncodableList WiredMacAddresses();

// Sets the volume of the default output, 0..1, and unmutes it when it becomes audible.
bool SetSystemVolume(double level);

#endif  // RUNNER_SYSTEM_INFO_H_
