import 'package:ard_protocol/ard_protocol.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/texts.dart';
import '../../app/theme.dart';
import '../../data/macro.dart';
import '../../data/restored_record.dart';
import '../../widgets/common.dart';
import 'key_picker.dart';
import 'macro_tile.dart';
import 'macro_visuals.dart';
import 'step_dialogs.dart';
import 'step_texts.dart';

/// Creates or changes one macro (FR-42).
class MacroEditorPage extends ConsumerStatefulWidget {
  const MacroEditorPage({required this.hostId, this.macroId, super.key});

  final String hostId;

  /// Null for a new macro.
  final String? macroId;

  @override
  ConsumerState<MacroEditorPage> createState() => _MacroEditorPageState();
}

class _MacroEditorPageState extends ConsumerState<MacroEditorPage> {
  final TextEditingController _name = TextEditingController();
  Macro? _original;
  late String _id;
  List<MacroStep> _steps = [];
  MacroIcon _icon = MacroIcon.bolt;
  MacroColor _color = MacroColor.teal;
  bool _isLoaded = false;

  @override
  void initState() {
    super.initState();
    _id = widget.macroId ?? newId();
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  /// Takes over the stored macro once; a sync in the background must not undo edits.
  void _load(List<Macro> macros) {
    if (_isLoaded) return;
    _isLoaded = true;
    final macro = macros.where((macro) => macro.id == widget.macroId).firstOrNull;
    if (macro == null) return;
    _original = macro;
    _name.text = macro.name;
    _steps = [...macro.steps];
    _icon = macro.icon;
    _color = macro.color;
  }

  Macro _build(int position) => Macro(
    id: _id,
    hostId: widget.hostId,
    name: _name.text.trim(),
    steps: _steps,
    icon: _icon,
    color: _color,
    position: _original?.position ?? position,
  );

  bool get _isChanged {
    final original = _original;
    if (original == null) return _name.text.trim().isNotEmpty || _steps.isNotEmpty;
    return canonicalJson(original.toData()) != canonicalJson(_build(0).toData());
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final macros = ref.watch(macrosProvider(widget.hostId)).value;
    if (macros == null) return const Scaffold();
    _load(macros);
    final apps = ref.watch(hostProvider(widget.hostId))?.apps ?? const <AllowedApp>[];
    return ListenableBuilder(
      listenable: _name,
      builder: (context, _) {
        final canSave = _name.text.trim().isNotEmpty && _steps.isNotEmpty;
        return PopScope(
          canPop: !_isChanged,
          onPopInvokedWithResult: (didPop, _) async {
            if (didPop) return;
            final leave = await confirm(
              context,
              title: l10n.discardTitle,
              text: l10n.discardText,
              action: l10n.discard,
              cancel: l10n.keepEditing,
            );
            if (leave && context.mounted) context.pop();
          },
          child: Scaffold(
            appBar: AppBar(
              title: Text(widget.macroId == null ? l10n.newMacro : l10n.editMacro),
              actions: [
                if (_original != null)
                  IconButton(
                    tooltip: l10n.delete,
                    onPressed: _delete,
                    icon: const Icon(Icons.delete_outline),
                  ),
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: TextButton(
                    onPressed: canSave ? () => _save(macros.length) : null,
                    child: Text(l10n.save),
                  ),
                ),
              ],
            ),
            body: SafeArea(
              top: false,
              bottom: false,
              child: ListView(
                padding: pagePadding(context, left: 20, top: 8, right: 20, bottom: 32),
                children: [
                  ReadableWidth(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            IconBadge(
                              iconOf(_icon),
                              size: 56,
                              background: colorOf(_color, theme.brightness),
                              color: theme.colorScheme.surface,
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: TextField(
                                controller: _name,
                                maxLength: Macro.maxNameLength,
                                textCapitalization: TextCapitalization.sentences,
                                decoration: InputDecoration(
                                  labelText: l10n.name,
                                  hintText: l10n.macroNameHint,
                                  counterText: '',
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        _ColorRow(
                          selected: _color,
                          onSelected: (color) => setState(() => _color = color),
                        ),
                        const SizedBox(height: 4),
                        _IconRow(
                          selected: _icon,
                          color: colorOf(_color, theme.brightness),
                          onSelected: (icon) => setState(() => _icon = icon),
                        ),
                        const SizedBox(height: 12),
                        SectionTitle(l10n.steps),
                        _StepList(
                          steps: _steps,
                          apps: apps,
                          onReorder: (from, to) => setState(() {
                            _steps.insert(to, _steps.removeAt(from));
                          }),
                          onRemove: (index) => setState(() => _steps.removeAt(index)),
                          onEdit: (index) async {
                            final step = await _editStep(_steps[index], apps);
                            if (step != null && mounted) setState(() => _steps[index] = step);
                          },
                        ),
                        const SizedBox(height: 8),
                        if (_steps.length < kMaxMacroSteps) _addButtons(l10n, apps),
                        const SizedBox(height: 24),
                        OutlinedButton.icon(
                          onPressed: canSave
                              ? () => runMacro(context, ref, _build(macros.length))
                              : null,
                          icon: const Icon(Icons.play_arrow),
                          label: Text(l10n.testMacro),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          l10n.macroSafety,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _addButtons(L10n l10n, List<AllowedApp> apps) => Wrap(
    spacing: 8,
    runSpacing: 4,
    children: [
      for (final sample in const <MacroStep>[
        MacroKeys([]),
        MacroText(''),
        MacroOpenApp(''),
        MacroOpenLink(appId: '', url: ''),
        MacroClaudeChat(appId: ''),
        MacroMedia(MediaAction.playPause),
        MacroDelay(500),
      ])
        ActionChip(
          avatar: Icon(stepIcon(sample), size: 18),
          label: Text(stepKind(l10n, sample)),
          onPressed: () async {
            final step = await _editStep(sample, apps);
            if (step != null && mounted) setState(() => _steps = [..._steps, step]);
          },
        ),
    ],
  );

  Future<MacroStep?> _editStep(MacroStep step, List<AllowedApp> apps) async {
    switch (step) {
      case MacroKeys(:final keys):
        final picked = await pickKeys(context, initial: keys);
        return picked == null ? null : MacroKeys(picked);
      case MacroText(:final text):
        final entered = await showDialog<String>(
          context: context,
          builder: (_) => _TextStepDialog(initial: text),
        );
        return entered == null || entered.isEmpty ? null : MacroText(entered);
      case MacroDelay(:final milliseconds):
        final chosen = await _choose(context.l10n.stepDelay, [
          for (final ms in const [200, 500, 1000, 2000, 3000, 5000])
            (ms, stepSummary(context.l10n, MacroDelay(ms), const [])),
        ], milliseconds);
        return chosen == null ? null : MacroDelay(chosen);
      case MacroMedia(:final action):
        final chosen = await _choose(context.l10n.stepMedia, [
          for (final option in MediaAction.values) (option, mediaLabel(context.l10n, option)),
        ], action);
        return chosen == null ? null : MacroMedia(chosen);
      case MacroOpenApp(:final appId):
        if (apps.isEmpty) {
          showMessage(context, context.l10n.noAllowedApps);
          return null;
        }
        final chosen = await _choose(context.l10n.stepApp, [
          for (final app in apps) (app.id, app.name),
        ], appId);
        return chosen == null ? null : MacroOpenApp(chosen);
      case MacroOpenLink():
        final browsers = [
          for (final app in apps)
            if (app.kind == AppKind.browser) app,
        ];
        if (browsers.isEmpty) {
          showMessage(context, context.l10n.noBrowser);
          return null;
        }
        final site = await showDialog<SiteChoice>(
          context: context,
          builder: (_) => SiteStepDialog(browsers: browsers, initial: step),
        );
        return site?.step;
      case MacroClaudeChat(:final prompt, :final send):
        final claude = apps.where((app) => app.kind == AppKind.claude).firstOrNull;
        if (claude == null) {
          showMessage(context, context.l10n.noClaude);
          return null;
        }
        return showDialog<MacroClaudeChat>(
          context: context,
          builder: (_) => ClaudeStepDialog(
            initial: MacroClaudeChat(appId: claude.id, prompt: prompt, send: send),
          ),
        );
    }
  }

  Future<T?> _choose<T>(String title, List<(T, String)> options, T current) => showDialog<T>(
    context: context,
    builder: (context) => SimpleDialog(
      title: Text(title),
      children: [
        for (final (value, label) in options)
          SimpleDialogOption(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
            onPressed: () => Navigator.pop(context, value),
            child: Row(
              children: [
                Expanded(child: Text(label, style: Theme.of(context).textTheme.bodyLarge)),
                if (value == current) const Icon(Icons.check, size: 20),
              ],
            ),
          ),
      ],
    ),
  );

  Future<void> _save(int position) async {
    try {
      await ref.read(syncedRepositoryProvider).saveMacro(_build(position));
    } on RecordTooLargeException {
      if (mounted) showMessage(context, context.l10n.macroTooLong);
      return;
    }
    if (mounted) context.pop();
  }

  Future<void> _delete() async {
    final l10n = context.l10n;
    final original = _original!;
    final confirmed = await confirm(
      context,
      title: l10n.deleteMacroTitle(original.name),
      text: l10n.deleteMacroText,
      action: l10n.delete,
    );
    if (!confirmed) return;
    await ref.read(syncedRepositoryProvider).deleteMacro(original);
    if (mounted) context.pop();
  }
}

class _ColorRow extends StatelessWidget {
  const _ColorRow({required this.selected, required this.onSelected});

  final MacroColor selected;
  final ValueChanged<MacroColor> onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Wrap(
      children: [
        for (final color in MacroColor.values)
          Semantics(
            button: true,
            selected: color == selected,
            label: colorName(context.l10n, color),
            child: InkResponse(
              radius: 26,
              onTap: () => onSelected(color),
              child: SizedBox.square(
                dimension: 48,
                child: Center(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    width: color == selected ? 36 : 30,
                    height: color == selected ? 36 : 30,
                    decoration: BoxDecoration(
                      color: colorOf(color, theme.brightness),
                      shape: BoxShape.circle,
                    ),
                    child: color == selected
                        ? Icon(Icons.check, size: 20, color: theme.colorScheme.surface)
                        : null,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _IconRow extends StatelessWidget {
  const _IconRow({required this.selected, required this.color, required this.onSelected});

  final MacroIcon selected;
  final Color color;
  final ValueChanged<MacroIcon> onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      height: 52,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          for (final icon in MacroIcon.values)
            IconButton(
              isSelected: icon == selected,
              tooltip: iconName(context.l10n, icon),
              style: IconButton.styleFrom(
                backgroundColor: icon == selected ? theme.colorScheme.surfaceContainerHigh : null,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Corners.key)),
              ),
              color: icon == selected ? color : theme.colorScheme.onSurfaceVariant,
              onPressed: () => onSelected(icon),
              icon: Icon(iconOf(icon)),
            ),
        ],
      ),
    );
  }
}

class _StepList extends StatelessWidget {
  const _StepList({
    required this.steps,
    required this.apps,
    required this.onReorder,
    required this.onRemove,
    required this.onEdit,
  });

  final List<MacroStep> steps;
  final List<AllowedApp> apps;
  final void Function(int from, int to) onReorder;
  final void Function(int index) onRemove;
  final void Function(int index) onEdit;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    if (steps.isEmpty) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(
          l10n.stepsEmpty,
          style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
        ),
      );
    }
    return ReorderableListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      buildDefaultDragHandles: false,
      // The gap below a step belongs to its row, so a shadow around the row would be too tall.
      proxyDecorator: (child, _, _) => Transform.scale(
        scale: 1.03,
        child: Material(type: MaterialType.transparency, child: child),
      ),
      itemCount: steps.length,
      onReorderItem: onReorder,
      itemBuilder: (context, index) {
        final step = steps[index];
        return Padding(
          key: ObjectKey(step),
          padding: const EdgeInsets.only(bottom: 8),
          child: TapCard(
            radius: Corners.tile,
            padding: const EdgeInsets.fromLTRB(16, 6, 0, 6),
            onTap: () => onEdit(index),
            child: Row(
              children: [
                Icon(stepIcon(step), size: 20, color: theme.colorScheme.onSurfaceVariant),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        stepSummary(l10n, step, apps),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall,
                      ),
                      Text(
                        stepKind(l10n, step),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: l10n.removeStep,
                  onPressed: () => onRemove(index),
                  icon: const Icon(Icons.close, size: 20),
                ),
                ReorderableDragStartListener(
                  index: index,
                  child: Semantics(
                    label: l10n.reorder,
                    child: const SizedBox.square(dimension: 48, child: Icon(Icons.drag_handle)),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _TextStepDialog extends StatefulWidget {
  const _TextStepDialog({required this.initial});

  final String initial;

  @override
  State<_TextStepDialog> createState() => _TextStepDialogState();
}

class _TextStepDialogState extends State<_TextStepDialog> {
  late final TextEditingController _text = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(context.l10n.stepText),
    content: TextField(
      controller: _text,
      autofocus: true,
      minLines: 1,
      maxLines: 5,
      maxLength: 1000,
      decoration: InputDecoration(
        hintText: context.l10n.stepTextHint,
        helperText: context.l10n.stepTextHelp,
        helperMaxLines: 4,
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
      ),
      FilledButton(
        onPressed: () => Navigator.pop(context, _text.text),
        child: Text(context.l10n.done),
      ),
    ],
  );
}
