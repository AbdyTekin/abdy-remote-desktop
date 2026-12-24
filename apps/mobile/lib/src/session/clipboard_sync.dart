import 'package:ard_protocol/ard_protocol.dart' show ClipboardText;

/// Decides what is worth sending so that two clipboards never play ping-pong (FR-50).
///
/// Setting a clipboard makes that side report a change. Both ends therefore remember the
/// last text they shared and stay silent when they see it again. Only a hash and the length
/// are kept: a clipboard often holds passwords.
class ClipboardSync {
  (int, int)? _shared;

  /// Returns true when [text] was copied on the phone and the PC doesn't have it yet.
  bool shouldSend(String? text) {
    if (text == null || text.isEmpty || text.length > ClipboardText.maxLength) return false;
    if (_shared == _mark(text)) return false;
    _shared = _mark(text);
    return true;
  }

  /// Returns true when [text] came from the PC and differs from what both sides have.
  bool shouldApply(String text) {
    if (text.isEmpty || _shared == _mark(text)) return false;
    _shared = _mark(text);
    return true;
  }

  static (int, int) _mark(String text) => (text.length, text.hashCode);
}
