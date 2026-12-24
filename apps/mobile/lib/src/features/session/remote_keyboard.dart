import 'package:ard_protocol/ard_protocol.dart' show KeyStroke, RemoteKey;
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
  final Set<LogicalKeyboardKey> _held = {};
  TextInputConnection? _connection;
  TypingValue _value = TypingValue.empty;
  bool _wasVisible = false;

  SessionDesk get _desk => widget.desk;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _desk.addListener(_onDesk);
    _focus.addListener(() {
      if (!_focus.hasFocus) _releaseHeld();
    });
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

  void _onDesk() {
    if (_desk.isKeyboardOpen) {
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

  // Hardware keyboard.

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    final key = remoteKeyFor(event.logicalKey) ?? _shortcutKey(event);
    if (event is KeyUpEvent) {
      if (!_held.remove(event.logicalKey)) return KeyEventResult.ignored;
      if (key != null) _desk.session.send(KeyStroke(key: key, down: false));
      return KeyEventResult.handled;
    }
    if (key != null) {
      _held.add(event.logicalKey);
      _desk.session.send(KeyStroke(key: key, down: true));
      return KeyEventResult.handled;
    }
    final text = event.character;
    if (text == null || text.isEmpty || text.codeUnitAt(0) < 0x20) return KeyEventResult.ignored;
    _desk.input.type([TypeText(text)]);
    return KeyEventResult.handled;
  }

  /// With Ctrl, Alt or Win held, a letter is a shortcut and not text.
  RemoteKey? _shortcutKey(KeyEvent event) {
    if (_held.contains(event.logicalKey)) return keyForCharacter(event.logicalKey.keyLabel);
    final keyboard = HardwareKeyboard.instance;
    final isShortcut =
        keyboard.isControlPressed ||
        keyboard.isMetaPressed ||
        _held.contains(LogicalKeyboardKey.altLeft);
    return isShortcut ? keyForCharacter(event.logicalKey.keyLabel) : null;
  }

  /// A key whose release never arrives would repeat on the PC for ever.
  void _releaseHeld() {
    for (final logical in _held) {
      final key = remoteKeyFor(logical) ?? keyForCharacter(logical.keyLabel);
      if (key != null) _desk.session.send(KeyStroke(key: key, down: false));
    }
    _held.clear();
  }

  @override
  Widget build(BuildContext context) =>
      Focus(focusNode: _focus, autofocus: true, onKeyEvent: _onKey, child: widget.child);
}
