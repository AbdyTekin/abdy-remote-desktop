import 'package:ard_protocol/ard_protocol.dart' show RemoteKey;
import 'package:flutter/foundation.dart';

enum ModifierState { off, once, locked }

/// Ctrl, Alt, Shift and Win on the shortcut bar (FR-23).
///
/// One tap applies to the next key, a double tap locks the key until it is tapped again.
/// Nothing is pressed on the PC until a real key follows, so a forgotten modifier can never
/// leave a key stuck there.
class StickyModifiers extends ChangeNotifier {
  StickyModifiers({DateTime Function()? clock}) : _clock = clock ?? DateTime.now;

  static const Duration doubleTapWindow = Duration(milliseconds: 350);

  final DateTime Function() _clock;
  final Map<RemoteKey, ModifierState> _states = {};
  RemoteKey? _lastTapped;
  DateTime? _lastTapAt;

  ModifierState stateOf(RemoteKey key) => _states[key] ?? ModifierState.off;

  /// In the order in which they were chosen, which is the order they are pressed in.
  List<RemoteKey> get active => List.unmodifiable(_states.keys);

  bool get isActive => _states.isNotEmpty;

  void tap(RemoteKey key) {
    assert(key.isModifier, 'only modifiers can be sticky');
    final now = _clock();
    final isDouble =
        _lastTapped == key &&
        _lastTapAt != null &&
        now.difference(_lastTapAt!) <= doubleTapWindow;
    switch (stateOf(key)) {
      case ModifierState.off:
        _states[key] = ModifierState.once;
      case ModifierState.once when isDouble:
        _states[key] = ModifierState.locked;
      case ModifierState.once || ModifierState.locked:
        _states.remove(key);
    }
    _lastTapped = key;
    _lastTapAt = now;
    notifyListeners();
  }

  /// Adds the active modifiers to [keys] and releases those that were meant for one key.
  List<RemoteKey> combine(List<RemoteKey> keys) {
    final combined = [...active.where((key) => !keys.contains(key)), ...keys];
    releaseOnce();
    // The protocol allows six keys at a time.
    return combined.length > 6 ? combined.sublist(combined.length - 6) : combined;
  }

  void releaseOnce() {
    final before = _states.length;
    _states.removeWhere((_, state) => state == ModifierState.once);
    if (_states.length != before) notifyListeners();
  }

  void clear() {
    if (_states.isEmpty) return;
    _states.clear();
    notifyListeners();
  }
}
