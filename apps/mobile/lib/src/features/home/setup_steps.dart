import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/texts.dart';
import '../../widgets/common.dart';
import '../../widgets/laptop_art.dart';

/// First start: how to get to the first connection. Shown only while the list is empty
/// (FR-02), so that it never takes space from a computer.
class SetupSteps extends StatelessWidget {
  const SetupSteps({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final steps = [
      (l10n.setupTailscaleTitle, l10n.setupTailscaleText),
      (l10n.setupHostTitle, l10n.setupHostText),
      (l10n.setupScanTitle, l10n.setupScanText),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 720;
        final intro = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const LaptopArt(isOn: true, width: 168),
            const SizedBox(height: 24),
            Semantics(
              header: true,
              child: Text(l10n.setupTitle, style: theme.textTheme.headlineMedium),
            ),
            const SizedBox(height: 8),
            Text(
              l10n.setupText,
              style: theme.textTheme.bodyLarge?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
          ],
        );
        final guide = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (index, (title, text)) in steps.indexed)
              _Step(number: index + 1, title: title, text: text, isLast: index == 2),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: () => context.push('/pair'),
              icon: const Icon(Icons.qr_code_scanner),
              label: Text(l10n.scanCode),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => context.push('/pair/manual'),
              child: Text(l10n.enterByHand),
            ),
          ],
        );
        return SingleChildScrollView(
          padding: pagePadding(context, left: 24, top: 16, right: 24, bottom: 32),
          child: isWide
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: intro),
                    const SizedBox(width: 40),
                    Expanded(child: guide),
                  ],
                )
              : ReadableWidth(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [intro, const SizedBox(height: 32), guide],
                  ),
                ),
        );
      },
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({
    required this.number,
    required this.title,
    required this.text,
    required this.isLast,
  });

  final int number;
  final String title;
  final String text;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Column(
            children: [
              Container(
                width: 32,
                height: 32,
                alignment: Alignment.center,
                decoration: BoxDecoration(shape: BoxShape.circle, color: scheme.primaryContainer),
                child: Text(
                  '$number',
                  style: theme.textTheme.titleSmall?.copyWith(color: scheme.onPrimaryContainer),
                ),
              ),
              if (!isLast) Expanded(child: Container(width: 2, color: scheme.outlineVariant)),
            ],
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(top: 4, bottom: isLast ? 0 : 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: theme.textTheme.titleMedium),
                  const SizedBox(height: 4),
                  Text(
                    text,
                    style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
