import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/texts.dart';
import '../../app/theme.dart';
import '../../data/shortcut_layout.dart';
import '../../session/session_input.dart';
import '../../session/session_layout.dart';
import '../../session/sticky_modifiers.dart';
import '../macros/macro_visuals.dart';
import 'session_colors.dart';
import 'session_desk.dart';

/// The user's shortcuts as a horizontal bar (portrait) or as columns in the gutter beside
/// the picture (landscape), FR-23.
class ShortcutKeys extends ConsumerWidget {
  const ShortcutKeys({required this.desk, required this.axis, super.key});

  final SessionDesk desk;
  final Axis axis;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hostId = desk.session.hostId;
    final layout = ref.watch(shortcutLayoutProvider(hostId)).value ?? ShortcutLayout.standard;
    final keys = [
      for (final shortcut in layout.shortcuts)
        ShortcutKey(shortcut: shortcut, desk: desk, isCompact: axis == Axis.vertical),
      _EditKey(onTap: () => context.push('/shortcuts/$hostId')),
    ];
    if (axis == Axis.horizontal) {
      return SizedBox(
        height: 52,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
          itemCount: keys.length,
          separatorBuilder: (_, _) => const SizedBox(width: 6),
          itemBuilder: (_, index) => keys[index],
        ),
      );
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = SessionLayout.columnsFor(constraints.maxWidth);
        return GridView.builder(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            mainAxisExtent: 48,
            mainAxisSpacing: 5,
            crossAxisSpacing: 5,
          ),
          itemCount: keys.length,
          itemBuilder: (_, index) => keys[index],
        );
      },
    );
  }
}

class ShortcutKey extends StatelessWidget {
  const ShortcutKey({
    required this.shortcut,
    required this.desk,
    this.isCompact = false,
    super.key,
  });

  final Shortcut shortcut;
  final SessionDesk desk;
  final bool isCompact;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: desk.modifiers,
    builder: (context, _) {
      final l10n = context.l10n;
      final state = shortcut.isModifier
          ? desk.modifiers.stateOf(shortcut.keys.first)
          : ModifierState.off;
      final isActive = state != ModifierState.off;
      return Semantics(
        button: true,
        toggled: shortcut.isModifier ? isActive : null,
        label: switch (state) {
          ModifierState.locked => l10n.keyLocked(keySemantics(l10n, shortcut.keys)),
          ModifierState.once => l10n.keyActive(keySemantics(l10n, shortcut.keys)),
          ModifierState.off => keySemantics(l10n, shortcut.keys),
        },
        excludeSemantics: true,
        onTap: _onTap,
        child: Material(
          color: isActive ? SessionColors.accent : SessionColors.raised,
          borderRadius: BorderRadius.circular(Corners.key),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: _onTap,
            child: ConstrainedBox(
              constraints: BoxConstraints(minWidth: isCompact ? 0 : 52, minHeight: 48),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: isCompact ? 3 : 12),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: _label(isActive ? SessionColors.onAccent : SessionColors.text),
                    ),
                  ),
                  // The lock is a bar as well as a colour, so it can be told from "once".
                  if (state == ModifierState.locked)
                    Positioned(
                      bottom: 5,
                      child: Container(
                        width: 18,
                        height: 3,
                        decoration: BoxDecoration(
                          color: SessionColors.onAccent,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );

  void _onTap() {
    if (shortcut.isModifier) {
      desk
        ..feel(HapticCue.key)
        ..modifiers.tap(shortcut.keys.first);
    } else {
      desk.input.press(shortcut.keys);
    }
  }

  /// Combinations get two lines in the narrow gutter: "Ctrl" above "C" stays readable.
  Widget _label(Color color) {
    final keys = shortcut.keys.map(keyLabel).toList();
    final style = TextStyle(color: color, fontSize: 15, height: 1.05, fontWeight: FontWeight.w600);
    if (!isCompact || keys.length == 1) {
      return Text(keys.join('+'), style: style, maxLines: 1, textScaler: TextScaler.noScaling);
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          keys.sublist(0, keys.length - 1).join('+'),
          style: style.copyWith(fontSize: 11, color: color.withValues(alpha: 0.8)),
          textScaler: TextScaler.noScaling,
        ),
        Text(keys.last, style: style, textScaler: TextScaler.noScaling),
      ],
    );
  }
}

class _EditKey extends StatelessWidget {
  const _EditKey({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.transparent,
    shape: RoundedRectangleBorder(
      side: const BorderSide(color: SessionColors.line),
      borderRadius: BorderRadius.circular(Corners.key),
    ),
    clipBehavior: Clip.antiAlias,
    child: IconButton(
      tooltip: context.l10n.editShortcuts,
      onPressed: onTap,
      color: SessionColors.soft,
      icon: const Icon(Icons.edit_outlined, size: 20),
    ),
  );
}
