import 'dart:async';

import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:partilha/core/theme/theme.dart';
import 'package:partilha/features/pairing/presentation/pairing_controller.dart';
import 'package:partilha/features/pairing/presentation/pairing_state.dart';

/// Screen displayed by the sender scanning the peer's pairing QR code.
class ScanQrScreen extends StatefulWidget {
  const ScanQrScreen({super.key, required this.controller, this.onPaired});

  final PairingController controller;
  final VoidCallback? onPaired;

  @override
  State<ScanQrScreen> createState() => _ScanQrScreenState();
}

class _ScanQrScreenState extends State<ScanQrScreen> {
  late final MobileScannerController _scannerController;
  bool _hasScanned = false;

  @override
  void initState() {
    super.initState();
    _scannerController = MobileScannerController();
    widget.controller.startScanning();
    widget.controller.addListener(_onControllerChanged);
  }

  void _onControllerChanged() {
    if (widget.controller.state is PairingStatePaired) {
      widget.onPaired?.call();
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onControllerChanged);
    unawaited(_scannerController.dispose());
    super.dispose();
  }

  void _handleBarcode(BarcodeCapture capture) {
    if (_hasScanned) return;
    final List<Barcode> barcodes = capture.barcodes;
    for (final Barcode barcode in barcodes) {
      final String? rawValue = barcode.rawValue;
      if (rawValue != null && rawValue.isNotEmpty) {
        _hasScanned = true;
        unawaited(widget.controller.onQrScanned(rawValue));
        break;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.colors;

    return Scaffold(
      appBar: AppBar(title: const Text('Ler código QR')),
      body: ListenableBuilder(
        listenable: widget.controller,
        builder: (BuildContext context, _) {
          final PairingState state = widget.controller.state;

          if (state is PairingStateValidating) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        color: colors.primary.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(AppRadii.md),
                        border: Border.all(color: colors.primary),
                      ),
                      child: Center(
                        child: AppIcon(
                          AppIcons.shield,
                          size: AppIconSizes.lg,
                          color: colors.primary,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      'A validar ligação…',
                      style: context.textStyles.titleMedium,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    const SizedBox(
                      width: 180,
                      child: LinearProgressIndicator(),
                    ),
                  ],
                ),
              ),
            );
          }

          if (state is PairingStateFailed) {
            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: AppSpacing.maxContentWidth,
                ),
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: <Widget>[
                      Container(
                        width: 72,
                        height: 72,
                        decoration: BoxDecoration(
                          color: colors.danger.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(AppRadii.md),
                          border: Border.all(color: colors.danger),
                        ),
                        child: Center(
                          child: AppIcon(
                            AppIcons.error,
                            size: AppIconSizes.lg,
                            color: colors.danger,
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        'Não foi possível emparelhar',
                        style: context.textStyles.titleMedium,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        state.failure.userMessage,
                        style: context.textStyles.bodyMedium.copyWith(
                          color: colors.onSurfaceMuted,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: () {
                            _hasScanned = false;
                            widget.controller.startScanning();
                          },
                          icon: const AppIcon(
                            AppIcons.scan,
                            size: AppIconSizes.sm,
                          ),
                          label: const Text('Ler novamente'),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton(
                          onPressed: () => Navigator.of(context).maybePop(),
                          child: const Text('Voltar'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }

          return Stack(
            children: <Widget>[
              MobileScanner(
                controller: _scannerController,
                onDetect: _handleBarcode,
                errorBuilder: (BuildContext context, MobileScannerException error) {
                  return Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxWidth: AppSpacing.maxContentWidth,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: <Widget>[
                            Container(
                              width: 72,
                              height: 72,
                              decoration: BoxDecoration(
                                color: colors.warning.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(
                                  AppRadii.md,
                                ),
                                border: Border.all(color: colors.warning),
                              ),
                              child: Center(
                                child: AppIcon(
                                  AppIcons.camera,
                                  size: AppIconSizes.lg,
                                  color: colors.warning,
                                ),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.md),
                            Text(
                              'Sem acesso à câmara',
                              style: context.textStyles.titleMedium,
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              'A câmara é usada apenas para ler o código QR de emparelhamento local.',
                              style: context.textStyles.bodyMedium.copyWith(
                                color: colors.onSurfaceMuted,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: AppSpacing.lg),
                            SizedBox(
                              width: double.infinity,
                              child: OutlinedButton(
                                onPressed: () =>
                                    Navigator.of(context).maybePop(),
                                child: const Text('Voltar'),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
              Positioned.fill(
                child: IgnorePointer(
                  child: _ScannerOverlay(color: colors.primary),
                ),
              ),
              Positioned(
                bottom: AppSpacing.xl,
                left: AppSpacing.md,
                right: AppSpacing.md,
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: AppSpacing.sm,
                        ),
                        child: Row(
                          children: <Widget>[
                            AppIcon(
                              AppIcons.camera,
                              size: AppIconSizes.md,
                              color: colors.primary,
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: Text(
                                'Aponte para o código QR do dispositivo que está no modo Receber.',
                                style: context.textStyles.bodySmall.copyWith(
                                  color: colors.onSurface,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ScannerOverlay extends StatefulWidget {
  const _ScannerOverlay({required this.color});

  final Color color;

  @override
  State<_ScannerOverlay> createState() => _ScannerOverlayState();
}

class _ScannerOverlayState extends State<_ScannerOverlay>
    with SingleTickerProviderStateMixin {
  AnimationController? _controller;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final bool animate = AppMotion.shouldAnimateAmbient(context);
    if (animate && _controller == null) {
      _controller = AnimationController(
        vsync: this,
        duration: AppMotion.scanner,
      )..repeat(reverse: true);
    } else if (!animate && _controller != null) {
      _controller?.dispose();
      _controller = null;
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AnimationController? controller = _controller;
    if (controller == null) {
      return CustomPaint(
        painter: _ScannerCornersPainter(
          color: widget.color,
          laserProgress: 0.5,
        ),
      );
    }

    return AnimatedBuilder(
      animation: controller,
      builder: (BuildContext context, _) {
        return CustomPaint(
          painter: _ScannerCornersPainter(
            color: widget.color,
            laserProgress: Curves.easeInOut.transform(controller.value),
          ),
        );
      },
    );
  }
}

class _ScannerCornersPainter extends CustomPainter {
  const _ScannerCornersPainter({
    required this.color,
    required this.laserProgress,
  });

  final Color color;
  final double laserProgress;

  @override
  void paint(Canvas canvas, Size size) {
    const double boxSize = 248;
    const double r = 16;
    const double leg = 32;
    final Rect box = Rect.fromCenter(
      center: size.center(Offset.zero),
      width: boxSize,
      height: boxSize,
    );

    final Path scrimPath = Path()
      ..addRect(Offset.zero & size)
      ..addRRect(RRect.fromRectAndRadius(box, const Radius.circular(r)))
      ..fillType = PathFillType.evenOdd;
    canvas.drawPath(
      scrimPath,
      Paint()..color = Colors.black.withValues(alpha: 0.56),
    );

    final Paint paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;

    final double left = box.left;
    final double top = box.top;
    final double right = box.right;
    final double bottom = box.bottom;

    final Path path = Path()
      ..moveTo(left, top + leg)
      ..lineTo(left, top + r)
      ..quadraticBezierTo(left, top, left + r, top)
      ..lineTo(left + leg, top)
      ..moveTo(right - leg, top)
      ..lineTo(right - r, top)
      ..quadraticBezierTo(right, top, right, top + r)
      ..lineTo(right, top + leg)
      ..moveTo(right, bottom - leg)
      ..lineTo(right, bottom - r)
      ..quadraticBezierTo(right, bottom, right - r, bottom)
      ..lineTo(right - leg, bottom)
      ..moveTo(left + leg, bottom)
      ..lineTo(left + r, bottom)
      ..quadraticBezierTo(left, bottom, left, bottom - r)
      ..lineTo(left, bottom - leg);

    canvas.drawPath(path, paint);

    final double laserY = top + 20 + (boxSize - 40) * laserProgress;
    canvas.drawLine(
      Offset(left + 16, laserY),
      Offset(right - 16, laserY),
      Paint()
        ..color = color.withValues(alpha: 0.85)
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _ScannerCornersPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.laserProgress != laserProgress;
}
