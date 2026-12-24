import 'dart:async';

import 'package:ard_protocol/ard_protocol.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/texts.dart';
import '../../session/remote_session.dart';
import '../../session/session_manager.dart';
import '../../widgets/common.dart';
import '../session/problem_texts.dart';
import 'transfer_strip.dart';

/// Shared folders of the PC (FR-52).
class BrowsePage extends ConsumerStatefulWidget {
  const BrowsePage({required this.hostId, super.key});

  final String hostId;

  @override
  ConsumerState<BrowsePage> createState() => _BrowsePageState();
}

class _BrowsePageState extends ConsumerState<BrowsePage> {
  late final SessionLease _lease = ref
      .read(sessionManagerProvider)
      .acquire(widget.hostId, SessionMode.data);

  /// Folder names from the share down; empty at the list of shares.
  List<String> _path = const [];
  FolderListing? _listing;
  (String title, String text)? _problem;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _lease;
    WidgetsBinding.instance.addPostFrameCallback((_) => _open(const []));
  }

  @override
  void dispose() {
    _lease.release();
    super.dispose();
  }

  Future<void> _open(List<String> path) async {
    final l10n = context.l10n;
    setState(() {
      _path = path;
      _listing = null;
      _problem = null;
      _isLoading = true;
    });
    FolderListing? listing;
    (String, String)? problem;
    try {
      _lease.retry();
      final session = await _lease.usable();
      Future<ControlMessage> list() =>
          session.ask((ref) => ListFolder(ref: ref, path: path.join('/')));
      var answer = await list();
      if (answer case ActionResult(code: 'busy')) {
        // The PC reads one folder at a time and may still be busy with the last one.
        await Future<void>.delayed(const Duration(milliseconds: 600));
        answer = await list();
      }
      if (answer is FolderListing) {
        listing = answer;
      } else {
        final code = answer is ActionResult ? answer.code : '';
        problem = (
          l10n.folderErrorTitle,
          code == 'forbidden' ? l10n.folderForbidden : l10n.folderErrorText,
        );
      }
    } on SessionException catch (error) {
      final text = describeProblem(l10n, error.problem);
      problem = (text.title, text.text);
    }
    // An answer for a folder the user has already left.
    if (!mounted || !identical(path, _path)) return;
    setState(() {
      _listing = listing;
      _problem = problem;
      _isLoading = false;
    });
  }

  void _up() => unawaited(_open(_path.sublist(0, _path.length - 1)));

  Future<void> _download(FolderEntry entry) async {
    final l10n = context.l10n;
    await ref
        .read(transferManagerProvider)
        .receive(
          widget.hostId,
          path: [..._path, entry.name].join('/'),
          name: entry.name,
          size: entry.size,
        );
    if (mounted) showMessage(context, l10n.downloadQueued(entry.name));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return PopScope(
      canPop: _path.isEmpty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _up();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(_path.isEmpty ? l10n.sharedFolders : _path.last),
          actions: [
            IconButton(
              tooltip: l10n.transfers,
              onPressed: () => context.push('/transfers'),
              icon: const Icon(Icons.swap_vert),
            ),
            const SizedBox(width: 8),
          ],
        ),
        body: SafeArea(
          top: false,
          bottom: false,
          child: ReadableWidth(
            width: 760,
            child: Column(
              children: [
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 20),
                  child: TransferStrip(),
                ),
                Expanded(child: _content(l10n)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _content(L10n l10n) {
    final problem = _problem;
    final listing = _listing;
    if (problem != null) {
      return MessageView(
        icon: Icons.folder_off_outlined,
        title: problem.$1,
        text: problem.$2,
        isError: true,
        actions: [FilledButton(onPressed: () => _open(_path), child: Text(l10n.retry))],
      );
    }
    if (_isLoading || listing == null) return const Center(child: CircularProgressIndicator());
    if (listing.entries.isEmpty) {
      return MessageView(
        icon: Icons.folder_open_outlined,
        title: _path.isEmpty ? l10n.noSharesTitle : l10n.folderEmptyTitle,
        text: _path.isEmpty ? l10n.noSharesText : l10n.folderEmptyText,
      );
    }
    return RefreshIndicator(
      onRefresh: () => _open([..._path]),
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: pagePadding(context, left: 8, top: 0, right: 8, bottom: 24),
        itemCount: listing.entries.length + (listing.truncated ? 1 : 0),
        itemBuilder: (context, index) {
          if (index == listing.entries.length) {
            return Padding(
              padding: const EdgeInsets.all(20),
              child: Text(l10n.folderTruncated(listing.entries.length)),
            );
          }
          final entry = listing.entries[index];
          final modified = entry.modified;
          return ListTile(
            leading: IconBadge(
              entry.isFolder ? Icons.folder_outlined : Icons.insert_drive_file_outlined,
              size: 40,
            ),
            title: Text(entry.name),
            subtitle: entry.isFolder
                ? null
                : Text(
                    [
                      formatBytes(l10n, entry.size),
                      if (modified != null)
                        formatDateTime(l10n, DateTime.fromMillisecondsSinceEpoch(modified)),
                    ].join(' · '),
                  ),
            trailing: Icon(
              entry.isFolder ? Icons.chevron_right : Icons.download_outlined,
              semanticLabel: entry.isFolder ? null : l10n.downloadFile,
            ),
            onTap: () => entry.isFolder ? _open([..._path, entry.name]) : _download(entry),
          );
        },
      ),
    );
  }
}
