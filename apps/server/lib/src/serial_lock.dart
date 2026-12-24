import 'dart:async';

/// Runs asynchronous sections one after the other, in the order they were requested.
class SerialLock {
  Future<void> _tail = Future.value();

  Future<T> run<T>(Future<T> Function() section) {
    final result = _tail.then((_) => section());
    // The next section must run even when this one fails; the caller gets the error.
    _tail = result.then((_) {}, onError: (Object _) {});
    return result;
  }
}
