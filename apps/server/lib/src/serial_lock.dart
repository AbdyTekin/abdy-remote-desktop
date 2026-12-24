import 'dart:async';

/// Runs asynchronous sections one after the other, in the order they were requested.
class SerialLock {
  Future<void> _tail = Future.value();

  /// Gives up with a [TimeoutException] when [section] couldn't start within [patience].
  /// It never runs after that, so the caller can report the failure as final.
  Future<T> run<T>(Future<T> Function() section, {Duration? patience}) {
    var abandoned = false;
    final started = Completer<void>();
    final result = _tail.then((_) {
      if (abandoned) throw TimeoutException('abandoned', patience);
      started.complete();
      return section();
    });
    // The next section must run even when this one fails; the caller gets the error.
    _tail = result.then((_) {}, onError: (Object _) {});
    if (patience == null) return result;
    return started.future
        .timeout(
          patience,
          onTimeout: () {
            abandoned = true;
            throw TimeoutException('the section could not start', patience);
          },
        )
        .then((_) => result);
  }
}
