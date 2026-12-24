import 'dart:async';

import 'package:ard_protocol/ard_protocol.dart' show RemoteKey;
import 'package:material_ui/material_ui.dart';

import '../../app/texts.dart';
import '../../session/session_input.dart';
import '../../session/sticky_modifiers.dart';
import '../../session/typing.dart';
import '../macros/macro_visuals.dart';
import 'session_colors.dart';
import 'session_desk.dart';

/// The app's own keyboard (FR-22). Android's keyboard is opaque and pushes the picture away;
/// this one lies over it and lets it shine through. Turkish Q layout, five rows.
class OwnKeyboard extends StatefulWidget {
  const OwnKeyboard({required this.desk, required this.opacity, super.key});

  static const int rows = 5;

  final SessionDesk desk;

  /// How dark the keys are, from 0 to 1.
  final double opacity;

  @override
  State<OwnKeyboard> createState() => _OwnKeyboardState();
}

enum _Shift { off, once, locked }

/// One key and its width in twelfths of a row.
sealed class _Key {
  const _Key([this.flex = 4]);

  /// In quarters of a normal key, so that a row has 48.
  final int flex;
}

class _Letter extends _Key {
  const _Letter(this.text);

  final String text;
}

class _Press extends _Key {
  const _Press(this.key, {int flex = 4, this.icon, this.repeats = false}) : super(flex);

  final RemoteKey key;
  final IconData? icon;
  final bool repeats;
}

class _Modifier extends _Key {
  const _Modifier(this.key, [super.flex]);

  final RemoteKey key;
}

class _Space extends _Key {
  const _Space() : super(13);
}

class _ShiftKey extends _Key {
  const _ShiftKey();
}

class _LayerKey extends _Key {
  const _LayerKey() : super(5);
}

class _HideKey extends _Key {
  const _HideKey() : super(6);
}

