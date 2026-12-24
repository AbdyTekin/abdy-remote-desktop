import 'dart:async';

import 'package:ard_protocol/ard_protocol.dart' show RemoteKey;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/texts.dart';
import '../../platform/speech_input.dart';
import '../../session/session_input.dart';

/// Dictation (FR-31). The text can be read and corrected before anything is sent.
class VoiceSheet extends ConsumerStatefulWidget {
  const VoiceSheet({required this.input, super.key});

  final SessionInput input;

  @override
  ConsumerState<VoiceSheet> createState() => _VoiceSheetState();
}

class _VoiceSheetState extends ConsumerState<VoiceSheet> {
  late final SpeechInput _speech = ref.read(speechInputProvider);
  final TextEditingController _text = TextEditingController();
  StreamSubscription<SpeechUpdate>? _updates;
  bool _isListening = false;
  double _level = 0;
  SpeechProblem? _problem;

  /// Text from before the current recording; a second recording continues it.
  String _before = '';

  @override
  void initState() {
    super.initState();
    _listen();
  }

  @override
  void dispose() {
    unawaited(_updates?.cancel());
    unawaited(_speech.stop());
    _text.dispose();
    super.dispose();
  }

  void _listen() {
    unawaited(_updates?.cancel());
    _before = _text.text.trimRight();
    setState(() {
      _isListening = true;
      _problem = null;
    });
    _updates = _speech
        .listen(locale: ref.read(settingsProvider).speechLocale)
        .listen(_onUpdate, onDone: _onDone);
  }

  void _onUpdate(SpeechUpdate update) {
    if (!mounted) return;
    setState(() {
      _level = update.level;
      _problem = update.problem;
      if (update.text.isEmpty) return;
      final text = _before.isEmpty ? update.text : '$_before ${update.text}';
      if (text == _text.text) return;
      _text.value = TextEditingValue(
        text: text,
        selection: TextSelection.collapsed(offset: text.length),
      );
    });
  }

  void _onDone() {
    if (mounted) setState(() => _isListening = false);
  }

  void _send({required bool enter}) {
    widget.input.sendText(_text.text);
    if (enter) widget.input.press([RemoteKey.enter]);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final problem = _problem;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Semantics(
                    liveRegion: true,
                    child: Text(
                      _isListening ? l10n.voiceListening : l10n.voiceTitle,
                      style: theme.textTheme.titleLarge,
                    ),
                  ),
                ),
                const _LanguageButton(),
              ],
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _text,
              minLines: 3,
              maxLines: 6,
              enableIMEPersonalizedLearning: false,
              style: theme.textTheme.titleMedium?.copyWith(height: 1.4),
              decoration: InputDecoration(hintText: l10n.voiceHint),
            ),
            if (problem != null) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(Icons.error_outline, color: scheme.tertiary),
                  const SizedBox(width: 10),
                  Expanded(child: Text(_problemText(l10n, problem))),
                  if (problem == SpeechProblem.permissionDenied)
                    TextButton(
                      onPressed: ref.read(systemBridgeProvider).openAppSettings,
                      child: Text(l10n.openSettings),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 16),
            Row(
              children: [
                _MicButton(
                  isListening: _isListening,
                  level: _level,
                  onTap: _isListening ? _speech.stop : _listen,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ListenableBuilder(
                    listenable: _text,
                    builder: (context, _) {
                      final canSend = _text.text.trim().isNotEmpty;
                      return Wrap(
                        alignment: WrapAlignment.end,
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          OutlinedButton(
                            onPressed: canSend ? () => _send(enter: true) : null,
                            child: Text(l10n.sendWithEnter),
                          ),
                          FilledButton(
                            onPressed: canSend ? () => _send(enter: false) : null,
                            child: Text(l10n.send),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  static String _problemText(L10n l10n, SpeechProblem problem) => switch (problem) {
    SpeechProblem.permissionDenied => l10n.voiceDenied,
    SpeechProblem.unavailable => l10n.voiceUnavailable,
    SpeechProblem.languageMissing => l10n.voiceLanguageMissing,
    SpeechProblem.noSpeech => l10n.voiceNoSpeech,
    SpeechProblem.network => l10n.voiceNetwork,
    SpeechProblem.failed => l10n.voiceFailed,
  };
}

/// The ring grows with the voice, so it is obvious that the phone hears something.
class _MicButton extends StatelessWidget {
  const _MicButton({required this.isListening, required this.level, required this.onTap});

  final bool isListening;
  final double level;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox.square(
      dimension: 76,
      child: Stack(
        alignment: Alignment.center,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 120),
            width: isListening ? 56 + 20 * level : 56,
            height: isListening ? 56 + 20 * level : 56,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: scheme.tertiary.withValues(alpha: isListening ? 0.28 : 0),
            ),
          ),
          IconButton.filled(
            tooltip: isListening ? context.l10n.voiceStop : context.l10n.voiceStart,
            style: IconButton.styleFrom(
              minimumSize: const Size(56, 56),
              backgroundColor: isListening ? scheme.tertiary : scheme.primary,
              foregroundColor: isListening ? scheme.onTertiary : scheme.onPrimary,
            ),
            onPressed: onTap,
            icon: Icon(isListening ? Icons.stop : Icons.mic),
          ),
        ],
      ),
    );
  }
}

class _LanguageButton extends ConsumerWidget {
  const _LanguageButton();

  static const List<(String, String)> _common = [
    ('tr_TR', 'Türkçe'),
    ('en_US', 'English'),
    ('de_DE', 'Deutsch'),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(settingsProvider.select((s) => s.speechLocale));
    final name = _common.where((l) => l.$1 == current).firstOrNull?.$2 ?? current;
    return PopupMenuButton<String>(
      tooltip: context.l10n.voiceLanguage,
      initialValue: current,
      onSelected: (id) =>
          ref.read(settingsProvider.notifier).change((s) => s.copyWith(speechLocale: id)),
      itemBuilder: (_) => [
        for (final (id, name) in _common) PopupMenuItem(value: id, child: Text(name)),
      ],
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 14),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [Text(name), const Icon(Icons.arrow_drop_down)],
        ),
      ),
    );
  }
}
