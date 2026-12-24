import 'package:ard_protocol/ard_protocol.dart';

/// Keeps the text clipboards of the two devices equal (FR-50).
///
/// Only copies made during the session travel; what was on the clipboard before stays on
/// the PC.
class ClipboardSync {
  ClipboardSync({
    required Future<String?> Function() read,
    required Future<bool> Function(String text) write,
    required bool Function(ClipboardText message) send,
    required bool Function() isEnabled,
  }) : _read = read,
       _write = write,
       _send = send,
       _isEnabled = isEnabled;

  final Future<String?> Function() _read;
  final Future<bool> Function(String text) _write;
  final bool Function(ClipboardText message) _send;
  final bool Function() _isEnabled;

  /// The text both sides have. Writing it triggers a change notice here, and without this
  /// check the two devices would send the same text back and forth for ever.
  String? _shared;

  Future<void> onLocalChange() async {
    if (!_isEnabled()) return;
    final raw = await _read();
    if (raw == null || raw.isEmpty) return;
    final text = _toWire(raw);
    if (text == _shared || text.length > ClipboardText.maxLength) return;
    // Remembered only when it was sent: a refused text may be tried again.
    if (_send(ClipboardText(text))) _shared = text;
  }

  Future<void> onRemoteText(ClipboardText message) async {
    if (!_isEnabled() || message.text.isEmpty) return;
    final text = _toWire(message.text);
    if (text == _shared) return;
    final previous = _shared;
    _shared = text;
    if (!await _write(text.replaceAll('\n', '\r\n'))) _shared = previous;
  }

  /// Windows ends lines with CR LF, Android with LF.
  static String _toWire(String text) => text.replaceAll('\r\n', '\n');
}
