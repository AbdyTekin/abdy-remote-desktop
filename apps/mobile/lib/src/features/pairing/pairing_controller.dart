import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../services/pairing_service.dart';

sealed class PairingState {
  const PairingState();
}

class PairingIdle extends PairingState {
  const PairingIdle();
}

class PairingBusy extends PairingState {
  const PairingBusy(this.step);

  final PairingStep step;
}

class PairingFailed extends PairingState {
  const PairingFailed(this.problem);

  final PairingProblem problem;
}

class PairingSucceeded extends PairingState {
  const PairingSucceeded(this.host);

  final PairedHost host;
}

final pairingControllerProvider = NotifierProvider.autoDispose<PairingController, PairingState>(
  PairingController.new,
);

/// Drives the two pairing pages (FR-01).
class PairingController extends Notifier<PairingState> {
  Completer<void>? _cancelled;

  @override
  PairingState build() {
    ref.onDispose(() => _cancelled?.complete());
    return const PairingIdle();
  }

  /// Forgets the result of an earlier attempt when a page is opened again before Riverpod
  /// has thrown the old state away.
  void open() {
    if (state is! PairingBusy) reset();
  }

  void reset() {
    _cancelled?.complete();
    _cancelled = null;
    state = const PairingIdle();
  }

  Future<void> scan(String text) => _pair(() => PairingTicket.fromQr(text));

  Future<void> type({required String server, required String code}) =>
      _pair(() => PairingTicket.typed(server: server, code: code));

  Future<void> _pair(PairingTicket Function() read) async {
    if (state is PairingBusy) return;
    final cancelled = _cancelled = Completer<void>();
    bool isCurrent() => ref.mounted && identical(cancelled, _cancelled);
    try {
      final ticket = read();
      state = const PairingBusy(PairingStep.reachingServer);
      final host = await ref
          .read(pairingServiceProvider)
          .pair(
            ticket,
            cancelled: cancelled.future,
            onStep: (step) {
              if (isCurrent()) state = PairingBusy(step);
            },
          );
      // Brings back macros and shortcuts that an earlier phone has backed up (FR-62).
      final sync = ref.read(syncServiceProvider);
      await sync.restart(ticket.server);
      unawaited(sync.syncServer(ticket.server.toString()));
      if (isCurrent()) state = PairingSucceeded(host);
    } on PairingException catch (error) {
      if (isCurrent()) state = PairingFailed(error.problem);
    } finally {
      if (identical(cancelled, _cancelled)) _cancelled = null;
    }
  }
}
