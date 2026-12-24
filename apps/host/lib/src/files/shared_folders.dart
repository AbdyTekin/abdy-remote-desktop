import 'dart:io';

import 'package:ard_protocol/ard_protocol.dart';
import 'package:path/path.dart' as p;

import '../core/host_config.dart';
import '../system/windows_files.dart';
import 'transfer_failure.dart';

/// Gives a phone read access to the folders the owner shared, and to nothing else (FR-52).
///
/// Every path is resolved to its real location before use. A link, junction or `..` that
/// leads out of the share is refused, no matter how it is written. The calls block on the
/// disk; run them in an isolate.
class SharedFolders {
  const SharedFolders(this.shares);

  final List<SharedFolder> shares;

  /// Lists a folder; an empty path lists the shares.
  ({List<FolderEntry> entries, bool truncated}) list(String path) {
    if (path.isEmpty) {
      return (
        entries: [for (final share in shares) FolderEntry(name: share.name, isFolder: true)],
        truncated: false,
      );
    }
    final folder = _resolve(path);
    if (!FileSystemEntity.isDirectorySync(folder.path)) throw const TransferFailure('not_found');
    final entries = <FolderEntry>[];
    try {
      for (final item in Directory(folder.path).listSync(followLinks: false)) {
        final entry = _describe(item.path, folder.root);
        if (entry != null) entries.add(entry);
      }
    } on FileSystemException {
      throw const TransferFailure('forbidden');
    }
    entries.sort((a, b) {
      if (a.isFolder != b.isFolder) return a.isFolder ? -1 : 1;
      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });
    final truncated = entries.length > FolderListing.maxEntries;
    return (
      entries: truncated ? entries.sublist(0, FolderListing.maxEntries) : entries,
      truncated: truncated,
    );
  }

  /// Opens a shared file for reading. The file is opened by its real path, the one that
  /// was checked.
  ({RandomAccessFile file, String name, int size}) open(String path) {
    final resolved = _resolve(path).path;
    if (!FileSystemEntity.isFileSync(resolved)) throw const TransferFailure('not_found');
    try {
      final file = File(resolved).openSync();
      final size = file.lengthSync();
      if (size > kMaxFileSize) {
        file.closeSync();
        throw const TransferFailure('too_large');
      }
      return (file: file, name: p.basename(resolved), size: size);
    } on FileSystemException {
      throw const TransferFailure('forbidden');
    }
  }

  /// Null for anything that must stay invisible.
  FolderEntry? _describe(String path, String root) {
    final name = p.basename(path);
    if (name.length > 512 || isHiddenFile(path)) return null;
    try {
      // Also drops links to places outside of the share.
      if (!_isInside(File(path).resolveSymbolicLinksSync(), root)) return null;
      final stat = FileStat.statSync(path);
      final isFolder = stat.type == FileSystemEntityType.directory;
      if (!isFolder && stat.type != FileSystemEntityType.file) return null;
      final modified = stat.modified.millisecondsSinceEpoch;
      return FolderEntry(
        name: name,
        isFolder: isFolder,
        size: isFolder ? 0 : stat.size,
        modified: modified < 0 ? null : modified,
      );
    } on FileSystemException {
      return null;
    }
  }

  ({String path, String root}) _resolve(String path) {
    final segments = path.split('/');
    if (!segments.every(_isPlainName)) throw const TransferFailure('forbidden');
    final share = shares.where((share) => share.name == segments.first).firstOrNull;
    if (share == null) throw const TransferFailure('not_found');
    try {
      final root = Directory(share.path).resolveSymbolicLinksSync();
      var current = root;
      for (final segment in segments.skip(1)) {
        current = p.join(current, segment);
        if (isHiddenFile(current)) throw const TransferFailure('not_found');
      }
      final real = File(current).resolveSymbolicLinksSync();
      if (!_isInside(real, root)) throw const TransferFailure('forbidden');
      return (path: real, root: root);
    } on FileSystemException {
      throw const TransferFailure('not_found');
    }
  }

  static final RegExp _notPlain = RegExp(r'[\\/:*?"<>|\x00-\x1f]');

  /// One path segment without separators, streams or the names Windows shortens, such as
  /// `.. ` or `...`.
  static bool _isPlainName(String name) =>
      name.isNotEmpty && !name.contains(_notPlain) && !name.endsWith('.') && !name.endsWith(' ');

  static bool _isInside(String path, String root) {
    String normal(String value) {
      final clean = p.normalize(value);
      return Platform.isWindows ? clean.toLowerCase() : clean;
    }

    final base = normal(root);
    final target = normal(path);
    // A share can be a whole drive, whose path already ends with a separator.
    final prefix = base.endsWith(p.separator) ? base : '$base${p.separator}';
    return target == base || target.startsWith(prefix);
  }
}

/// Name for a new share: the folder's own name, numbered when it is taken.
String shareNameFor(String path, Iterable<String> taken) {
  final base = p.windows.basename(path).replaceAll(SharedFolders._notPlain, '').trim();
  final name = base.isEmpty ? 'Disk' : base;
  final used = taken.toSet();
  return uniqueFileName(name, used.contains);
}
