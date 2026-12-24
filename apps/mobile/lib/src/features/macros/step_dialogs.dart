import 'package:ard_protocol/ard_protocol.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/texts.dart';
import 'key_picker.dart';
import 'macro_visuals.dart';

/// Reads what somebody types as an address: "example.com" is meant to be https.
String? completeAddress(String text) {
  final trimmed = text.trim();
  final full = trimmed.contains('://') ? trimmed : 'https://$trimmed';
  final uri = parseWebLink(full);
  return uri == null ? null : full;
}

/// A site, and the keys to press before it opens.
class SiteChoice {
  const SiteChoice(this.step, [this.keys = const []]);

  final MacroOpenLink step;
  final List<RemoteKey> keys;
}

class SiteStepDialog extends StatefulWidget {
  const SiteStepDialog({required this.browsers, this.initial, this.asksForKeys = false, super.key});

  /// Not empty.
  final List<AllowedApp> browsers;
  final MacroOpenLink? initial;
  final bool asksForKeys;

  @override
  State<SiteStepDialog> createState() => _SiteStepDialogState();
}

class _SiteStepDialogState extends State<SiteStepDialog> {
  late final TextEditingController _address = TextEditingController(text: widget.initial?.url);
  late String _appId =
      widget.browsers.where((app) => app.id == widget.initial?.appId).firstOrNull?.id ??
      widget.browsers.first.id;
  List<RemoteKey> _keys = const [];
  bool _isWrong = false;

  @override
  void dispose() {
    _address.dispose();
    super.dispose();
  }

  void _finish() {
    final url = completeAddress(_address.text);
    if (url == null) {
      setState(() => _isWrong = true);
      return;
    }
    Navigator.pop(context, SiteChoice(MacroOpenLink(appId: _appId, url: url), _keys));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      title: Text(l10n.stepLink),
      scrollable: true,
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _address,
            autofocus: true,
            keyboardType: TextInputType.url,
            autocorrect: false,
            onSubmitted: (_) => _finish(),
            decoration: InputDecoration(
              labelText: l10n.siteAddress,
              hintText: 'example.com',
              errorText: _isWrong ? l10n.siteInvalid : null,
              errorMaxLines: 3,
            ),
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            initialValue: _appId,
            isExpanded: true,
            decoration: InputDecoration(labelText: l10n.siteBrowser),
            items: [
              for (final app in widget.browsers)
                DropdownMenuItem(value: app.id, child: Text(app.name)),
            ],
            onChanged: (id) => setState(() => _appId = id ?? _appId),
          ),
          if (widget.asksForKeys) ...[
            const SizedBox(height: 8),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.siteKeys),
              subtitle: Text(_keys.isEmpty ? l10n.noKeys : comboLabel(_keys)),
              trailing: _keys.isEmpty
                  ? const Icon(Icons.chevron_right)
                  : IconButton(
                      tooltip: l10n.delete,
                      onPressed: () => setState(() => _keys = const []),
                      icon: const Icon(Icons.close),
                    ),
              onTap: () async {
                final picked = await pickKeys(context, initial: _keys);
                if (picked != null && mounted) setState(() => _keys = picked);
              },
            ),
            Text(l10n.siteKeysHelp, style: Theme.of(context).textTheme.bodySmall),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
        ),
        FilledButton(onPressed: _finish, child: Text(l10n.done)),
      ],
    );
  }
}

class ClaudeStepDialog extends StatefulWidget {
  const ClaudeStepDialog({required this.initial, super.key});

  final MacroClaudeChat initial;

  @override
  State<ClaudeStepDialog> createState() => _ClaudeStepDialogState();
}

class _ClaudeStepDialogState extends State<ClaudeStepDialog> {
  late final TextEditingController _prompt = TextEditingController(text: widget.initial.prompt);
  late bool _send = widget.initial.send;

  @override
  void dispose() {
    _prompt.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      title: Text(l10n.stepClaude),
      scrollable: true,
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _prompt,
            minLines: 2,
            maxLines: 6,
            maxLength: MacroClaudeChat.maxPromptLength,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              labelText: l10n.claudePrompt,
              helperText: l10n.stepTextHelp,
              helperMaxLines: 3,
              counterText: '',
            ),
          ),
          const SizedBox(height: 8),
          ListenableBuilder(
            listenable: _prompt,
            builder: (context, _) {
              final hasText = _prompt.text.trim().isNotEmpty;
              return SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.claudeSend),
                subtitle: Text(l10n.claudeSendHelp),
                value: _send && hasText,
                onChanged: hasText ? (value) => setState(() => _send = value) : null,
              );
            },
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
        ),
        FilledButton(
          onPressed: () {
            final prompt = _prompt.text.trim();
            Navigator.pop(
              context,
              MacroClaudeChat(
                appId: widget.initial.appId,
                prompt: prompt,
                send: _send && prompt.isNotEmpty,
              ),
            );
          },
          child: Text(l10n.done),
        ),
      ],
    );
  }
}
