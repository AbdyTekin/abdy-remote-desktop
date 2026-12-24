import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:ard_protocol/ard_protocol.dart';
import 'package:convert/convert.dart';
import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;

import '../system/windows_files.dart';
import 'transfer_failure.dart';

/// One file on its way from the phone to the fixed target folder (FR-51).
///
/// The content goes to a `.part` file and gets its real name only after the hash matched.
/// All calls block on the disk, so this class lives in a worker isolate.
class ReceivingFile {
  ReceivingFile._(this._folder, this._name, this.size, this._part, this._out);

  factory ReceivingFile.open({
    required String folder,
    required String offeredName,
    required int size,
  }) {
    if (size > kMaxFileSize) throw const TransferFailure('too_large');
    final String name;
    try {
      name = sanitizeFileName(offeredName);
    } on ProtocolException {
      throw const TransferFailure('bad_name');
    }
    try {
      Directory(folder).createSync(recursive: true);
      final free = freeDiskSpace(folder);
      if (free != null && free < size + _reservedSpace) throw const TransferFailure('no_space');
      final part = File(p.join(folder, '$_partPrefix${_randomName()}$_partSuffix'))
        ..createSync(exclusive: true);
      return ReceivingFile._(folder, name, size, part, part.openSync(mode: FileMode.writeOnly));
    } on FileSystemException {
      throw const TransferFailure('write_failed');
    }
  }

  static const String _partPrefix = 'ard-';
  static const String _partSuffix = '.part';

  /// Never fill the system drive to the last byte.
  static const int _reservedSpace = 64 * 1024 * 1024;

  final String _folder;
  final String _name;
  final int size;
  final File _part;
  final RandomAccessFile _out;
  // Closed by finish; a discarded transfer needs no digest.
  // ignore: close_sinks
  final AccumulatorSink<Digest> _digest = AccumulatorSink<Digest>();
  late final ByteConversionSink _hash = sha256.startChunkedConversion(_digest);
  int _received = 0;
  bool _closed = false;

  int get received => _received;

  void write(int offset, Uint8List data) {
    // The channel is ordered, so any gap or overlap means the sender is wrong.
    if (offset != _received || offset + data.length > size) {
      throw const TransferFailure('bad_chunk');
    }
    try {
      _out.writeFromSync(data);
    } on FileSystemException {
      throw const TransferFailure('write_failed');
    }
    _hash.add(data);
    _received += data.length;
  }

  /// Checks the content and moves the file to its final name, which is returned.
  String finish(String expectedSha256) {
    if (_received != size) throw const TransferFailure('bad_chunk');
    _hash.close();
    if (_digest.events.single.toString() != expectedSha256) {
      throw const TransferFailure('hash_mismatch');
    }
    try {
      _out
        ..flushSync()
        ..closeSync();
      _closed = true;
      return _moveToFreeName();
    } on FileSystemException {
      throw const TransferFailure('write_failed');
    }
  }

  /// Creating the target exclusively claims the name, so a file that appears at the same
  /// moment can't be overwritten. The rename then only replaces our own empty file.
  String _moveToFreeName() {
    final taken = <String>{};
    for (;;) {
      final name = uniqueFileName(
        _name,
        (candidate) =>
            taken.contains(candidate) ||
            FileSystemEntity.typeSync(p.join(_folder, candidate), followLinks: false) !=
                FileSystemEntityType.notFound,
      );
      final target = File(p.join(_folder, name));
      try {
        target.createSync(exclusive: true);
      } on PathExistsException {
        taken.add(name);
        continue;
      }
      try {
        _part.renameSync(target.path);
      } on FileSystemException {
        target.deleteSync();
        rethrow;
      }
      return name;
    }
  }

  /// Removes everything that was written. Safe to call after [finish] or twice.
  void discard() {
    try {
      if (!_closed) _out.closeSync();
      _closed = true;
      if (_part.existsSync()) _part.deleteSync();
    } on FileSystemException {
      // Left for deleteLeftovers at the next start.
    }
  }

  static String _randomName() {
    final random = Random.secure();
    return List.generate(16, (_) => random.nextInt(16).toRadixString(16)).join();
  }

  /// Deletes `.part` files of a run that was killed in the middle of a transfer.
  static void deleteLeftovers(String folder) {
    final pattern = RegExp('^$_partPrefix[0-9a-f]{16}\\$_partSuffix\$');
    try {
      final directory = Directory(folder);
      if (!directory.existsSync()) return;
      for (final entry in directory.listSync(followLinks: false)) {
        if (entry is File && pattern.hasMatch(p.basename(entry.path))) entry.deleteSync();
      }
    } on FileSystemException {
      // Only housekeeping; the next start tries again.
    }
  }
}
