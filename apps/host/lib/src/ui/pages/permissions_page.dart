import 'dart:async';

import 'package:ard_protocol/ard_protocol.dart' show AppKind, newId;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

import '../../../l10n/generated/app_localizations.dart';
import '../../app/providers.dart';
import '../../core/host_config.dart';
import '../../files/shared_folders.dart';
import '../../system/app_launcher.dart';
import '../widgets/page_frame.dart';
import '../widgets/session_notice.dart';

/// True while a phone is connected. It could press the buttons of this page, so they are
/// off; `HostRuntime.changePermissions` refuses as well.
final _isLockedProvider = Provider<bool>((ref) => ref.watch(sessionProvider) != null);

/// What a paired phone may do. Nothing here can be changed over the network.
class PermissionsPage extends ConsumerWidget {
  const PermissionsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = L10n.of(context);
    return PageFrame(
      title: texts.navPermissions,
      subtitle: texts.permissionsBody,
      children: [
        if (ref.watch(_isLockedProvider)) ...[
          SessionNotice(title: texts.permissionsBlockedTitle, body: texts.permissionsBlockedBody),
          const SizedBox(height: 28),
        ],
        const _ClipboardAndFiles(),
        const _SharedFolders(),
        const _AllowedApps(),
      ],
    );
  }
}

class _ClipboardAndFiles extends ConsumerWidget {
  const _ClipboardAndFiles();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = L10n.of(context);
    final runtime = ref.watch(runtimeProvider);
    final isLocked = ref.watch(_isLockedProvider);
    final config = ref.watch(configProvider);
    return Section(
      children: [
        SwitchRow(
          icon: Icons.content_paste,
          title: texts.clipboardTitle,
          subtitle: texts.clipboardBody,
          value: config.clipboardSync,
          onChanged: isLocked
              ? null
              : (value) =>
                    unawaited(runtime.changePermissions((c) => c.copyWith(clipboardSync: value))),
        ),
        SectionRow(
          icon: Icons.download_outlined,
          title: texts.receiveTitle,
          subtitle: '${texts.receiveBody}\n${runtime.receiveFolder}',
          trailing: OutlinedButton(
            onPressed: isLocked
                ? null
                : () async {
                    final path = await runtime.shell.pickFolder(texts.pickFolderReceive);
                    if (path != null)
                      await runtime.changePermissions((c) => c.copyWith(receiveFolder: path));
                  },
            child: Text(texts.changeFolder),
          ),
        ),
      ],
    );
  }
}

class _SharedFolders extends ConsumerWidget {
  const _SharedFolders();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = L10n.of(context);
    final runtime = ref.watch(runtimeProvider);
    final isLocked = ref.watch(_isLockedProvider);
    final folders = ref.watch(configProvider.select((config) => config.folders));
    return Section(
      title: texts.sharedTitle,
      subtitle: texts.sharedBody,
      action: OutlinedButton.icon(
        onPressed: isLocked
            ? null
            : () async {
                final path = await runtime.shell.pickFolder(texts.pickFolderShare);
                if (path == null) return;
                await runtime.changePermissions((config) {
                  if (config.folders.any((folder) => p.windows.equals(folder.path, path)))
                    return config;
                  final name = shareNameFor(path, config.folders.map((folder) => folder.name));
                  return config.copyWith(
                    folders: [
                      ...config.folders,
                      SharedFolder(name: name, path: path),
                    ],
                  );
                });
              },
        icon: const Icon(Icons.add, size: 18),
        label: Text(texts.addFolder),
      ),
      children: [
        if (folders.isEmpty) EmptyRow(text: texts.sharedEmpty),
        for (final folder in folders)
          SectionRow(
            icon: Icons.folder_outlined,
            title: folder.name,
            subtitle: folder.path,
            trailing: _RemoveButton(
              onPressed: isLocked
                  ? null
                  : () => unawaited(
                      runtime.changePermissions(
                        (c) => c.copyWith(folders: [...c.folders.where((f) => f != folder)]),
                      ),
                    ),
            ),
          ),
      ],
    );
  }
}

