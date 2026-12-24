import 'dart:async';

import 'package:ard_protocol/ard_protocol.dart' show SessionEndReason;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../app/providers.dart';

/// Ends the running session. [onEnded] runs once the phone is disconnected.
class EndSessionButton extends ConsumerWidget {
  const EndSessionButton({this.onEnded, super.key});

  final Future<void> Function()? onEnded;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    return FilledButton(
      style: FilledButton.styleFrom(
        backgroundColor: scheme.tertiary,
        foregroundColor: scheme.onTertiary,
      ),
      onPressed: () => unawaited(_end(ref)),
      child: Text(L10n.of(context).endSession),
    );
  }

  Future<void> _end(WidgetRef ref) async {
    await ref.read(runtimeProvider).sessions.end(SessionEndReason.hostEnded);
    await onEnded?.call();
  }
}

/// Says why something can't be done while a phone is connected, and offers the way out.
class SessionNotice extends StatelessWidget {
  const SessionNotice({required this.body, this.title, super.key});

  final String? title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Semantics(
      container: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: scheme.primaryContainer,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Row(
            children: [
              Icon(Icons.lock_outline, size: 22, color: scheme.onPrimaryContainer),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (title case final text?) ...[
                      Text(
                        text,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: scheme.onPrimaryContainer,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 3),
                    ],
                    Text(
                      body,
                      style: theme.textTheme.bodySmall?.copyWith(color: scheme.onPrimaryContainer),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 20),
              const EndSessionButton(),
            ],
          ),
        ),
      ),
    );
  }
}
