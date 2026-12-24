import 'package:material_ui/material_ui.dart';

enum StatusTone { good, busy, bad, idle }

/// Small colored dot. Always next to a text that says the same.
class StatusDot extends StatelessWidget {
  const StatusDot({required this.tone, this.size = 8, super.key});

  final StatusTone tone;
  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = switch (tone) {
      StatusTone.good => scheme.primary,
      StatusTone.busy => scheme.outline,
      StatusTone.bad => scheme.tertiary,
      StatusTone.idle => scheme.outlineVariant,
    };
    return DecoratedBox(
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      child: SizedBox.square(dimension: size),
    );
  }
}
