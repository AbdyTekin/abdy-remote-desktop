import 'dart:async';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:ard_protocol/ard_protocol.dart';
import 'package:ard_rtc/ard_rtc.dart';

import '../core/host_config.dart';
import '../files/file_receiver.dart';
import '../files/file_sender.dart';
import '../files/shared_folders.dart';
import '../files/transfer_failure.dart';
import '../input/input_controller.dart';
import '../system/monitors.dart';
import 'clipboard_sync.dart';
import 'cursor_reporter.dart';
import 'macro_runner.dart';
import 'session_services.dart';
import 'session_transport.dart';
import 'telemetry_reporter.dart';

/// One connected phone: takes its messages apart and hands them to the parts that do the
/// work. Who may connect is decided by the `SessionController`, not here.
class HostSession {
  HostSession({
    required this.request,
    required SessionServices services,
    required Future<void> Function(SignalPayload payload) sendSignal,
  }) : _services = services,
       _sendSignal = sendSignal;

  static const Duration _noticeInterval = Duration(seconds: 10);

  final SessionRequest request;
  final SessionServices _services;
  final Future<void> Function(SignalPayload payload) _sendSignal;

  SessionTransport? _transport;
  List<DisplayMonitor> _monitors = const [];
  DisplayMonitor? _monitor;
  bool _closed = false;
  DateTime? _lastBlockedNotice;

  /// One folder is read at a time. Of the requests that arrive meanwhile only the newest
  /// is kept, because the phone shows one folder.
  bool _isListing = false;
  ListFolder? _nextListing;

  late final InputController _input = InputController(
    injector: _services.injector,
    onBlocked: _reportBlocked,
  );
  late final MacroRunner _macros = MacroRunner(
    input: _input,
    launcher: _services.launcher,
    allowedApps: () => _services.config().apps,
  );
  late final ClipboardSync _clipboard = ClipboardSync(
    read: _services.shell.readClipboard,
    write: _services.shell.writeClipboard,
    send: _send,
    isEnabled: () => _services.config().clipboardSync,
  );
  late final CursorReporter _cursor = CursorReporter(
    source: _services.cursor,
    monitor: () => _monitor,
    send: _sendStats,
    readCaret: _services.shell.caretPosition,
  );
  late final TelemetryReporter _telemetry = TelemetryReporter(
    read: _services.shell.systemSnapshot,
    send: _sendStats,
  );
  late final FileReceiver _receiver = FileReceiver(
    send: _sendFile,
    targetFolder: _services.receiveFolder,
    onFilesSaved: _services.onFilesSaved,
  );
  late final FileSender _sender = FileSender(
    send: _sendFile,
    sendChunk: (chunk) =>
        _transport?.sendFileChunk(chunk) ?? Future.error(const ProtocolException('channel_closed')),
    shares: () => _services.config().folders,
  );

  bool get isScreen => request.mode == SessionMode.screen;

  LinkState get linkState => _transport?.state ?? LinkState.connecting;

  /// Connects and returns when the phone can use the session. Throws a [CaptureException]
  /// when the desktop can't be captured. [onLinkState] keeps reporting until [close].
  Future<void> open({required void Function(LinkState state) onLinkState}) async {
    unawaited(_telemetry.prepare());
    if (isScreen) {
      _monitors = _services.monitors.monitors();
      _monitor = chooseMonitor(_monitors, request.monitorId);
      if (_monitor == null) throw const CaptureException();
      _input.monitor = _monitor;
    }
    final transport = await _services.createTransport(
      sessionId: request.sessionId,
      sendSignal: _sendSignal,
      handlers: TransportHandlers(
        onControl: _onControl,
        onPointer: _input.onPointer,
        onFileMessage: _onFileMessage,
        onFileChunk: _onFileChunk,
      ),
    );
    if (_closed) return transport.close();
    _transport = transport;
    transport.states.listen((state) {
      // The phone can't send the release of a key it held when the path broke.
      if (state != LinkState.connected) _input.releaseAll();
      onLinkState(state);
    });
    await transport.open(_monitor);
    await transport.ready;
    if (_closed) return;
    sendHostInfo();
    if (_services.isLocked()) _notice('locked');
    await _telemetry.start();
    if (!isScreen) return;
    _cursor.start();
    await transport.setQuality(request.quality);
    if (request.audio) await _setAudio(enabled: true);
  }

