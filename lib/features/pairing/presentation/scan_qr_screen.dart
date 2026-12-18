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
              IgnorePointer(
                child: Center(
                  child: CustomPaint(
                    size: const Size.square(248),
                    painter: _ScannerCornersPainter(color: colors.primary),
                  ),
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

class _ScannerCornersPainter extends CustomPainter {
  const _ScannerCornersPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;

    const double leg = 32;
    const double r = 16;

    final Path path = Path()
      // Top-left
      ..moveTo(0, leg)
      ..lineTo(0, r)
      ..quadraticBezierTo(0, 0, r, 0)
      ..lineTo(leg, 0)
      // Top-right
      ..moveTo(size.width - leg, 0)
      ..lineTo(size.width - r, 0)
      ..quadraticBezierTo(size.width, 0, size.width, r)
      ..lineTo(size.width, leg)
      // Bottom-right
      ..moveTo(size.width, size.height - leg)
      ..lineTo(size.width, size.height - r)
      ..quadraticBezierTo(size.width, size.height, size.width - r, size.height)
      ..lineTo(size.width - leg, size.height)
      // Bottom-left
      ..moveTo(leg, size.height)
      ..lineTo(r, size.height)
      ..quadraticBezierTo(0, size.height, 0, size.height - r)
      ..lineTo(0, size.height - leg);

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _ScannerCornersPainter oldDelegate) =>
      oldDelegate.color != color;
}
