import 'package:ard_protocol/ard_protocol.dart' show kBase32Alphabet;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/texts.dart';
import '../../services/pairing_service.dart';
import '../../widgets/common.dart';
import 'pairing_controller.dart';
import 'pairing_status.dart';

/// Pairing without a camera: server address and the 12 characters from the PC (FR-01).
class ManualPairPage extends ConsumerStatefulWidget {
  const ManualPairPage({super.key});

  @override
  ConsumerState<ManualPairPage> createState() => _ManualPairPageState();
}

class _ManualPairPageState extends ConsumerState<ManualPairPage> {
  final TextEditingController _server = TextEditingController();
  final TextEditingController _code = TextEditingController();
  final FocusNode _codeFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    // Whoever adds a second PC uses the same server.
    final known = ref.read(hostsProvider).value?.firstOrNull;
    if (known != null) _server.text = known.server;
    // A provider can't be changed while the page is being built.
    Future.microtask(() {
      if (mounted) ref.read(pairingControllerProvider.notifier).open();
    });
  }

  @override
  void dispose() {
    _server.dispose();
    _code.dispose();
    _codeFocus.dispose();
    super.dispose();
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    ref.read(pairingControllerProvider.notifier).type(server: _server.text, code: _code.text);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final state = ref.watch(pairingControllerProvider);
    final controller = ref.read(pairingControllerProvider.notifier);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.pairManualTitle)),
      body: SafeArea(
        top: false,
        bottom: false,
        child: switch (state) {
          PairingBusy(:final step) => PairingWaitView(step: step, onCancel: controller.reset),
          PairingSucceeded(:final host) => PairingDoneView(
            host: host,
            onConnect: () => context
              ..go('/')
              ..push('/session/${host.id}'),
            onClose: () => context.go('/'),
          ),
          PairingIdle() => _form(context, null),
          PairingFailed(:final problem) => _form(context, problem),
        },
      ),
    );
  }

  /// The form stays filled in after an error: usually only one character is wrong.
  Widget _form(BuildContext context, PairingProblem? problem) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final text = problem == null ? null : pairingProblemText(l10n, problem);
    return SingleChildScrollView(
      padding: pagePadding(context, left: 20, top: 8, right: 20, bottom: 32),
      child: ReadableWidth(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.pairManualText,
              style: theme.textTheme.bodyLarge?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: 24),
            if (text != null) ...[
              NoticeBar(icon: Icons.error_outline, title: text.$1, text: text.$2),
              const SizedBox(height: 20),
            ],
            TextField(
              controller: _server,
              keyboardType: TextInputType.url,
              autocorrect: false,
              textInputAction: TextInputAction.next,
              onSubmitted: (_) => _codeFocus.requestFocus(),
              decoration: InputDecoration(
                labelText: l10n.serverAddress,
                hintText: 'https://ard.example.ts.net',
                helperText: l10n.serverAddressHelp,
                helperMaxLines: 3,
              ),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _code,
              focusNode: _codeFocus,
              autocorrect: false,
              enableSuggestions: false,
              textCapitalization: TextCapitalization.characters,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _submit(),
              inputFormatters: const [PairingCodeFormatter()],
              style: theme.textTheme.headlineSmall?.copyWith(
                letterSpacing: 2,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
              decoration: InputDecoration(
                labelText: l10n.pairingCode,
                hintText: 'ABCD-EFGH-JKMN',
                helperText: l10n.pairingCodeHelp,
                helperMaxLines: 3,
              ),
            ),
            const SizedBox(height: 28),
            ListenableBuilder(
              listenable: Listenable.merge([_server, _code]),
              builder: (_, _) => FilledButton(
                onPressed: _server.text.trim().isEmpty || _code.text.length < 14 ? null : _submit,
                child: Text(l10n.pair),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Groups the code as the PC shows it and forgives what people mix up: lower case, O for 0,
/// I and L for 1, spaces, and the Turkish ı and İ.
class PairingCodeFormatter extends TextInputFormatter {
  const PairingCodeFormatter();

  static const int _length = 12;

  static String clean(String text) {
    final out = StringBuffer();
    for (final rune in text.runes) {
      final char = rune == 0x130 || rune == 0x131 ? 'I' : String.fromCharCode(rune).toUpperCase();
      final mapped = switch (char) {
        'O' => '0',
        'I' || 'L' => '1',
        _ => char,
      };
      if (mapped.length == 1 && kBase32Alphabet.contains(mapped)) out.write(mapped);
      if (out.length == _length) break;
    }
    return out.toString();
  }

  static String group(String code) => [
    for (var i = 0; i < code.length; i += 4)
      code.substring(i, i + 4 > code.length ? code.length : i + 4),
  ].join('-');

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    var code = clean(newValue.text);
    var before = clean(
      newValue.text.substring(0, newValue.selection.end.clamp(0, newValue.text.length)),
    ).length;
    final oldCode = clean(oldValue.text);
    // Deleting a separator should delete the character in front of it.
    if (code == oldCode && newValue.text.length < oldValue.text.length && before > 0) {
      code = code.replaceRange(before - 1, before, '');
      before--;
    }
    final text = group(code);
    final cursor = before + (before > 0 ? (before - (before == code.length ? 1 : 0)) ~/ 4 : 0);
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: cursor.clamp(0, text.length)),
    );
  }
}