  Future<void> handleSignal(Envelope envelope) async => _transport?.handleSignal(envelope);

  /// Stops everything. The phone's keys are released first, whatever fails after that.
  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    _input.releaseAll();
    _macros.cancel();
    _cursor.stop();
    _telemetry.stop();
    _sender.close();
    await Future.wait([_receiver.close(), ?_transport?.close()]);
  }

  /// Sent first in every session and again whenever one of the values changes.
  void sendHostInfo() {
    final config = _services.config();
    _send(
      HostInfo(
        name: config.deviceName,
        monitors: [for (final m in _monitors) m.toInfo(_services.monitorName(m))],
        apps: [
          for (final app in config.apps) AllowedApp(id: app.id, name: app.name, kind: app.kind),
        ],
        activeMonitorId: _monitor?.id,
        clipboardEnabled: config.clipboardSync,
        audioAvailable: isScreen,
        audioEnabled: _transport?.isAudioOn ?? false,
        fileBrowsing: config.folders.isNotEmpty,
      ),
    );
  }

  Future<void> onLocalClipboard() => _clipboard.onLocalChange();

  /// Explains to the phone why the picture stopped or came back.
  void onLockChanged({required bool locked}) {
    if (locked) _input.releaseAll();
    _notice(locked ? 'locked' : 'unlocked');
  }

  /// Displays were added, removed or resized.
  Future<void> onDisplaysChanged() async {
    if (!isScreen || _closed) return;
    final before = _monitor;
    _monitors = _services.monitors.monitors();
    final after = chooseMonitor(_monitors, before?.id);
    // Nothing to switch to, for example while the lid is being closed.
    if (after == null) return;
    if (after.id == before?.id) {
      _monitor = _input.monitor = after;
    } else {
      await _switchTo(after);
    }
    sendHostInfo();
  }

  void _onControl(String text) {
    if (_closed) return;
    final ControlMessage message;
    try {
      message = ControlMessage.decode(text);
    } on ProtocolException catch (error) {
      _services.log.add('control', error.code);
      return;
    }
    switch (message) {
      case PointerButton():
        _input.button(message);
      case Scroll():
        _input.scroll(message);
      case KeyStroke():
        _input.key(message);
        _cursor.onTyping();
      case KeyCombo(:final keys):
        _input.combo(keys);
        _cursor.onTyping();
      case TextInput(:final text):
        _input.text(text);
        _cursor.onTyping();
      case ClipboardText():
        _run('clipboard', _clipboard.onRemoteText(message));
      case MediaCommand(:final action):
        _input.media(action);
        // The volume keys take a moment; the phone shows the new value right after.
        _run('media', Future.delayed(const Duration(milliseconds: 150), _telemetry.report));
      case SetVolume(:final level):
        _run('volume', _services.shell.setVolume(level).then((_) => _telemetry.report()));
      case PowerCommand():
        _run('power', _power(message));
      case RunMacro(:final ref, :final steps):
        _run('macro', _macros.run(steps).then((code) => _result(ref, code)));
      case SetQuality(:final mode):
        _run('quality', _transport?.setQuality(mode));
      case SelectMonitor(:final monitorId):
        _run('monitor', _selectMonitor(monitorId));
      case SetAudio(:final enabled):
        _run('audio', _setAudio(enabled: enabled));
      case ListFolder():
        _run('folder', _queueListing(message));
      case Ping(:final ts):
        _send(Pong(ts));
      case HostInfo() || ActionResult() || FolderListing() || Pong():
        // Only hosts send these.
        break;
    }
  }

  void _onFileMessage(String text) {
    if (_closed) return;
    final FileMessage message;
    try {
      message = FileMessage.decode(text);
    } on ProtocolException catch (error) {
      _services.log.add('file', error.code);
      return;
    }
    switch (message) {
      case FileOffer():
        _receiver.onOffer(message);
      case FileDone():
        _receiver.onDone(message);
      case FileCancel():
        _receiver.onCancel(message);
      case FileGet():
        _run('file', _sender.onGet(message));
      case FileAccept():
        _sender.onAccept(message);
      case FileProgress():
        _sender.onProgress(message);
      case FileResult():
        _sender.onResult(message);
      case FileGetFailed():
        break;
    }
  }

  void _onFileChunk(Uint8List bytes) {
    if (_closed) return;
    try {
      _receiver.onChunk(FileChunk.decode(bytes));
    } on ProtocolException catch (error) {
      _services.log.add('file', error.code);
    }
  }

  Future<void> _selectMonitor(String id) async {
    final target = _monitors.where((monitor) => monitor.id == id).firstOrNull;
    if (isScreen && target != null && target.id != _monitor?.id) await _switchTo(target);
    // Also an answer when nothing changed, so the phone isn't left waiting.
    sendHostInfo();
  }

  /// Keeps the current display when the new one can't be captured.
  Future<void> _switchTo(DisplayMonitor monitor) async {
    // A drag that began on the other display would end in the wrong place.
    _input.releaseAll();
    try {
      await _transport?.switchMonitor(monitor);
      _monitor = _input.monitor = monitor;
    } on Object catch (error) {
      _services.log.error('monitor', error);
    }
  }

  /// Sound is an extra: whatever goes wrong with it, the session goes on without.
  Future<void> _setAudio({required bool enabled}) async {
    if (isScreen) {
      try {
        await _transport?.setAudio(enabled: enabled);
      } on Object catch (error) {
        _services.log.error('audio', error);
      }
    }
    sendHostInfo();
  }

  /// The server can be reached again, so offers that got lost can be repeated.
  void onSignalingBack() => _run('signal', _transport?.onSignalingBack());

  /// The answer goes out first, because the connection doesn't survive sleep.
  Future<void> _power(PowerCommand command) async {
    _result(command.ref, ActionResult.okCode);
    _input.releaseAll();
    await Future<void>.delayed(const Duration(milliseconds: 300));
    final done = switch (command.action) {
      PowerAction.lock => await _services.power.lock(),
      PowerAction.sleep => await _services.power.sleep(),
    };
    if (!done) _services.log.add('power', '${command.action.name}_refused');
  }

  Future<void> _queueListing(ListFolder request) async {
    final replaced = _nextListing;
    if (replaced != null) _result(replaced.ref, 'busy');
    _nextListing = request;
    if (_isListing) return;
    _isListing = true;
    try {
      while (!_closed) {
        final next = _nextListing;
        if (next == null) return;
        _nextListing = null;
        await _list(next);
      }
    } finally {
      _isListing = false;
    }
  }

  Future<void> _list(ListFolder request) async {
    final shares = _services.config().folders;
    try {
      final listing = await _listInBackground(shares, request.path);
      var entries = listing.entries;
      // A folder with very long names can exceed the largest message.
      while (!_send(
            FolderListing(
              ref: request.ref,
              path: request.path,
              entries: entries,
              truncated: listing.truncated || entries.length < listing.entries.length,
            ),
          ) &&
          entries.length > 10) {
        entries = entries.sublist(0, entries.length ~/ 2);
      }
    } on TransferFailure catch (failure) {
      _result(request.ref, failure.code);
    }
  }

  /// Static, so that the isolate gets the arguments only and not this whole session.
  static Future<({List<FolderEntry> entries, bool truncated})> _listInBackground(
    List<SharedFolder> shares,
    String path,
  ) => Isolate.run(() => SharedFolders(shares).list(path), debugName: 'folder-list');

  void _reportBlocked() {
    final now = DateTime.now();
    final last = _lastBlockedNotice;
    if (last != null && now.difference(last) < _noticeInterval) return;
    _lastBlockedNotice = now;
    _services.log.add('input', 'blocked');
    _notice('input_blocked');
  }

  void _notice(String code) => _result(ActionResult.hostNoticeRef, code);

  void _result(String ref, String code) => _send(ActionResult(ref: ref, code: code));

  bool _send(ControlMessage message) => _transport?.sendControl(message) ?? false;

  bool _sendStats(StatsMessage message) => _transport?.sendStats(message) ?? false;

  bool _sendFile(FileMessage message) => _transport?.sendFileMessage(message) ?? false;

  /// Runs work that no message handler waits for. One failing feature must not end the
  /// session.
  void _run(String area, Future<Object?>? work) {
    unawaited(
      work?.then<void>((_) {}, onError: (Object error) => _services.log.error(area, error)),
    );
  }
}
