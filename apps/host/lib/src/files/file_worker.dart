import 'dart:async';
import 'dart:isolate';

/// An isolate that handles one file. It takes commands and reports events of type [E].
///
/// The entry point sends a [SendPort] for commands as soon as it is ready for them, and
/// has to close that port when it is done or receives `null`.
class FileWorker<E extends Object> {
  FileWorker._(this._onEvent, this._onCrash);

  static Future<FileWorker<E>> spawn<S, E extends Object>(
    void Function((SendPort events, S setup) start) entryPoint,
    S setup, {
    required void Function(E event) onEvent,
    required void Function() onCrash,
    required String name,
  }) async {
    final worker = FileWorker<E>._(onEvent, onCrash);
    final port = ReceivePort();
    port.listen((message) => worker._onMessage(port, message));
    await Isolate.spawn(
      entryPoint,
      (port.sendPort, setup),
      onError: port.sendPort,
      onExit: port.sendPort,
      debugName: name,
    );
    return worker;
  }

  final void Function(E event) _onEvent;
  final void Function() _onCrash;
  final Completer<void> _exited = Completer();
  final List<Object?> _waiting = [];
  SendPort? _commands;
  bool _stopped = false;

  void send(Object command) {
    if (!_stopped) _forward(command);
  }

  /// Asks the isolate to clean up and completes when it is gone. No events follow.
  Future<void> stop() {
    if (!_stopped) {
      _stopped = true;
      _forward(null);
    }
    return _exited.future;
  }

  void _forward(Object? command) {
    final commands = _commands;
    commands == null ? _waiting.add(command) : commands.send(command);
  }

  void _onMessage(ReceivePort port, Object? message) {
    switch (message) {
      case null:
        port.close();
        _exited.complete();
      case final SendPort commands:
        _commands = commands;
        _waiting
          ..forEach(commands.send)
          ..clear();
      case final E event:
        if (!_stopped) _onEvent(event);
      default:
        // An uncaught error arrives as a list of two strings.
        if (!_stopped) _onCrash();
    }
  }
}
