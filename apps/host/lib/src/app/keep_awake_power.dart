import '../system/power_control.dart';
import 'keep_awake.dart';

/// Asking for sleep drops the request that keeps the PC awake. When Windows refuses to
/// sleep, that request has to come back.
class KeepAwakePower implements PowerControl {
  const KeepAwakePower(this._inner, this._keepAwake);

  final PowerControl _inner;
  final KeepAwake _keepAwake;

  @override
  Future<bool> lock() => _inner.lock();

  @override
  Future<bool> sleep() async {
    var asleep = false;
    try {
      return asleep = await _inner.sleep();
    } finally {
      if (!asleep) _keepAwake.renew();
    }
  }
}
