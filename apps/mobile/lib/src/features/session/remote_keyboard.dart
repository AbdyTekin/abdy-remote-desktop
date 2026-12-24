import 'package:ard_protocol/ard_protocol.dart' show KeyCombo, KeyStroke, RemoteKey;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../session/keyboard_map.dart';
import '../../session/typing.dart';
import 'session_desk.dart';

/// Connects the Android keyboard and a hardware keyboard to the PC (FR-22, FR-25).
///
/// There is no visible text field. The keyboard edits an invisible one, and every change is
/// turned into keystrokes at once.
class RemoteKeyboard extends StatefulWidget {
  const RemoteKeyboard({required this.desk, required this.child, super.key});

  final SessionDesk desk;
  final Widget child;

  @override
  State<RemoteKeyboard> createState() => _RemoteKeyboardState();
}

class _RemoteKeyboardState extends State<RemoteKeyboard>
    with WidgetsBindingObserver, TextInputClient {
  /// The keyboard needs some context for its suggestions, but not the whole letter.
  static const int _maxLength = 400;

  final FocusNode _focus = FocusNode(debugLabel: 'remote keyboard');
  final Set<RemoteKey> _heldModifiers = {};
  TextInputConnection? _connection;
  TypingValue _value = TypingValue.empty;
  bool _wasVisible = false;
  bool _isVisible = true;

  SessionDesk get _desk => widget.desk;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _desk.addListener(_onDesk);
    _focus.addListener(_onFocus);
  }

  @override
  void didUpdateWidget(RemoteKeyboard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.desk == widget.desk) return;
    oldWidget.desk.removeListener(_onDesk);
    widget.desk.addListener(_onDesk);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _desk.removeListener(_onDesk);
    _releaseHeld();
    _connection?.close();
    _focus.dispose();
    super.dispose();
  }

  /// The lock screen and other pages take the focus away. Android's keyboard doesn't care
  /// and would go on typing on the PC, so its connection has to end as well.
  void _onFocus() {
    if (_focus.hasFocus) return;
    _releaseHeld();
    if (_connection == null) return;
    _close();
    _desk.isKeyboardOpen = false;
  }

  /// Takes the focus back when the page is visible again, for a hardware keyboard.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final isVisible = TickerMode.valuesOf(context).enabled;
    if (isVisible && !_isVisible) _focus.requestFocus();
    _isVisible = isVisible;
  }

  void _onDesk() {
    if (_desk.isKeyboardOpen && !_desk.usesOwnKeyboard) {
      _open();
    } else {
      _close();
    }
  }

  void _open() {
    if (_connection?.attached ?? false) {
      _connection!.show();
      return;
    }
    _focus.requestFocus();
    _value = TypingValue.empty;
    _wasVisible = false;
    _connection = TextInput.attach(
      this,
      TextInputConfiguration(
        viewId: View.of(context).viewId,
        // Multiline makes the Enter key insert a line break, which then becomes Enter.
        inputType: TextInputType.multiline,
        inputAction: TextInputAction.newline,
        // What is typed here belongs to the PC; the keyboard must not learn it.
        enableIMEPersonalizedLearning: false,
        keyboardAppearance: Brightness.dark,
      ),
    );
    _push();
    _connection!.show();
  }

  void _close() {
    _connection?.close();
    _connection = null;
  }

  /// The user closed the keyboard with Android's own button.
  @override
  void didChangeMetrics() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _connection == null) return;
      final isVisible = MediaQuery.viewInsetsOf(context).bottom > 0;
      if (_wasVisible && !isVisible) _desk.isKeyboardOpen = false;
      _wasVisible = isVisible;
    });
  }

  void _push() => _connection?.setEditingState(
    TextEditingValue(
      text: _value.text,
      selection: TextSelection.collapsed(offset: _value.cursor),
    ),
  );

  // TextInputClient.

  @override
  TextEditingValue? get currentTextEditingValue => TextEditingValue(
    text: _value.text,
    selection: TextSelection.collapsed(offset: _value.cursor),
  );

  @override
  AutofillScope? get currentAutofillScope => null;

  @override
  void updateEditingValue(TextEditingValue value) {
    // An edit can still be on its way when the connection is closed.
    if (_connection == null) return;
    final cursor = value.selection.isValid ? value.selection.extentOffset : value.text.length;
    final next = TypingValue(value.text, cursor);
    final typed = _desk.input.type(diffTyping(_value, next));
    _value = next;
    final isComposing = value.composing.isValid && !value.composing.isCollapsed;
    final lostPadding = next.cursor < 2;
    final isLong = next.text.length > _maxLength && !isComposing;
    // After Enter or a shortcut the text on the phone says nothing about the PC any more.
    if (!typed || value.text.endsWith('\n') || lostPadding || isLong) {
      _value = TypingValue.empty;
      _push();
    }
  }

  @override
  void performAction(TextInputAction action) {
    if (_connection == null) return;
    // Some keyboards send this instead of a line break.
    _desk.input.press([RemoteKey.enter]);
  }

  @override
  void connectionClosed() {
    _connection?.connectionClosedReceived();
    _connection = null;
    _desk.isKeyboardOpen = false;
  }

  @override
  void performPrivateCommand(String action, Map<String, Object?> data) {}

  @override
  void updateFloatingCursor(RawFloatingCursorPoint point) {}

  @override
  void showAutocorrectionPromptRect(int start, int end) {}

  // Keys: from a hardware keyboard, but also Backspace of some on-screen keyboards.

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    final key = remoteKeyFor(event.logicalKey) ?? _shortcutKey(event);
    if (key != null && key.isModifier) {
      _onModifier(event, key);
      return KeyEventResult.handled;
    }
    if (event is KeyUpEvent) {
      return key != null ? KeyEventResult.handled : KeyEventResult.ignored;
    }
    if (key != null) {
      // A complete press for each event. If the release got lost on its way, a key that was
      // only pressed would stay down on the PC.
      _desk.session.send(KeyCombo(_desk.modifiers.combine([key])));
      _mirror(key);
      return KeyEventResult.handled;
    }
    final text = event.character;
    if (text == null || text.isEmpty || text.codeUnitAt(0) < 0x20) return KeyEventResult.ignored;
    _desk.input.type([TypeText(text)]);
    _setValue(_value.inserting(text));
    return KeyEventResult.handled;
  }

  void _onModifier(KeyEvent event, RemoteKey key) {
    if (event is KeyDownEvent && _heldModifiers.add(key)) {
      _desk.session.send(KeyStroke(key: key, down: true));
    } else if (event is KeyUpEvent && _heldModifiers.remove(key)) {
      _desk.session.send(KeyStroke(key: key, down: false));
    }
  }

  /// With Ctrl, Alt or Win held, a letter is a shortcut and not text.
  RemoteKey? _shortcutKey(KeyEvent event) {
    final isShortcut = _heldModifiers.any((key) => key != RemoteKey.shift);
    return isShortcut ? keyForCharacter(event.logicalKey.keyLabel) : null;
  }

  /// Keeps the on-screen keyboard's idea of the text right. It doesn't see keys that were
  /// handled here, and would otherwise correct words that are no longer there.
  void _mirror(RemoteKey key) =>
      _setValue(key == RemoteKey.backspace ? _value.deleting() : TypingValue.empty);

  void _setValue(TypingValue value) {
    final next = value.cursor < 2 ? TypingValue.empty : value;
    if (next == _value) return;
    _value = next;
    _push();
  }

  void _releaseHeld() {
    for (final key in _heldModifiers) {
      _desk.session.send(KeyStroke(key: key, down: false));
    }
    _heldModifiers.clear();
  }

  @override
  Widget build(BuildContext context) =>
      Focus(focusNode: _focus, autofocus: true, onKeyEvent: _onKey, child: widget.child);
}
