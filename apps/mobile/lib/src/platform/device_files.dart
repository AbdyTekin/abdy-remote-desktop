import 'package:flutter/services.dart';

class PickedFile {
  const PickedFile({required this.uri, required this.name, required this.size});

  final String uri;
  final String name;
  final int size;
}

/// Reads a file from start to end and hashes it on the way.
abstract interface class FileSource {
  /// The next chunk, which is empty at the end of the file.
  Future<Uint8List> read();

  /// SHA-256 of everything read, in lower-case hex. Closes the file.
  Future<String> finish();
  Future<void> close();
}

class SavedFile {
  const SavedFile({required this.uri, required this.name});

  final String uri;
  final String name;
}

/// Writes a download. The file stays invisible to other apps until [finish] succeeds.
abstract interface class FileSink {
  Future<void> write(Uint8List bytes);

  /// Publishes the file if its hash is [sha256]. Otherwise deletes it and returns null.
  Future<SavedFile?> finish(String sha256);
  Future<void> abort();
}

/// Thrown when a file can't be read or written. [code] is `denied`, `io` or `no_picker`.
class DeviceFileException implements Exception {
  const DeviceFileException(this.code);

  final String code;

  @override
  String toString() => 'DeviceFileException($code)';
}

/// The phone's files, reached through Android's own picker, share sheet and Downloads
/// folder. The app never asks for access to the whole storage.
abstract interface class DeviceFiles {
  Future<List<PickedFile>> pick();

  /// Name and size of files shared by another app. Unreadable ones are left out.
  Future<List<PickedFile>> describe(List<String> uris);
  Future<FileSource> openSource(PickedFile file, {required int chunkSize});
  Future<FileSink> createDownload(String name);
  Future<bool> open(String uri);
  Future<bool> share(String uri);
}

class AndroidDeviceFiles implements DeviceFiles {
  const AndroidDeviceFiles();

  static const MethodChannel _picker = MethodChannel('ard/picker');
  static const MethodChannel _files = MethodChannel('ard/files');

  static Future<T?> _call<T>(String method, Map<String, Object?> arguments) async {
    try {
      return await _files.invokeMethod<T>(method, arguments);
    } on PlatformException catch (error) {
      throw DeviceFileException(error.code);
    }
  }

  @override
  Future<List<PickedFile>> pick() async {
    try {
      return await describe(await _picker.invokeListMethod<String>('pick') ?? const []);
    } on PlatformException catch (error) {
      throw DeviceFileException(error.code);
    }
  }

  @override
  Future<List<PickedFile>> describe(List<String> uris) async {
    final files = <PickedFile>[];
    for (final uri in uris) {
      try {
        final info = await _call<Map<Object?, Object?>>('describe', {'uri': uri});
        files.add(PickedFile(uri: uri, name: info!['name']! as String, size: info['size']! as int));
      } on DeviceFileException {
        continue;
      }
    }
    return files;
  }

  @override
  Future<FileSource> openSource(PickedFile file, {required int chunkSize}) async =>
      _AndroidSource((await _call<int>('openRead', {'uri': file.uri, 'chunk': chunkSize}))!);

  @override
  Future<FileSink> createDownload(String name) async =>
      _AndroidSink((await _call<int>('createDownload', {'name': name}))!);

  @override
  Future<bool> open(String uri) async =>
      await _picker.invokeMethod<bool>('open', {'uri': uri}) ?? false;

  @override
  Future<bool> share(String uri) async =>
      await _picker.invokeMethod<bool>('share', {'uri': uri}) ?? false;
}

class _AndroidSource implements FileSource {
  const _AndroidSource(this._handle);

  final int _handle;

  @override
  Future<Uint8List> read() async =>
      (await AndroidDeviceFiles._call<Uint8List>('read', {'handle': _handle}))!;

  @override
  Future<String> finish() async =>
      (await AndroidDeviceFiles._call<String>('finishRead', {'handle': _handle}))!;

  @override
  Future<void> close() => AndroidDeviceFiles._call<void>('closeRead', {'handle': _handle});
}

class _AndroidSink implements FileSink {
  const _AndroidSink(this._handle);

  final int _handle;

  @override
  Future<void> write(Uint8List bytes) =>
      AndroidDeviceFiles._call<void>('write', {'handle': _handle, 'bytes': bytes});

  @override
  Future<SavedFile?> finish(String sha256) async {
    final saved = await AndroidDeviceFiles._call<Map<Object?, Object?>>('finishDownload', {
      'handle': _handle,
      'sha256': sha256,
    });
    if (saved == null) return null;
    return SavedFile(uri: saved['uri']! as String, name: saved['name']! as String);
  }

  @override
  Future<void> abort() => AndroidDeviceFiles._call<void>('abortDownload', {'handle': _handle});
}
