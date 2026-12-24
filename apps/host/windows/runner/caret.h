#ifndef RUNNER_CARET_H_
#define RUNNER_CARET_H_

#include <windows.h>

#include <mutex>
#include <optional>
#include <thread>

// Finds the text cursor of the window that has the focus: only where it is, never what is
// written there. Asking another program can take a while or hang, so this happens in a
// thread of its own.
class CaretReader {
 public:
  CaretReader() = default;
  ~CaretReader();
  CaretReader(const CaretReader&) = delete;
  CaretReader& operator=(const CaretReader&) = delete;

  // Starts a search and posts |message| to |window| when it is done. Returns false while
  // the previous one is still running.
  bool Start(HWND window, UINT message);

  // Result of the last search in physical pixels; empty when no caret was found.
  std::optional<RECT> Take();

 private:
  std::thread thread_;
  std::mutex mutex_;
  bool running_ = false;
  std::optional<RECT> result_;
};

// The search itself. Blocks.
std::optional<RECT> FindCaret();

#endif  // RUNNER_CARET_H_
