/// Allows bursts up to [capacity] and [refillPerSecond] on average.
class TokenBucket {
  TokenBucket({required this.capacity, required this.refillPerSecond, DateTime Function()? clock})
    : _clock = clock ?? DateTime.now,
      _tokens = capacity.toDouble() {
    _updatedAt = _clock();
  }

  final int capacity;
  final double refillPerSecond;
  final DateTime Function() _clock;
  double _tokens;
  late DateTime _updatedAt;

  bool tryTake() {
    _refill();
    if (_tokens < 1) return false;
    _tokens--;
    return true;
  }

  bool get isFull {
    _refill();
    return _tokens >= capacity;
  }

  void _refill() {
    final now = _clock();
    final elapsed = now.difference(_updatedAt).inMicroseconds / Duration.microsecondsPerSecond;
    _updatedAt = now;
    // A system clock that is set back must not take tokens away.
    if (elapsed > 0) _tokens = (_tokens + elapsed * refillPerSecond).clamp(0, capacity).toDouble();
  }
}

/// One [TokenBucket] per key, for limits per source address or device.
class KeyedRateLimiter {
  KeyedRateLimiter({
    required this.capacity,
    required this.refillPerSecond,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  static const int _pruneAbove = 1000;

  final int capacity;
  final double refillPerSecond;
  final DateTime Function() _clock;
  final Map<String, TokenBucket> _buckets = {};

  bool tryTake(String key) {
    // A full bucket behaves like a new one, so dropping it loses nothing.
    if (_buckets.length > _pruneAbove) _buckets.removeWhere((_, bucket) => bucket.isFull);
    return _buckets
        .putIfAbsent(
          key,
          () => TokenBucket(capacity: capacity, refillPerSecond: refillPerSecond, clock: _clock),
        )
        .tryTake();
  }
}
