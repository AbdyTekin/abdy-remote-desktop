#ifndef RUNNER_SINGLE_INSTANCE_H_
#define RUNNER_SINGLE_INSTANCE_H_

#include <windows.h>

// Lets only one host run per user and profile. Two hosts would fight over the server
// connection and could both show a pairing code.
class SingleInstance {
 public:
  SingleInstance();
  ~SingleInstance();
  SingleInstance(const SingleInstance&) = delete;
  SingleInstance& operator=(const SingleInstance&) = delete;

  bool is_first() const { return is_first_; }

  // Asks the running instance to show its window.
  static void SignalFirst();

  // Message the first instance receives from SignalFirst().
  static UINT ShowMessage();

 private:
  HANDLE mutex_ = nullptr;
  bool is_first_ = false;
};

#endif  // RUNNER_SINGLE_INSTANCE_H_
