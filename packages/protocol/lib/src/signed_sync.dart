import 'dart:convert';

import 'identity.dart';
import 'json.dart';
import 'rest.dart';

/// Signed contents of a [SyncItem].
///
/// The server stores macros and shortcut layouts, but it isn't trusted with control: a macro
/// it changed would run on the PC. The device that writes a record therefore signs it. The
/// server doesn't know about this; author, time and signature travel inside
/// [SyncItem.data] as `{v, body, at, by, sig}`.
const int kSignedSyncVersion = 1;

/// Largest body that still fits into [SyncItem.maxDataLength] together with its signature.
const int kMaxSyncBodyLength = SyncItem.maxDataLength - 512;

/// Whether [body] can be backed up at all. The server refuses a whole upload because of one
/// record that is too long.
bool fitsIntoSyncItem(Map<String, Object?> body) => jsonEncode(body).length <= kMaxSyncBodyLength;

List<int> _signingInput(SyncItem content) => utf8.encode(
  'ard-sync-v$kSignedSyncVersion\n${canonicalJson({
    'hostId': content.hostId, //
    'kind': content.kind.name,
    'id': content.id,
    'updatedAt': content.updatedAt,
    'deleted': content.deleted,
    'body': content.data,
  })}',
);

/// Wraps [content], whose data is the plain body, for the upload.
Future<SyncItem> signSyncItem(SyncItem content, DeviceIdentity identity) async => SyncItem(
  hostId: content.hostId,
  kind: content.kind,
  id: content.id,
  updatedAt: content.updatedAt,
  deleted: content.deleted,
  data: {
    'v': kSignedSyncVersion,
    'body': content.data,
    // The server shortens times that lie in the future, so the author's own is kept here.
    'at': content.updatedAt,
    'by': identity.deviceId,
    'sig': encodeBase64Url(await identity.sign(_signingInput(content))),
  },
);

/// A record as it came from the server.
class OpenedSyncItem {
  const OpenedSyncItem({required this.content, required this.isOwn, this.author});

  /// The record with its plain body.
  final SyncItem content;

  /// True only if the reader's own key signed exactly this content for exactly this record.
  final bool isOwn;

  /// Device that claims to have written the record. Only proven when [isOwn] is true.
  final String? author;
}

/// Reads a record and checks whether [ownKey] signed it. Never throws: whatever is unsigned,
/// malformed or signed by somebody else is returned as not our own.
Future<OpenedSyncItem> openSyncItem(SyncItem item, DevicePublicKey ownKey) async {
  SyncItem withBody(Map<String, Object?> body, int updatedAt) => SyncItem(
    hostId: item.hostId,
    kind: item.kind,
    id: item.id,
    updatedAt: updatedAt,
    deleted: item.deleted,
    data: body,
  );

  final json = JsonReader(item.data);
  if (item.data['v'] != kSignedSyncVersion) {
    return OpenedSyncItem(content: withBody(item.data, item.updatedAt), isOwn: false);
  }
  try {
    final body = json.object('body').raw;
    final author = json.string('by', max: 64);
    final signed = withBody(body, json.integer('at', min: 0));
    final isOwn =
        author == ownKey.deviceId &&
        await ownKey.verify(_signingInput(signed), decodeBase64Url(json.string('sig', max: 128)));
    return OpenedSyncItem(
      // An unproven time is as good as the server's.
      content: isOwn ? signed : withBody(body, item.updatedAt),
      isOwn: isOwn,
      author: author,
    );
  } on ProtocolException {
    return OpenedSyncItem(content: withBody(const {}, item.updatedAt), isOwn: false);
  } on StackOverflowError {
    // Thousands of nested lists; nothing this app writes looks like that.
    return OpenedSyncItem(content: withBody(const {}, item.updatedAt), isOwn: false);
  }
}
