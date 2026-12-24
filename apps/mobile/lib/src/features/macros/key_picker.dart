import 'package:ard_protocol/ard_protocol.dart' show RemoteKey;
import 'package:material_ui/material_ui.dart';

import '../../app/texts.dart';
import 'macro_visuals.dart';

/// Sheet for choosing one key or a combination. Returns null when it is closed.
Future<List<RemoteKey>?> pickKeys(
  BuildContext context, {
  List<RemoteKey> initial = const [],
  bool allowModifierAlone = false,
}) => showModalBottomSheet<List<RemoteKey>>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  constraints: const BoxConstraints(maxWidth: 640),
  builder: (_) => FractionallySizedBox(
    heightFactor: 0.9,
    child: _KeyPicker(initial: initial, allowModifierAlone: allowModifierAlone),
  ),
);

class _KeyPicker extends StatefulWidget {
  const _KeyPicker({required this.initial, required this.allowModifierAlone});

  final List<RemoteKey> initial;
  final bool allowModifierAlone;

  @override
  State<_KeyPicker> createState() => _KeyPickerState();
}

class _KeyPickerState extends State<_KeyPicker> {
  late final Set<RemoteKey> _modifiers = {
    for (final key in widget.initial)
      if (key.isModifier) key,
  };
  late RemoteKey? _key = widget.initial.where((key) => !key.isModifier).firstOrNull;

  static const List<RemoteKey> _special = [
    RemoteKey.escape,
    RemoteKey.tab,
    RemoteKey.enter,
    RemoteKey.space,
    RemoteKey.backspace,
    RemoteKey.delete,
    RemoteKey.insert,
    RemoteKey.home,
    RemoteKey.end,
    RemoteKey.pageUp,
    RemoteKey.pageDown,
    RemoteKey.arrowUp,
    RemoteKey.arrowDown,
    RemoteKey.arrowLeft,
    RemoteKey.arrowRight,
    RemoteKey.printScreen,
    RemoteKey.menu,
    RemoteKey.capsLock,
  ];

  static List<RemoteKey> _range(RemoteKey from, RemoteKey to) =>
      RemoteKey.values.sublist(from.index, to.index + 1);

  /// Always in the same order, whichever was tapped first: Ctrl+Shift+Esc.
  List<RemoteKey> get _result => [
    for (final key in [RemoteKey.ctrl, RemoteKey.win, RemoteKey.alt, RemoteKey.shift])
      if (_modifiers.contains(key)) key,
    ?_key,
  ];

  bool get _isValid => _key != null || (widget.allowModifierAlone && _modifiers.length == 1);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final groups = [
      (l10n.keysSpecial, _special),
      (l10n.keysLetters, _range(RemoteKey.a, RemoteKey.z)),
      (l10n.keysDigits, _range(RemoteKey.digit0, RemoteKey.digit9)),
      (l10n.keysFunction, _range(RemoteKey.f1, RemoteKey.f12)),
      (l10n.keysSigns, _range(RemoteKey.minus, RemoteKey.plus)),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  _result.isEmpty ? l10n.chooseKeys : comboLabel(_result),
                  style: theme.textTheme.headlineSmall,
                ),
              ),
              FilledButton(
                onPressed: _isValid ? () => Navigator.pop(context, _result) : null,
                child: Text(l10n.done),
              ),
            ],
          ),
        ),
        const Divider(),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            children: [
              Text(l10n.modifierKeys, style: theme.textTheme.titleSmall),
              const SizedBox(height: 4),
              Wrap(
                spacing: 8,
                children: [
                  for (final key in RemoteKey.values.where((key) => key.isModifier))
                    FilterChip(
                      label: Text(keyLabel(key)),
                      selected: _modifiers.contains(key),
                      onSelected: (selected) =>
                          setState(() => selected ? _modifiers.add(key) : _modifiers.remove(key)),
                    ),
                ],
              ),
              for (final (title, keys) in groups) ...[
                const SizedBox(height: 12),
                Text(title, style: theme.textTheme.titleSmall),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final key in keys)
                      ChoiceChip(
                        showCheckmark: false,
                        label: Text(keyLabel(key), semanticsLabel: keySemantics(l10n, [key])),
                        selected: _key == key,
                        onSelected: (selected) => setState(() => _key = selected ? key : null),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