class _OwnKeyboardState extends State<OwnKeyboard> {
  _Shift _shift = _Shift.off;
  bool _hasSymbols = false;
  DateTime? _lastShift;
  bool _isEnabled = true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _isEnabled = TickerMode.valuesOf(context).enabled;
  }

  static List<_Key> _letters(String text) => [for (final letter in text.split('')) _Letter(letter)];

  static final List<_Key> _bottom = [
    const _LayerKey(),
    const _Modifier(RemoteKey.ctrl, 5),
    const _Modifier(RemoteKey.alt, 5),
    const _Space(),
    const _Press(RemoteKey.arrowLeft, repeats: true),
    const _Press(RemoteKey.arrowRight, repeats: true),
    const _Press(RemoteKey.enter, flex: 6, icon: Icons.keyboard_return),
    const _HideKey(),
  ];

  static const _Key _backspace = _Press(
    RemoteKey.backspace,
    icon: Icons.backspace_outlined,
    repeats: true,
  );

  static final List<List<_Key>> _letterRows = [
    _letters('1234567890*-'),
    _letters('qwertyuıopğü'),
    _letters('asdfghjklşi,'),
    [const _ShiftKey(), ..._letters('zxcvbnmöç.'), _backspace],
    _bottom,
  ];

  static final List<List<_Key>> _symbolRows = [
    _letters('!@#\$%^&*()_+'),
    _letters('[]{}<>/\\|~`='),
    [
      ..._letters(':;\'"?€₺°'),
      const _Press(RemoteKey.pageUp, flex: 8),
      const _Press(RemoteKey.pageDown, flex: 8),
    ],
    [
      const _Press(RemoteKey.escape, flex: 6),
      const _Press(RemoteKey.tab, flex: 6),
      const _Modifier(RemoteKey.win, 6),
      const _Press(RemoteKey.delete, flex: 6, repeats: true),
      const _Press(RemoteKey.home, flex: 6),
      const _Press(RemoteKey.end, flex: 6),
      const _Press(RemoteKey.arrowUp, repeats: true),
      const _Press(RemoteKey.arrowDown, repeats: true),
      _backspace,
    ],
    _bottom,
  ];

  /// Turkish has two letters I, which `toUpperCase` doesn't know.
  String _cased(String letter) => _shift == _Shift.off
      ? letter
      : switch (letter) {
          'i' => 'İ',
          'ı' => 'I',
          _ => letter.toUpperCase(),
        };

  void _onKey(_Key key) {
    // The app was locked under a finger that still holds a key.
    if (!_isEnabled) return;
    final desk = widget.desk;
    switch (key) {
      case _Letter(:final text):
        desk
          ..feel(HapticCue.key)
          ..input.type([TypeText(_cased(text))]);
        if (_shift == _Shift.once) setState(() => _shift = _Shift.off);
      case _Space():
        desk
          ..feel(HapticCue.key)
          ..input.type(const [TypeText(' ')]);
      case _Press(:final key):
        desk.input.press([key]);
      case _Modifier(:final key):
        desk
          ..feel(HapticCue.key)
          ..modifiers.tap(key);
      case _ShiftKey():
        desk.feel(HapticCue.key);
        final now = DateTime.now();
        final last = _lastShift;
        final isDouble = last != null && now.difference(last) <= StickyModifiers.doubleTapWindow;
        _lastShift = now;
        setState(() {
          _shift = switch (_shift) {
            _Shift.off => _Shift.once,
            _Shift.once when isDouble => _Shift.locked,
            _ => _Shift.off,
          };
        });
      case _LayerKey():
        desk.feel(HapticCue.key);
        setState(() => _hasSymbols = !_hasSymbols);
      case _HideKey():
        desk.isKeyboardOpen = false;
    }
  }

  @override
  Widget build(BuildContext context) => Listener(
    // A finger between two keys must not click on the PC.
    behavior: HitTestBehavior.opaque,
    child: ListenableBuilder(
      listenable: widget.desk.modifiers,
      builder: (context, _) => Padding(
        padding: const EdgeInsets.all(2),
        child: Column(
          children: [
            for (final row in _hasSymbols ? _symbolRows : _letterRows)
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final key in row)
                      Expanded(
                        flex: key.flex,
                        child: _KeyCap(
                          opacity: widget.opacity,
                          isActive: _isActive(key),
                          isLocked: _isLocked(key),
                          repeats: key is _Space || key is _Press && key.repeats,
                          label: _semantics(context.l10n, key),
                          onPress: () => _onKey(key),
                          child: _face(key),
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    ),
  );

  bool _isActive(_Key key) => switch (key) {
    _ShiftKey() => _shift != _Shift.off,
    _Modifier(:final key) => widget.desk.modifiers.stateOf(key) != ModifierState.off,
    _ => false,
  };

  bool _isLocked(_Key key) => switch (key) {
    _ShiftKey() => _shift == _Shift.locked,
    _Modifier(:final key) => widget.desk.modifiers.stateOf(key) == ModifierState.locked,
    _ => false,
  };

  String _semantics(L10n l10n, _Key key) => switch (key) {
    _Letter(:final text) => _cased(text),
    _Space() => keySemantics(l10n, const [RemoteKey.space]),
    _Press(:final key) || _Modifier(:final key) => keySemantics(l10n, [key]),
    _ShiftKey() => l10n.keyboardShift,
    _LayerKey() => _hasSymbols ? l10n.keyboardLetters : l10n.keyboardSymbols,
    _HideKey() => l10n.keyboardHide,
  };

  Widget _face(_Key key) => switch (key) {
    _Letter(:final text) => Text(_cased(text)),
    _Space() => const Icon(Icons.space_bar),
    _Press(:final IconData icon) => Icon(icon),
    _Press(:final key) || _Modifier(:final key) => Text(keyLabel(key)),
    _ShiftKey() => const Icon(Icons.arrow_upward),
    _LayerKey() => Text(_hasSymbols ? 'abc' : '#+='),
    _HideKey() => const Icon(Icons.keyboard_hide_outlined),
  };
}

class _KeyCap extends StatefulWidget {
  const _KeyCap({
    required this.opacity,
    required this.isActive,
    required this.isLocked,
    required this.repeats,
    required this.label,
    required this.onPress,
    required this.child,
  });

  final double opacity;
  final bool isActive;
  final bool isLocked;
  final bool repeats;
  final String label;
  final VoidCallback onPress;
  final Widget child;

  @override
  State<_KeyCap> createState() => _KeyCapState();
}

class _KeyCapState extends State<_KeyCap> {
  static const Duration _repeatDelay = Duration(milliseconds: 420);
  static const Duration _repeatPause = Duration(milliseconds: 55);

  /// Readable over a white window as well, through which the key's own colour hardly shows.
  static const List<Shadow> _shadows = [Shadow(blurRadius: 3), Shadow(blurRadius: 1)];

  Timer? _repeat;
  int? _pointer;

  @override
  void dispose() {
    _repeat?.cancel();
    super.dispose();
  }

  /// On touch and not on release: with two thumbs the next key goes down before this one is up.
  void _onDown(PointerDownEvent event) {
    if (_pointer != null) return;
    setState(() => _pointer = event.pointer);
    widget.onPress();
    if (!widget.repeats) return;
    _repeat = Timer(_repeatDelay, () {
      _repeat = Timer.periodic(_repeatPause, (_) => widget.onPress());
    });
  }

  void _onEnd(PointerEvent event) {
    if (event.pointer != _pointer) return;
    _repeat?.cancel();
    if (mounted) setState(() => _pointer = null);
  }

  @override
  Widget build(BuildContext context) {
    final isLit = widget.isActive || _pointer != null;
    final color = isLit ? SessionColors.onAccent : Colors.white;
    return Semantics(
      button: true,
      toggled: widget.isActive ? true : null,
      label: widget.label,
      excludeSemantics: true,
      onTap: widget.onPress,
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: _onDown,
        onPointerUp: _onEnd,
        onPointerCancel: _onEnd,
        child: Padding(
          padding: const EdgeInsets.all(2),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: isLit
                  ? SessionColors.accent.withValues(alpha: 0.9)
                  : Colors.black.withValues(alpha: widget.opacity),
              borderRadius: BorderRadius.circular(7),
              border: Border.all(
                color: Colors.white.withValues(alpha: widget.isLocked ? 1 : 0.28),
                width: widget.isLocked ? 2 : 1,
              ),
            ),
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: IconTheme(
                  data: IconThemeData(size: 20, color: color, shadows: isLit ? null : _shadows),
                  child: DefaultTextStyle(
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: color,
                      shadows: isLit ? null : _shadows,
                    ),
                    child: MediaQuery.withNoTextScaling(child: widget.child),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
