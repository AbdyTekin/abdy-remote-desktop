import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/texts.dart';
import '../../data/database.dart';
import '../../widgets/common.dart';
import '../macros/macro_tile.dart';
import '../macros/restored_page.dart';

/// The first macros of a PC, one tap away from the home screen.
class QuickActions extends ConsumerWidget {
  const QuickActions({required this.host, super.key});

  final HostRow host;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final macros = ref.watch(macrosProvider(host.id)).value ?? const [];
    final notice = RestoredNotice(hostId: host.id);
    if (macros.isEmpty) return notice;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        notice,
        SectionTitle(
          context.l10n.macros,
          action: TextButton(
            onPressed: () => context.push('/macros/${host.id}'),
            child: Text(context.l10n.edit),
          ),
        ),
        MacroGrid(hostId: host.id, limit: 6),
        const SizedBox(height: 16),
      ],
    );
  }
}
