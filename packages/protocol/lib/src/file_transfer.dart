import 'dart:convert';
import 'dart:typed_data';

import 'json.dart';

const int kMaxFileSize = 4 * 1024 * 1024 * 1024;

/// Text messages on the reliable `file` channel. File content travels on the same
/// channel as binary [FileChunk]s, so the order between the two is guaranteed.
///
/// Sender: [FileOffer], wait for [FileAccept], chunks, [FileDone] with the hash.
/// Receiver: [FileProgress] while writing, [FileResult] after comparing the hash.
sealed class FileMessage {
  const FileMessage();

  factory FileMessage.decode(String text) {
    final json = JsonReader.parse(text, maxLength: 16 * 1024);
    return switch (json.raw['t']) {
      FileOffer.tag => FileOffer.fromJson(json),
      FileAccept.tag => FileAccept(_n(json)),
      FileProgress.tag => FileProgress(
        transfer: _n(json),
        received: json.integer('received', min: 0),
      ),
      FileDone.tag => FileDone(transfer: _n(json), sha256: _sha256(json)),
      FileResult.tag => FileResult(
        transfer: _n(json),
        code: json.string('code', max: 64),
        savedName: json.stringOrNull('name', max: 512),
      ),
      FileCancel.tag => FileCancel(_n(json)),
      FileGet.tag => FileGet(
        ref: json.string('ref', max: 64),
        path: json.string('path', max: 2048),
      ),
      FileGetFailed.tag => FileGetFailed(
        ref: json.string('ref', max: 64),
        code: json.string('code', max: 64),
      ),
      _ => throw const ProtocolException('unknown_type'),
    };
  }

  static int _n(JsonReader json) => json.integer('n', min: 0, max: 0xFFFFFFFF);

  static final RegExp _hex = RegExp(r'^[0-9a-f]{64}$');

  static String _sha256(JsonReader json) {
    final value = json.string('sha256', max: 64);
    if (!_hex.hasMatch(value)) throw const ProtocolException('bad_field', 'sha256');
    return value;
  }

  Map<String, Object?> toJson();

  String encode() => jsonEncode(toJson());
}

/// Announces a file. [transfer] is chosen by the sender and is unique per direction for
/// the session. [ref] links the offer to the [FileGet] that asked for it.
class FileOffer extends FileMessage {
  const FileOffer({required this.transfer, required this.name, required this.size, this.ref});

  factory FileOffer.fromJson(JsonReader json) => FileOffer(
    transfer: FileMessage._n(json),
    name: json.string('name', max: 512),
    size: json.integer('size', min: 0, max: kMaxFileSize),
    ref: json.stringOrNull('ref', max: 64),
  );

  static const tag = 'offer';

  final int transfer;
  final String name;
  final int size;
  final String? ref;

  @override
  Map<String, Object?> toJson() => {
    't': tag,
    'n': transfer,
    'name': name,
    'size': size,
    if (ref != null) 'ref': ref,
  };
}

class FileAccept extends FileMessage {
  const FileAccept(this.transfer);

  static const tag = 'accept';

  final int transfer;

  @override
  Map<String, Object?> toJson() => {'t': tag, 'n': transfer};
}

/// Bytes written so far. The sender keeps at most [kFileWindow] bytes unconfirmed.
class FileProgress extends FileMessage {
  const FileProgress({required this.transfer, required this.received});

  static const tag = 'progress';

  final int transfer;
  final int received;

  @override
  Map<String, Object?> toJson() => {'t': tag, 'n': transfer, 'received': received};
}

class FileDone extends FileMessage {
  const FileDone({required this.transfer, required this.sha256});

  static const tag = 'done';

  final int transfer;

  /// Lower-case hex of the whole file, computed by the sender while reading.
  final String sha256;

  @override
  Map<String, Object?> toJson() => {'t': tag, 'n': transfer, 'sha256': sha256};
}

/// Final word of the receiver: `ok`, `hash_mismatch`, `bad_name`, `too_large`,
/// `no_space`, `write_failed`, `bad_chunk` or `declined`.
class FileResult extends FileMessage {
  const FileResult({required this.transfer, required this.code, this.savedName});

  static const tag = 'result';
  static const okCode = 'ok';

  final int transfer;
  final String code;

  /// Name on disk, which differs from the offer when that name was taken.
  final String? savedName;

  bool get isOk => code == okCode;

