import 'package:ard_protocol/ard_protocol.dart';

import 'macro.dart';
import 'shortcut_layout.dart';

/// A macro or shortcut bar that came back from the server and that this phone didn't write.
///
/// The server could have changed it, so it does nothing until the user has seen its content
/// and agreed (PRD section 8).
class RestoredRecord {
  const RestoredRecord._({
    required this.hostId,
    required this.kind,
    required this.id,
    required this.updatedAt,
    required this.isDeletion,
    required this.replacesLocal,
    this.macro,
    this.layout,
  });

  /// Null when this version of the app can't show the content completely. Such a record must
  /// not be offered for approval.
  static RestoredRecord? tryCreate({
    required String hostId,
    required SyncKind kind,
    required String id,
    required int updatedAt,
    required Map<String, Object?> body,
    required bool isDeletion,
    required bool replacesLocal,
  }) {
    try {
      return RestoredRecord._(
        hostId: hostId,
        kind: kind,
        id: id,
        updatedAt: updatedAt,
        isDeletion: isDeletion,
        replacesLocal: replacesLocal,
        macro: kind == SyncKind.macro && !isDeletion
            ? Macro.fromData(hostId: hostId, id: id, data: body)
            : null,
        layout: kind == SyncKind.shortcutLayout && !isDeletion
            ? ShortcutLayout.fromData(body)
            : null,
      );
    } on ProtocolException {
      return null;
    }
  }

  final String hostId;
  final SyncKind kind;
  final String id;
  final int updatedAt;

  /// The record was deleted elsewhere, and this phone still has it.
  final bool isDeletion;

  /// This phone has its own version, which stays in use until the user decides.
  final bool replacesLocal;
  final Macro? macro;
  final ShortcutLayout? layout;
}

/// Thrown when a macro is too long for the backup.
class RecordTooLargeException implements Exception {
  const RecordTooLargeException();
}
