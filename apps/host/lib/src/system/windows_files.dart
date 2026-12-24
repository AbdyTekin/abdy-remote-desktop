import 'dart:ffi';
import 'dart:io';

import 'package:ffi/ffi.dart';
import 'package:path/path.dart' as p;
import 'package:win32/win32.dart';

/// File system facts that `dart:io` doesn't offer. Top-level functions, because the file
/// workers also call them from their own isolates.

/// True for files that Explorer hides by default, and when the file can't be examined.
bool isHiddenFile(String path) {
  if (!Platform.isWindows) return p.basename(path).startsWith('.');
  final text = path.toPcwstr();
  try {
    final attributes = GetFileAttributes(text).value;
    const invalid = 0xFFFFFFFF;
    return attributes == invalid ||
        attributes & (FILE_ATTRIBUTE_HIDDEN | FILE_ATTRIBUTE_SYSTEM) != 0;
  } finally {
    calloc.free(text);
  }
}

/// Bytes the user may still write to the disk of [folder], or null when unknown.
int? freeDiskSpace(String folder) {
  if (!Platform.isWindows) return null;
  final text = folder.toPcwstr();
  final free = calloc<Uint64>();
  try {
    return GetDiskFreeSpaceEx(text, free, null, null).value ? free.value : null;
  } finally {
    calloc
      ..free(text)
      ..free(free);
  }
}

/// The user's Downloads folder, also when it was moved to another drive.
String downloadsFolder() {
  final fallback = p.join(Platform.environment['USERPROFILE'] ?? '.', 'Downloads');
  if (!Platform.isWindows) return fallback;
  final id = FOLDERID_Downloads.toNative();
  try {
    final path = SHGetKnownFolderPath(id, KF_FLAG_DEFAULT, null);
    final text = path.toDartString();
    CoTaskMemFree(path);
    return text;
  } on WindowsException {
    return fallback;
  } finally {
    calloc.free(id);
  }
}
