import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../app/providers.dart';
import '../../app/texts.dart';
import '../../services/pairing_service.dart';
import '../../widgets/common.dart';
import 'pairing_controller.dart';
import 'pairing_status.dart';

/// Builds the camera view and reports QR codes. Replaced in tests, which have no camera.
typedef ScannerBuilder = Widget Function(void Function(String text) onCode);

final scannerBuilderProvider = Provider<ScannerBuilder>(
  (_) =>
      (onCode) => QrScanner(onCode: onCode),
);

/// Reads the QR code on the PC's screen (FR-01).
class ScanPage extends ConsumerWidget {
  const ScanPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final state = ref.watch(pairingControllerProvider);
    final controller = ref.read(pairingControllerProvider.notifier);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.pairTitle)),
      body: SafeArea(
        top: false,
        child: switch (state) {
          PairingIdle() => _ScanBody(onCode: controller.scan),
          PairingBusy(:final step) => PairingWaitView(step: step, onCancel: controller.reset),
          PairingFailed(:final problem) => _failure(context, problem, controller),
          PairingSucceeded(:final host) => PairingDoneView(
            host: host,
            onConnect: () => context.pushReplacement('/session/${host.id}'),
            onClose: () => context.go('/'),
          ),
        },
      ),
    );
  }

  Widget _failure(BuildContext context, PairingProblem problem, PairingController controller) {
    final (title, text) = pairingProblemText(context.l10n, problem);
    return MessageView(
      icon: Icons.link_off,
      title: title,
      text: text,
      isError: true,
      actions: [
        FilledButton(onPressed: controller.reset, child: Text(context.l10n.scanAgain)),
        OutlinedButton(
          onPressed: () {
            controller.reset();
            context.pushReplacement('/pair/manual');
          },
          child: Text(context.l10n.enterByHand),
        ),
      ],
    );
  }
}

class _ScanBody extends ConsumerWidget {
  const _ScanBody({required this.onCode});

  final void Function(String text) onCode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final camera = ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: ref.watch(scannerBuilderProvider)(onCode),
    );
    final help = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(l10n.scanHelpTitle, style: theme.textTheme.titleLarge),
        const SizedBox(height: 6),
        Text(
          l10n.scanHelpText,
          style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
        ),
        const SizedBox(height: 16),
        OutlinedButton.icon(
          // Replaces the page, so the camera doesn't keep running underneath.
          onPressed: () => context.pushReplacement('/pair/manual'),
          icon: const Icon(Icons.keyboard_outlined),
          label: Text(l10n.enterByHand),
        ),
      ],
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
      child: OrientationBuilder(
        builder: (context, orientation) => orientation == Orientation.portrait
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: camera),
                  const SizedBox(height: 20),
                  help,
                ],
              )
            : Row(
                children: [
                  Expanded(child: camera),
                  const SizedBox(width: 24),
                  Expanded(child: SingleChildScrollView(child: help)),
                ],
              ),
      ),
    );
  }
}

class QrScanner extends ConsumerStatefulWidget {
  const QrScanner({required this.onCode, super.key});

  final void Function(String text) onCode;

  @override
  ConsumerState<QrScanner> createState() => _QrScannerState();
}

class _QrScannerState extends ConsumerState<QrScanner> {
  // Only QR codes: fewer formats are faster and can't misread a product's barcode.
  final MobileScannerController _controller = MobileScannerController(
    formats: const [BarcodeFormat.qrCode],
    detectionTimeoutMs: 400,
  );
  bool _isDone = false;

  @override
  void dispose() {
    unawaited(_controller.dispose());
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    final text = capture.barcodes.map((code) => code.rawValue).nonNulls.firstOrNull;
    if (text == null || _isDone) return;
    // The camera delivers the same code many times a second.
    _isDone = true;
    widget.onCode(text);
  }

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      MobileScanner(
        controller: _controller,
        onDetect: _onDetect,
        errorBuilder: (context, error) => _CameraProblem(error: error, onRetry: _controller.start),
      ),
      const IgnorePointer(child: CustomPaint(painter: _FramePainter())),
      Positioned(
        right: 12,
        bottom: 12,
        child: ValueListenableBuilder(
          valueListenable: _controller,
          builder: (context, state, _) => state.torchState == TorchState.unavailable
              ? const SizedBox.shrink()
              : IconButton.filledTonal(
                  tooltip: context.l10n.torch,
                  onPressed: _controller.toggleTorch,
                  icon: Icon(state.torchState == TorchState.on ? Icons.flash_on : Icons.flash_off),
                ),
        ),
      ),
    ],
  );
}

class _CameraProblem extends ConsumerWidget {
  const _CameraProblem({required this.error, required this.onRetry});

  final MobileScannerException error;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final isDenied = error.errorCode == MobileScannerErrorCode.permissionDenied;
    return ColoredBox(
      color: Theme.of(context).colorScheme.surfaceContainerLow,
      child: MessageView(
        icon: Icons.no_photography_outlined,
        title: isDenied ? l10n.cameraDeniedTitle : l10n.cameraErrorTitle,
        text: isDenied ? l10n.cameraDeniedText : l10n.cameraErrorText,
        actions: [
          if (isDenied)
            OutlinedButton(
              onPressed: ref.read(systemBridgeProvider).openAppSettings,
              child: Text(l10n.openSettings),
            )
          else
            OutlinedButton(onPressed: onRetry, child: Text(l10n.retry)),
        ],
      ),
    );
  }
}

/// Four corners that show where to hold the code. The whole picture is searched anyway.
class _FramePainter extends CustomPainter {
  const _FramePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final side = size.shortestSide * 0.62;
    final rect = Rect.fromCenter(center: size.center(Offset.zero), width: side, height: side);
    final paint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    const arm = 30.0;
    const radius = 14.0;
    for (final (corner, dx, dy) in [
      (rect.topLeft, 1.0, 1.0),
      (rect.topRight, -1.0, 1.0),
      (rect.bottomLeft, 1.0, -1.0),
      (rect.bottomRight, -1.0, -1.0),
    ]) {
      canvas.drawPath(
        Path()
          ..moveTo(corner.dx, corner.dy + dy * arm)
          ..lineTo(corner.dx, corner.dy + dy * radius)
          ..quadraticBezierTo(corner.dx, corner.dy, corner.dx + dx * radius, corner.dy)
          ..lineTo(corner.dx + dx * arm, corner.dy),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_FramePainter oldDelegate) => false;
}
