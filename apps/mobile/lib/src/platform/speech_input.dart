import 'dart:async';

import 'package:speech_to_text/speech_to_text.dart';

enum SpeechProblem { unavailable, permissionDenied, languageMissing, noSpeech, network, failed }

class SpeechUpdate {
  const SpeechUpdate({this.text = '', this.level = 0, this.isFinal = false, this.problem});

  final String text;

  /// Loudness between 0 and 1, for the animation.
  final double level;
  final bool isFinal;
  final SpeechProblem? problem;
}

/// Speech recognition of the operating system (FR-31).
abstract interface class SpeechInput {
  /// Starts listening. The stream ends after the last update.
  Stream<SpeechUpdate> listen({required String locale});
  Future<void> stop();

  /// Languages the phone offers, as (ID, name).
  Future<List<(String, String)>> languages();
}

class SystemSpeechInput implements SpeechInput {
  SystemSpeechInput();

  final SpeechToText _speech = SpeechToText();
  StreamController<SpeechUpdate>? _updates;
  String _text = '';

  Future<bool> _initialize() => _speech.initialize(
    onError: (error) => _finish(_problemOf(error.errorMsg)),
    onStatus: (status) {
      if (status == SpeechToText.doneStatus) _finish(null);
    },
  );

  static SpeechProblem _problemOf(String code) => switch (code) {
    'error_permission' => SpeechProblem.permissionDenied,
    'error_no_match' || 'error_speech_timeout' => SpeechProblem.noSpeech,
    'error_language_not_supported' || 'error_language_unavailable' => SpeechProblem.languageMissing,
    'error_network' ||
    'error_network_timeout' ||
    'error_server' ||
    'error_server_disconnected' => SpeechProblem.network,
    _ => SpeechProblem.failed,
  };

  @override
  Stream<SpeechUpdate> listen({required String locale}) {
    // Closed by _finish.
    // ignore: close_sinks
    final updates = StreamController<SpeechUpdate>();
    _updates = updates;
    _text = '';
    unawaited(_start(updates, locale));
    return updates.stream;
  }

  Future<void> _start(StreamController<SpeechUpdate> updates, String locale) async {
    final bool ready;
    try {
      ready = await _initialize();
    } on Exception {
      return _finish(SpeechProblem.unavailable);
    }
    if (!identical(updates, _updates)) return;
    if (!ready) {
      final allowed = await _speech.hasPermission;
      return _finish(allowed ? SpeechProblem.unavailable : SpeechProblem.permissionDenied);
    }
    await _speech.listen(
      onResult: (result) {
        _text = result.recognizedWords;
        _add(SpeechUpdate(text: _text, isFinal: result.finalResult));
      },
      onSoundLevelChange: (level) =>
          _add(SpeechUpdate(text: _text, level: ((level + 2) / 12).clamp(0, 1))),
      listenOptions: SpeechListenOptions(
        localeId: locale,
        listenMode: ListenMode.dictation,
        pauseFor: const Duration(seconds: 4),
        listenFor: const Duration(minutes: 2),
      ),
    );
  }

  void _add(SpeechUpdate update) {
    final updates = _updates;
    if (updates != null && !updates.isClosed) updates.add(update);
  }

  void _finish(SpeechProblem? problem) {
    final updates = _updates;
    _updates = null;
    if (updates == null || updates.isClosed) return;
    // Android reports "no match" even when it has already delivered text.
    final relevant = problem == SpeechProblem.noSpeech && _text.isNotEmpty ? null : problem;
    updates.add(SpeechUpdate(text: _text, isFinal: true, problem: relevant));
    unawaited(updates.close());
  }

  @override
  Future<void> stop() async {
    await _speech.stop();
    _finish(null);
  }

  @override
  Future<List<(String, String)>> languages() async {
    try {
      if (!await _initialize()) return const [];
      return [for (final locale in await _speech.locales()) (locale.localeId, locale.name)];
    } on Exception {
      return const [];
    }
  }
}