class _AllowedApps extends ConsumerWidget {
  const _AllowedApps();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = L10n.of(context);
    final runtime = ref.watch(runtimeProvider);
    final isLocked = ref.watch(_isLockedProvider);
    final apps = ref.watch(configProvider.select((config) => config.apps));
    final suggestions = ref
        .watch(suggestedAppsProvider)
        .map((app) => _named(app, texts))
        .where((app) => !apps.any((a) => p.windows.equals(a.path, app.path)));

    Future<bool> add(ApprovedApp app) => runtime.changePermissions(
      (c) => c.apps.any((other) => p.windows.equals(other.path, app.path))
          ? c
          : c.copyWith(apps: [...c.apps, app]),
    );

    return Section(
      title: texts.appsTitle,
      subtitle: texts.appsBody,
      action: OutlinedButton.icon(
        onPressed: isLocked
            ? null
            : () async {
                final messenger = ScaffoldMessenger.of(context);
                final path = await runtime.shell.pickApp(texts.pickApp, texts.pickAppFilter);
                if (path == null) return;
                if (!isProgramPath(path)) {
                  messenger.showSnackBar(SnackBar(content: Text(texts.appNotSupported)));
                  return;
                }
                await add(
                  ApprovedApp(
                    id: newId(),
                    name: p.windows.basenameWithoutExtension(path),
                    path: path,
                    kind: kindForProgram(path),
                  ),
                );
              },
        icon: const Icon(Icons.add, size: 18),
        label: Text(texts.addApp),
      ),
      children: [
        if (apps.isEmpty) EmptyRow(text: texts.appsEmpty),
        for (final app in apps)
          SectionRow(
            icon: Icons.apps,
            title: app.name,
            subtitle: app.kind == AppKind.claude ? texts.claudeAppBody : app.path,
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (app.kind != AppKind.claude)
                  Tooltip(
                    message: texts.opensLinksBody,
                    child: FilterChip(
                      label: Text(texts.opensLinks),
                      selected: app.kind == AppKind.browser,
                      onSelected: isLocked
                          ? null
                          : (isBrowser) => unawaited(
                              runtime.changePermissions(
                                (c) => c.copyWith(
                                  apps: [
                                    for (final other in c.apps)
                                      other.id == app.id
                                          ? other.withKind(
                                              isBrowser ? AppKind.browser : AppKind.program,
                                            )
                                          : other,
                                  ],
                                ),
                              ),
                            ),
                    ),
                  ),
                const SizedBox(width: 8),
                _RemoveButton(
                  onPressed: isLocked
                      ? null
                      : () => unawaited(
                          runtime.changePermissions(
                            (c) => c.copyWith(apps: [...c.apps.where((a) => a.id != app.id)]),
                          ),
                        ),
                ),
              ],
            ),
          ),
        if (suggestions.isNotEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(texts.suggestions, style: Theme.of(context).textTheme.bodySmall),
                for (final app in suggestions)
                  ActionChip(
                    avatar: const Icon(Icons.add, size: 16),
                    label: Text(app.name),
                    onPressed: isLocked ? null : () => unawaited(add(app)),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  static ApprovedApp _named(ApprovedApp app, L10n texts) => ApprovedApp(
    id: app.id,
    path: app.path,
    kind: app.kind,
    name: switch (app.id) {
      'notepad' => texts.appNotepad,
      'calculator' => texts.appCalculator,
      'explorer' => texts.appExplorer,
      _ => app.name,
    },
  );
}

class _RemoveButton extends StatelessWidget {
  const _RemoveButton({required this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: L10n.of(context).remove,
    onPressed: onPressed,
    icon: const Icon(Icons.close, size: 18),
  );
}
