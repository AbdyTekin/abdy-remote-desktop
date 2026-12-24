import 'package:material_ui/material_ui.dart';

import '../app/theme.dart';

/// Width at which text and forms stop growing in landscape and on tablets.
const double kReadableWidth = 640;

/// Centres [child] and keeps it readable on wide screens.
class ReadableWidth extends StatelessWidget {
  const ReadableWidth({required this.child, this.width = kReadableWidth, super.key});

  final Widget child;
  final double width;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    // As low as its content, so that a bottom sheet doesn't fill the screen.
    heightFactor: 1,
    child: ConstrainedBox(
      constraints: BoxConstraints(maxWidth: width),
      child: child,
    ),
  );
}

/// Padding of a scrolling page. The list runs under Android's gesture bar, and its last
/// entry can still be moved above it.
EdgeInsets pagePadding(
  BuildContext context, {
  double left = 20,
  double top = 8,
  double right = 20,
  double bottom = 32,
}) => EdgeInsets.fromLTRB(left, top, right, bottom + MediaQuery.paddingOf(context).bottom);

/// Heading of a group on a page.
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {this.action, super.key});

  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: 48),
    child: Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(text, style: Theme.of(context).textTheme.titleMedium),
          ),
        ),
        ?action,
      ],
    ),
  );
}

/// An icon in a tinted square; gives rows and messages a calm anchor.
class IconBadge extends StatelessWidget {
  const IconBadge(this.icon, {this.size = 44, this.color, this.background, super.key});

  final IconData icon;
  final double size;
  final Color? color;
  final Color? background;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: background ?? scheme.primaryContainer,
        borderRadius: BorderRadius.circular(size * 0.32),
      ),
      child: Icon(icon, size: size * 0.52, color: color ?? scheme.onPrimaryContainer),
    );
  }
}

/// Full-page message for empty and error states: what happened and what to do next.
class MessageView extends StatelessWidget {
  const MessageView({
    required this.icon,
    required this.title,
    required this.text,
    this.actions = const [],
    this.isError = false,
    super.key,
  });

  final IconData icon;
  final String title;
  final String text;
  final List<Widget> actions;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              IconBadge(
                icon,
                size: 56,
                color: isError ? scheme.onTertiary : null,
                background: isError ? scheme.tertiary : null,
              ),
              const SizedBox(height: 20),
              Semantics(
                header: true,
                liveRegion: isError,
                child: Text(title, style: theme.textTheme.headlineSmall),
              ),
              const SizedBox(height: 8),
              Text(
                text,
                style: theme.textTheme.bodyLarge?.copyWith(color: scheme.onSurfaceVariant),
              ),
              if (actions.isNotEmpty) ...[
                const SizedBox(height: 24),
                Wrap(spacing: 12, runSpacing: 12, children: actions),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Inline notice that informs without blocking the page.
class NoticeBar extends StatelessWidget {
  const NoticeBar({
    required this.icon,
    required this.title,
    required this.text,
    this.action,
    super.key,
  });

  final IconData icon;
  final String title;
  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Semantics(
      container: true,
      liveRegion: true,
      child: Container(
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(Corners.tile),
        ),
        padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
        child: Row(
          children: [
            Icon(icon, color: scheme.tertiary),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: theme.textTheme.titleSmall),
                  const SizedBox(height: 2),
                  Text(
                    text,
                    style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            ?action,
          ],
        ),
      ),
    );
  }
}

/// Rounded surface that reacts to touch.
class TapCard extends StatelessWidget {
  const TapCard({
    required this.child,
    this.onTap,
    this.color,
    this.radius = Corners.card,
    this.padding = const EdgeInsets.all(20),
    this.semanticLabel,
    super.key,
  });

  final Widget child;
  final VoidCallback? onTap;
  final Color? color;
  final double radius;
  final EdgeInsetsGeometry padding;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) => Material(
    color: color ?? Theme.of(context).colorScheme.surfaceContainerLow,
    borderRadius: BorderRadius.circular(radius),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Semantics(
        label: semanticLabel,
        button: onTap != null,
        child: Padding(padding: padding, child: child),
      ),
    ),
  );
}

/// Asks before something that can't be undone.
Future<bool> confirm(
  BuildContext context, {
  required String title,
  required String text,
  required String action,
  String? cancel,
  bool isDestructive = true,
}) async {
  final scheme = Theme.of(context).colorScheme;
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(text),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(cancel ?? MaterialLocalizations.of(context).cancelButtonLabel),
        ),
        FilledButton(
          style: isDestructive
              ? FilledButton.styleFrom(
                  backgroundColor: scheme.tertiary,
                  foregroundColor: scheme.onTertiary,
                )
              : null,
          onPressed: () => Navigator.pop(context, true),
          child: Text(action),
        ),
      ],
    ),
  );
  return result ?? false;
}

void showMessage(BuildContext context, String text, {SnackBarAction? action}) {
  ScaffoldMessenger.of(context)
    ..clearSnackBars()
    ..showSnackBar(SnackBar(content: Text(text), action: action, persist: false));
}

/// How a list row looks while it is being dragged to another place.
Widget liftedRow(Widget child, int index, Animation<double> animation) => Builder(
  builder: (context) => Material(
    elevation: 4,
    color: Theme.of(context).colorScheme.surfaceContainerHigh,
    borderRadius: BorderRadius.circular(Corners.tile),
    clipBehavior: Clip.antiAlias,
    child: child,
  ),
);
