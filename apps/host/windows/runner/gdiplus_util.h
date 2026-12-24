#ifndef RUNNER_GDIPLUS_UTIL_H_
#define RUNNER_GDIPLUS_UTIL_H_

#include <windows.h>
#include <objidl.h>

#include <algorithm>

// gdiplus.h uses unqualified min and max, which NOMINMAX removes.
namespace Gdiplus {
using std::max;
using std::min;
}  // namespace Gdiplus
#include <gdiplus.h>

// Brand colors, the same values as ArdColors in packages/ui.
namespace brand {
inline const Gdiplus::Color kInk(255, 0x16, 0x21, 0x1F);
inline const Gdiplus::Color kInkRaised(255, 0x24, 0x33, 0x2F);
inline const Gdiplus::Color kPaper(255, 0xF3, 0xF5, 0xF0);
inline const Gdiplus::Color kTealLight(255, 0x7F, 0xD1, 0xC0);
inline const Gdiplus::Color kHot(255, 0xC8, 0x40, 0x1B);
inline const Gdiplus::Color kHotHover(255, 0xDB, 0x54, 0x2E);
inline const Gdiplus::Color kHotLight(255, 0xFF, 0x9A, 0x70);
}  // namespace brand

// Keeps GDI+ running for as long as one instance exists.
class GdiplusSession {
 public:
  GdiplusSession() {
    Gdiplus::GdiplusStartupInput input;
    Gdiplus::GdiplusStartup(&token_, &input, nullptr);
  }
  ~GdiplusSession() { Gdiplus::GdiplusShutdown(token_); }
  GdiplusSession(const GdiplusSession&) = delete;
  GdiplusSession& operator=(const GdiplusSession&) = delete;

 private:
  ULONG_PTR token_ = 0;
};

#endif  // RUNNER_GDIPLUS_UTIL_H_
