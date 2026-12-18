import 'dart:async';

import 'package:flutter/material.dart';
import 'package:partilha/core/errors/failure.dart';
import 'package:partilha/core/theme/theme.dart';
import 'package:partilha/features/file_transfer/domain/domain.dart';
import 'package:partilha/features/file_transfer/presentation/receiver_controller.dart';
import 'package:partilha/features/pairing/presentation/pairing_controller.dart';
import 'package:partilha/features/pairing/presentation/pairing_state.dart';
import 'package:qr_flutter/qr_flutter.dart';

/// Screen displayed by the receiver showing the pairing QR code and live
/// reception feedback.
class ShowQrScreen extends StatelessWidget {
  const ShowQrScreen({
    super.key,
    required this.controller,
    this.receiverController,
    this.onDismiss,
  });

  final PairingController controller;
  final ReceiverController? receiverController;
  final VoidCallback? onDismiss;

  Future<bool> _confirmCancel(BuildContext context) async {
    final bool? result = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('Cancelar receção?'),
          content: const Text(
            'Está a ser transferido um ficheiro. Sair agora cancela a transferência.',
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Continuar a receber'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Cancelar transferência'),
            ),
          ],
        );
      },
    );
    return result ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.colors;
    final Listenable listenable = receiverController != null
        ? Listenable.merge(<Listenable>[controller, receiverController!])
        : controller;

    return ListenableBuilder(
      listenable: listenable,
      builder: (BuildContext context, _) {
        final bool isReceiving = receiverController?.currentOffer != null;
        final PairingState state = controller.state;
        final Failure? receiverError = receiverController?.lastError;
        final double width = MediaQuery.sizeOf(context).width;

        return PopScope(
          canPop: !isReceiving,
          onPopInvokedWithResult: (bool didPop, Object? result) async {
            if (didPop) {
              onDismiss?.call();
              return;
            }
            if (isReceiving) {
              final bool shouldPop = await _confirmCancel(context);
              if (shouldPop && context.mounted) {
                onDismiss?.call();
                Navigator.of(context).pop();
              }
            }
          },
          child: Scaffold(
            appBar: AppBar(
              title: const Text('Receber'),
              leading: IconButton(
                tooltip: 'Voltar',
                icon: const AppIcon(AppIcons.back, size: AppIconSizes.md),
                onPressed: () async {
                  if (isReceiving) {
                    final bool shouldPop = await _confirmCancel(context);
                    if (shouldPop && context.mounted) {
                      onDismiss?.call();
                      Navigator.of(context).pop();
                    }
                  } else {
                    onDismiss?.call();
                    unawaited(Navigator.of(context).maybePop());
                  }
                },
              ),
              actions: <Widget>[
                if (state is PairingStateShowingQr)
                  Padding(
                    padding: const EdgeInsets.only(right: AppSpacing.md),
                    child: Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.sm,
                          vertical: AppSpacing.xxs + 2,
                        ),
                        decoration: BoxDecoration(
                          color: colors.surfaceMuted,
                          borderRadius: BorderRadius.circular(AppRadii.full),
                          border: Border.all(color: colors.outline),
                        ),
                        child: Text(
                          state.payload.deviceName,
                          style: context.textStyles.labelMedium,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            body: SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: AppSpacing.maxContentWidth,
                  ),
                  child: Builder(
                    builder: (BuildContext context) {
                      if (receiverError != null &&
                          state is! PairingStateShowingQr) {
                        return _ErrorState(
                          title: 'Não foi possível preparar a receção',
                          message: receiverError.userMessage,
                          onRetry: () {
                            controller.reset();
                            unawaited(receiverController?.startReceiving());
                          },
                        );
                      }

                      return switch (state) {
                        PairingStateInitial() ||
                        PairingStateGeneratingQr() => Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: <Widget>[
                              const CircularProgressIndicator(),
                              const SizedBox(height: AppSpacing.md),
                              Text(
                                'A preparar…',
                                style: context.textStyles.bodyMedium.copyWith(
                                  color: colors.onSurfaceMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        PairingStateShowingQr(
                          :final payload,
                          :final rawQrString,
                        ) =>
                          Column(
                            children: <Widget>[
                              Expanded(
                                child: SingleChildScrollView(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: AppSpacing.pageHorizontal(
                                      width,
                                    ),
                                    vertical: AppSpacing.md,
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: <Widget>[
                                      AnimatedSwitcher(
                                        duration: AppMotion.normal,
                                        switchInCurve: AppMotion.standardCurve,
                                        switchOutCurve: AppMotion.standardCurve,
                                        child: isReceiving
                                            ? _CollapsibleQrCard(
                                                key: const ValueKey<String>(
                                                  'qr_collapsed',
                                                ),
                                                deviceName: payload.deviceName,
                                                rawQrString: rawQrString,
                                              )
                                            : _ExpandedQrSection(
                                                key: const ValueKey<String>(
                                                  'qr_expanded',
                                                ),
                                                deviceName: payload.deviceName,
                                                rawQrString: rawQrString,
                                              ),
                                      ),
                                      if (receiverController !=
                                          null) ...<Widget>[
                                        const SizedBox(height: AppSpacing.lg),
                                        _ReceiverStatusSection(
                                          receiver: receiverController!,
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ),
                              Padding(
                                padding: EdgeInsets.fromLTRB(
                                  AppSpacing.pageHorizontal(width),
                                  AppSpacing.xs,
                                  AppSpacing.pageHorizontal(width),
                                  AppSpacing.md,
                                ),
                                child: SizedBox(
                                  width: double.infinity,
                                  child: isReceiving
                                      ? OutlinedButton.icon(
                                          style: OutlinedButton.styleFrom(
                                            foregroundColor: colors.danger,
                                            backgroundColor: colors.danger
                                                .withValues(alpha: 0.14),
                                            side: BorderSide(
                                              color: colors.danger,
                                            ),
                                          ),
                                          onPressed: () async {
                                            final bool shouldPop =
                                                await _confirmCancel(context);
                                            if (shouldPop && context.mounted) {
                                              onDismiss?.call();
                                              Navigator.of(context).pop();
                                            }
                                          },
                                          icon: AppIcon(
                                            AppIcons.cancel,
                                            size: AppIconSizes.sm,
                                            color: colors.danger,
                                          ),
                                          label: const Text('Cancelar receção'),
                                        )
                                      : OutlinedButton.icon(
                                          onPressed: () {
                                            onDismiss?.call();
                                            unawaited(
                                              Navigator.of(context).maybePop(),
                                            );
                                          },
                                          icon: const AppIcon(
                                            AppIcons.cancel,
                                            size: AppIconSizes.sm,
                                          ),
                                          label: const Text(
                                            'Deixar de receber',
                                          ),
                                        ),
                                ),
                              ),
                            ],
                          ),
                        PairingStateFailed(:final failure) => _ErrorState(
                          title: 'Não foi possível gerar o código QR',
                          message: failure.userMessage,
                          onRetry: controller.reset,
                        ),
                        _ => const SizedBox.shrink(),
                      };
                    },
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ExpandedQrSection extends StatelessWidget {
  const _ExpandedQrSection({
    required this.deviceName,
    required this.rawQrString,
    super.key,
  });

  final String deviceName;
  final String rawQrString;

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.colors;

    return Column(
      children: <Widget>[
        const StatusBadge(
          label: 'Visível na rede local',
          icon: AppIcons.radar,
          tone: StatusTone.accent,
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Mostre este código a quem vai enviar',
          style: context.textStyles.bodyMedium.copyWith(
            color: colors.onSurfaceMuted,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppSpacing.lg),
        Stack(
          alignment: Alignment.center,
          children: <Widget>[
            RadarPulse(
              size: 320,
              color: colors.secondary,
              child: const SizedBox.shrink(),
            ),
            Semantics(
              label: 'Código QR de emparelhamento para $deviceName',
              child: Card(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadii.lg),
                  side: BorderSide(color: colors.outline),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    children: <Widget>[
                      Container(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        decoration: BoxDecoration(
                          // High-contrast white quiet zone is required for optical QR scanners.
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(AppRadii.md),
                        ),
                        child: QrImageView(
                          data: rawQrString,
                          version: QrVersions.auto,
                          size: 208,
                          backgroundColor: Colors.white,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Text(deviceName, style: context.textStyles.titleMedium),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _CollapsibleQrCard extends StatefulWidget {
  const _CollapsibleQrCard({
    required this.deviceName,
    required this.rawQrString,
    super.key,
  });

  final String deviceName;
  final String rawQrString;

  @override
  State<_CollapsibleQrCard> createState() => _CollapsibleQrCardState();
}

class _CollapsibleQrCardState extends State<_CollapsibleQrCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.colors;

    return Card(
      child: Column(
        children: <Widget>[
          InkWell(
            borderRadius: BorderRadius.circular(AppRadii.md),
            onTap: () => setState(() => _expanded = !_expanded),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.sm),
              child: Row(
                children: <Widget>[
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.xxs),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(AppRadii.xs),
                    ),
                    child: QrImageView(
                      data: widget.rawQrString,
                      version: QrVersions.auto,
                      size: 36,
                      padding: EdgeInsets.zero,
                      backgroundColor: Colors.white,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'Código QR · ${widget.deviceName}',
                          style: context.textStyles.titleSmall,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          _expanded
                              ? 'Toque para recolher o código'
                              : 'Toque para expandir o código',
                          style: context.textStyles.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    _expanded
                        ? Icons.keyboard_arrow_up
                        : Icons.keyboard_arrow_down,
                    color: colors.onSurfaceMuted,
                  ),
                ],
              ),
            ),
          ),
          AnimatedSize(
            duration: AppMotion.normal,
            curve: AppMotion.standardCurve,
            child: _expanded
                ? Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.md,
                      0,
                      AppSpacing.md,
                      AppSpacing.md,
                    ),
                    child: Container(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(AppRadii.md),
                      ),
                      child: QrImageView(
                        data: widget.rawQrString,
                        version: QrVersions.auto,
                        size: 200,
                        backgroundColor: Colors.white,
                      ),
                    ),
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }
}

class _ReceiverStatusSection extends StatelessWidget {
  const _ReceiverStatusSection({required this.receiver});

  final ReceiverController receiver;

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.colors;
    final TransferOffer? activeOffer = receiver.currentOffer;
    final List<SelectedFile> receivedFiles = receiver.receivedFiles;
    final Failure? lastError = receiver.lastError;

    if (activeOffer == null && receivedFiles.isEmpty && lastError == null) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: colors.secondary.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(AppRadii.sm),
                    ),
                    child: Center(
                      child: AppIcon(
                        AppIcons.queued,
                        size: AppIconSizes.md,
                        color: colors.secondary,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'À espera de ficheiros…',
                          style: context.textStyles.titleSmall,
                        ),
                        const SizedBox(height: AppSpacing.xxs),
                        Text(
                          'Mantenha este ecrã aberto até concluir.',
                          style: context.textStyles.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: AppSpacing.xs,
                ),
                decoration: BoxDecoration(
                  color: colors.surface,
                  borderRadius: BorderRadius.circular(AppRadii.xs),
                ),
                child: Text(
                  'Destino: pasta Transferências · Ligação por Wi-Fi',
                  style: context.textStyles.bodySmall,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (lastError != null) ...<Widget>[
          Container(
            padding: const EdgeInsets.all(AppSpacing.sm),
            decoration: BoxDecoration(
              color: colors.danger.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(AppRadii.md),
              border: Border.all(color: colors.danger),
            ),
            child: Row(
              children: <Widget>[
                AppIcon(AppIcons.error, color: colors.danger, size: 20),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    lastError.userMessage,
                    style: context.textStyles.bodySmall.copyWith(
                      color: colors.danger,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
        if (activeOffer != null) ...<Widget>[
          _ActiveIncomingCard(
            offer: activeOffer,
            receivedBytes: receiver.currentReceivedBytes,
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        if (receivedFiles.isNotEmpty) ...<Widget>[
          Text(
            'Recebidos agora (${receivedFiles.length})',
            style: context.textStyles.titleMedium,
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            'Guardados na pasta Transferências',
            style: context.textStyles.bodySmall,
          ),
          const SizedBox(height: AppSpacing.sm),
          ...receivedFiles.map(
            (SelectedFile file) => Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.xs),
              child: Card(
                child: ListTile(
                  onTap: () async {
                    final ScaffoldMessengerState? messenger =
                        ScaffoldMessenger.maybeOf(context);
                    final bool opened = await receiver.openReceivedFile(file);
                    if (!opened && messenger != null) {
                      messenger.showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Não foi possível abrir este ficheiro neste dispositivo.',
                          ),
                        ),
                      );
                    }
                  },
                  leading: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: colors.success.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(AppRadii.sm),
                    ),
                    child: Center(
                      child: AppIcon(
                        AppIcons.completed,
                        color: colors.success,
                        size: AppIconSizes.md,
                      ),
                    ),
                  ),
                  title: Text(
                    file.name,
                    overflow: TextOverflow.ellipsis,
                    style: context.textStyles.titleSmall,
                  ),
                  subtitle: Text(
                    _formatBytes(file.sizeInBytes),
                    style: context.textStyles.bodySmall,
                  ),
                  trailing: AppIcon(
                    AppIcons.openExternal,
                    size: AppIconSizes.sm,
                    color: colors.onSurfaceMuted,
                  ),
                ),
              ),
            ),
          ),
        ],
        if (activeOffer != null) ...<Widget>[
          const SizedBox(height: AppSpacing.sm),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            decoration: BoxDecoration(
              color: colors.surfaceMuted,
              borderRadius: BorderRadius.circular(AppRadii.sm),
            ),
            child: Row(
              children: <Widget>[
                AppIcon(
                  AppIcons.warning,
                  size: AppIconSizes.sm,
                  color: colors.onSurfaceMuted,
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    'Sair agora cancela a receção em curso',
                    style: context.textStyles.bodySmall,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _ActiveIncomingCard extends StatelessWidget {
  const _ActiveIncomingCard({required this.offer, required this.receivedBytes});

  final TransferOffer offer;
  final int receivedBytes;

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.colors;
    final int? total = offer.sizeInBytes;
    final double? fraction = (total != null && total > 0)
        ? (receivedBytes / total).clamp(0.0, 1.0)
        : null;
    final String progressLabel = total != null && total > 0
        ? '${_formatBytes(receivedBytes)} / ${_formatBytes(total)} (${(fraction! * 100).round()}%)'
        : _formatBytes(receivedBytes);

    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.md),
        side: BorderSide(color: colors.primary),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const StatusBadge(
              label: 'A receber',
              icon: AppIcons.receive,
              tone: StatusTone.info,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              offer.name,
              style: context.textStyles.titleMedium,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: AppSpacing.xxs),
            Text(
              'Destino: Transferências/${offer.name}',
              style: context.textStyles.bodySmall,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: AppSpacing.sm),
            AnimatedProgressBar(value: fraction, minHeight: 8),
            const SizedBox(height: AppSpacing.xs),
            Text(
              progressLabel,
              style: context.textStyles.mono.copyWith(
                color: colors.onSurfaceMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({
    required this.title,
    required this.message,
    required this.onRetry,
  });

  final String title;
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.colors;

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
              title,
              style: context.textStyles.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              message,
              style: context.textStyles.bodyMedium.copyWith(
                color: colors.onSurfaceMuted,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.lg),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const AppIcon(AppIcons.retry, size: AppIconSizes.sm),
              label: const Text('Tentar novamente'),
            ),
          ],
        ),
      ),
    );
  }
}

String _formatBytes(int? bytes) {
  if (bytes == null) return 'Tamanho desconhecido';
  if (bytes < 1024) return '$bytes B';
  final double kilobytes = bytes / 1024;
  if (kilobytes < 1024) return '${kilobytes.toStringAsFixed(1)} KB';
  final double megabytes = kilobytes / 1024;
  if (megabytes < 1024) return '${megabytes.toStringAsFixed(1)} MB';
  return '${(megabytes / 1024).toStringAsFixed(2)} GB';
}