  @override
  Map<String, Object?> toJson() => {
    't': tag,
    'n': transfer,
    'code': code,
    if (savedName != null) 'name': savedName,
  };
}

/// Sent by the sender of a file to abandon it. A receiver uses [FileResult] instead.
class FileCancel extends FileMessage {
  const FileCancel(this.transfer);

  static const tag = 'cancel';

  final int transfer;

  @override
  Map<String, Object?> toJson() => {'t': tag, 'n': transfer};
}

/// Client asks the host to send a file from a shared folder (FR-52).
class FileGet extends FileMessage {
  const FileGet({required this.ref, required this.path});

  static const tag = 'get';

  final String ref;
  final String path;

  @override
  Map<String, Object?> toJson() => {'t': tag, 'ref': ref, 'path': path};
}

class FileGetFailed extends FileMessage {
  const FileGetFailed({required this.ref, required this.code});

  static const tag = 'getFailed';

  final String ref;
  final String code;

  @override
  Map<String, Object?> toJson() => {'t': tag, 'ref': ref, 'code': code};
}

/// Unconfirmed bytes a sender may have in flight, and the size of one chunk's data.
const int kFileWindow = 4 * 1024 * 1024;
const int kFileChunkSize = 48 * 1024;

/// Binary frame: tag, transfer number, offset, data.
class FileChunk {
  const FileChunk({required this.transfer, required this.offset, required this.data});

  factory FileChunk.decode(Uint8List bytes) {
    if (bytes.length <= headerLength ||
        bytes.length > headerLength + kFileChunkSize ||
        bytes[0] != _chunkTag) {
      throw const ProtocolException('bad_chunk');
    }
    final view = ByteData.sublistView(bytes);
    return FileChunk(
      transfer: view.getUint32(1),
      offset: view.getUint64(5),
      data: Uint8List.sublistView(bytes, headerLength),
    );
  }

  static const int headerLength = 13;
  static const int _chunkTag = 2;

  final int transfer;
  final int offset;
  final Uint8List data;

  Uint8List encode() {
    final bytes = Uint8List(headerLength + data.length);
    ByteData.sublistView(bytes)
      ..setUint8(0, _chunkTag)
      ..setUint32(1, transfer)
      ..setUint64(5, offset);
    bytes.setRange(headerLength, bytes.length, data);
    return bytes;
  }
}

final RegExp _separators = RegExp(r'[/\\:]');
final RegExp _controlChars = RegExp(r'[\x00-\x1f\x7f\u202a-\u202e\u2066-\u2069]');
final RegExp _replacedChars = RegExp('[<>"|?*]');
final RegExp _reservedNames = RegExp(
  r'^(con|prn|aux|nul|conin\$|conout\$|com[0-9¹²³]|lpt[0-9¹²³])$',
  caseSensitive: false,
);

/// Turns a file name from the other device into one that is safe inside a fixed folder.
///
/// Anything that looks like a path is refused rather than repaired, because a sender of
/// this app never produces one: separators, drive letters, alternate streams, `.`, `..`
/// and control characters all throw.
String sanitizeFileName(String name) {
  if (name.contains(_separators) || name.contains(_controlChars)) {
    throw const ProtocolException('bad_name');
  }
  // Windows drops trailing dots and spaces, which would turn `.. ` into `..`.
  var result = name.trim().replaceAll(RegExp(r'[. ]+$'), '');
  if (result.isEmpty) throw const ProtocolException('bad_name');
  result = result.replaceAll(_replacedChars, '_');
  if (_reservedNames.hasMatch(result.split('.').first.trim())) result = '_$result';
  if (result.length > 180) {
    final (stem, extension) = splitExtension(result);
    final kept = extension.length > 20 ? '' : extension;
    result = '${stem.substring(0, 180 - kept.length)}$kept';
  }
  return result;
}

/// First free variant of [name]: `a.txt`, `a (1).txt`, `a (2).txt`...
String uniqueFileName(String name, bool Function(String candidate) exists) {
  if (!exists(name)) return name;
  final (stem, extension) = splitExtension(name);
  for (var i = 1; i < 10000; i++) {
    final candidate = '$stem ($i)$extension';
    if (!exists(candidate)) return candidate;
  }
  throw const ProtocolException('bad_name');
}

(String stem, String extension) splitExtension(String name) {
  final dot = name.lastIndexOf('.');
  return dot <= 0 ? (name, '') : (name.substring(0, dot), name.substring(dot));
}
