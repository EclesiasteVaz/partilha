import 'dart:async';

import 'package:flutter/material.dart';
import 'package:partilha/core/errors/failure.dart';
import 'package:partilha/core/routing/routing.dart';
import 'package:partilha/core/theme/theme.dart';
import 'package:partilha/features/file_transfer/domain/domain.dart';
import 'package:partilha/features/file_transfer/presentation/transfer_controller.dart';

/// Confirms the destination, collects files, tracks active transfers and
/// shows the session outcome.
class TransferScreen extends StatelessWidget {
  const TransferScreen({required this.controller, super.key});

  final TransferController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (BuildContext context, _) {
        final TransferState state = controller.state;

        return Scaffold(
          appBar: AppBar(title: const Text('Preparar envio')),
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: AppSpacing.maxContentWidth,
                ),
                child: _Body(controller: controller, state: state),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.controller, required this.state});

  final TransferController controller;
  final TransferState state;

  Future<void> _handleDisconnect(BuildContext context) async {
    final bool hasActive = controller.queueItems.any(
      (TransferItem item) => !item.status.isTerminal,
    );
    if (hasActive) {
      final bool? confirm = await showDialog<bool>(
        context: context,
        builder: (BuildContext dialogContext) {
          return AlertDialog(
            title: const Text('Desligar do dispositivo?'),
            content: const Text(
              'Está a decorrer uma transferência. Desligar cancela as transferências em curso.',
            ),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: const Text('Manter ligado'),
              ),
              FilledButton(
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: const Text('Desligar'),
              ),
            ],
          );
        },
      );
      if (confirm != true) return;
    }
    await controller.disconnect();
  }

  @override
  Widget build(BuildContext context) {
    final List<TransferItem> queueItems = controller.queueItems;
    final bool showingResult =
        queueItems.isNotEmpty &&
        state.files.isEmpty &&
        queueItems.every((TransferItem item) => item.status.isTerminal);
    final bool showingInProgress =
        queueItems.isNotEmpty &&
        state.files.isEmpty &&
        queueItems.any((TransferItem item) => !item.status.isTerminal);

    final Widget view = showingResult
        ? _ResultView(
            key: const ValueKey<String>('result'),
            controller: controller,
            items: queueItems,
          )
        : showingInProgress
        ? _InProgressView(
            key: const ValueKey<String>('in_progress'),
            controller: controller,
            destination: state.destination,
            items: queueItems,
            error: state.error,
            onDisconnect: state.destination == null
                ? null
                : () => _handleDisconnect(context),
          )
        : _SetupView(
            key: const ValueKey<String>('setup'),
            controller: controller,
            state: state,
            onDisconnect: () => _handleDisconnect(context),
          );

    return AnimatedSwitcher(
      duration: AppMotion.normal,
      switchInCurve: AppMotion.standardCurve,
      switchOutCurve: AppMotion.standardCurve,
      child: view,
    );
  }
}

class _SetupView extends StatelessWidget {
  const _SetupView({
    required this.controller,
    required this.state,
    required this.onDisconnect,
    super.key,
  });

  final TransferController controller;
  final TransferState state;
  final VoidCallback onDisconnect;

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.colors;
    final TransferDestination? destination = state.destination;
    final List<TransferItem> queueItems = controller.queueItems;
    final double width = MediaQuery.sizeOf(context).width;
    final int fileCount = state.files.length;
    final String sendLabel = fileCount == 1
        ? 'Enviar 1 ficheiro'
        : 'Enviar $fileCount ficheiros';

    return Column(
      children: <Widget>[
        Expanded(
          child: ListView(
            padding: EdgeInsets.symmetric(
              horizontal: AppSpacing.pageHorizontal(width),
              vertical: AppSpacing.md,
            ),
            children: <Widget>[
              Text(
                'DESTINO',
                style: context.textStyles.labelMedium.copyWith(
                  letterSpacing: 0.8,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              if (destination != null)
                _DestinationCard(
                  destination: destination,
                  onDisconnect: onDisconnect,
                )
              else
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'Nenhum dispositivo selecionado. Volte atrás e escolha um.',
                          style: context.textStyles.bodyMedium,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        OutlinedButton.icon(
                          onPressed: () => Navigator.of(context).maybePop(),
                          icon: const AppIcon(
                            AppIcons.back,
                            size: AppIconSizes.sm,
                          ),
                          label: const Text('Escolher outro dispositivo'),
                        ),
                      ],
                    ),
                  ),
                ),
              if (destination != null && destination.token == null) ...<Widget>[
                const SizedBox(height: AppSpacing.sm),
                Card(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadii.md),
                    side: BorderSide(color: colors.warning),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            AppIcon(
                              AppIcons.qrCode,
                              size: AppIconSizes.md,
                              color: colors.warning,
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: Text(
                                'Emparelhe com este dispositivo para ativar o envio.',
                                style: context.textStyles.bodySmall.copyWith(
                                  color: colors.onSurface,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        OutlinedButton.icon(
                          onPressed: () => pushRoute(context, AppRoute.scanQr),
                          icon: const AppIcon(
                            AppIcons.scan,
                            size: AppIconSizes.sm,
                          ),
                          label: const Text('Ler código QR para emparelhar'),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.lg),
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      'Ficheiros ($fileCount)',
                      style: context.textStyles.titleMedium,
                    ),
                  ),
                  if (state.files.isNotEmpty)
                    Text(
                      _formatTotal(controller.totalBytes),
                      style: context.textStyles.mono.copyWith(
                        color: colors.primary,
                      ),
                      semanticsLabel: controller.totalBytes == null
                          ? 'Total desconhecido'
                          : '${controller.totalBytes} bytes selecionados',
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              if (state.error != null) ...<Widget>[
                _ErrorBanner(error: state.error!),
                const SizedBox(height: AppSpacing.sm),
              ],
              if (state.files.isEmpty)
                _EmptySelection(
                  isOpen: state.status == TransferSetupStatus.selectingFiles,
                )
              else
                ...state.files.map(
                  (SelectedFile file) => Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                    child: _FileItemCard(
                      file: file,
                      onRemove: controller.removeFile,
                    ),
                  ),
                ),
              const SizedBox(height: AppSpacing.sm),
              DashedBorderBox(
                color: colors.outlineStrong,
                radius: AppRadii.sm,
                child: InkWell(
                  borderRadius: BorderRadius.circular(AppRadii.sm),
                  onTap: controller.pickFiles,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minHeight: AppSizes.minTouchTarget,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: AppSpacing.sm,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: <Widget>[
                          AppIcon(
                            AppIcons.add,
                            size: AppIconSizes.md,
                            color: colors.primary,
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Text(
                            state.files.isEmpty && queueItems.isEmpty
                                ? 'Adicionar ficheiros'
                                : 'Adicionar mais ficheiros',
                            style: context.textStyles.labelLarge.copyWith(
                              color: colors.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              if (queueItems.isNotEmpty) ...<Widget>[
                const SizedBox(height: AppSpacing.lg),
                Text(
                  'Fila (${queueItems.length})',
                  style: context.textStyles.titleMedium,
                ),
                const SizedBox(height: AppSpacing.xs),
                ...queueItems.map(
                  (TransferItem item) => Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                    child: _QueueItemCard(
                      item: item,
                      onCancel: controller.cancelTransfer,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        if (state.files.isNotEmpty)
          Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(
              horizontal: AppSpacing.pageHorizontal(width),
              vertical: AppSpacing.md,
            ),
            decoration: BoxDecoration(
              color: colors.surfaceMuted,
              border: Border(top: BorderSide(color: colors.outline)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Text(
                  'O espaço livre no destino é verificado antes de iniciar',
                  style: context.textStyles.bodySmall,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.sm),
                FilledButton.icon(
                  onPressed:
                      (state.status == TransferSetupStatus.ready &&
                          destination != null &&
                          destination.token != null)
                      ? controller.sendTransfers
                      : null,
                  icon: const AppIcon(AppIcons.send, size: AppIconSizes.md),
                  label: Text(sendLabel),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _InProgressView extends StatelessWidget {
  const _InProgressView({
    required this.controller,
    required this.destination,
    required this.items,
    required this.error,
    this.onDisconnect,
    super.key,
  });

  final TransferController controller;
  final TransferDestination? destination;
  final List<TransferItem> items;
  final Failure? error;
  final VoidCallback? onDisconnect;

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.colors;
    final double width = MediaQuery.sizeOf(context).width;
    final int completedCount = items
        .where((TransferItem item) => item.status == TransferStatus.completed)
        .length;

    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: AppSpacing.pageHorizontal(width),
        vertical: AppSpacing.md,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Row(
                children: <Widget>[
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: colors.primary.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(AppRadii.sm),
                    ),
                    child: Center(
                      child: AppIcon(
                        AppIcons.device,
                        size: AppIconSizes.md,
                        color: colors.primary,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'Para ${destination?.deviceName ?? 'dispositivo'} · $completedCount de ${items.length} concluídos',
                          style: context.textStyles.titleSmall,
                        ),
                        const SizedBox(height: AppSpacing.xxs),
                        Text(
                          'A transferir por rede local',
                          style: context.textStyles.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  if (onDisconnect != null)
                    IconButton(
                      onPressed: onDisconnect,
                      icon: const AppIcon(
                        AppIcons.cancel,
                        size: AppIconSizes.md,
                      ),
                      tooltip: 'Desligar',
                    ),
                ],
              ),
            ),
          ),
          if (error != null) ...<Widget>[
            const SizedBox(height: AppSpacing.sm),
            _ErrorBanner(error: error!),
          ],
          const SizedBox(height: AppSpacing.md),
          Expanded(
            child: ListView.separated(
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.xs),
              itemBuilder: (BuildContext context, int index) {
                return _QueueItemCard(
                  item: items[index],
                  onCancel: controller.cancelTransfer,
                );
              },
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          OutlinedButton.icon(
            onPressed: controller.pickFiles,
            icon: const AppIcon(AppIcons.add, size: AppIconSizes.md),
            label: const Text('Adicionar mais ficheiros'),
          ),
          const SizedBox(height: AppSpacing.sm),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: colors.danger,
              backgroundColor: colors.danger.withValues(alpha: 0.14),
              side: BorderSide(color: colors.danger),
            ),
            onPressed: () {
              for (final TransferItem item in items) {
                if (!item.status.isTerminal) {
                  controller.cancelTransfer(item.transferId);
                }
              }
            },
            icon: AppIcon(
              AppIcons.cancel,
              size: AppIconSizes.sm,
              color: colors.danger,
            ),
            label: const Text('Cancelar transferências'),
          ),
        ],
      ),
    );
  }
}

class _ResultView extends StatelessWidget {
  const _ResultView({required this.controller, required this.items, super.key});

  final TransferController controller;
  final List<TransferItem> items;

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.colors;
    final double width = MediaQuery.sizeOf(context).width;
    final List<TransferItem> delivered = items
        .where((TransferItem item) => item.status == TransferStatus.completed)
        .toList();
    final List<TransferItem> notDelivered = items
        .where((TransferItem item) => item.status != TransferStatus.completed)
        .toList();
    final bool allSucceeded = notDelivered.isEmpty;

    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: AppSpacing.pageHorizontal(width),
        vertical: AppSpacing.md,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Expanded(
            child: ListView(
              children: <Widget>[
                const SizedBox(height: AppSpacing.md),
                Center(
                  child: TweenAnimationBuilder<double>(
                    tween: Tween<double>(begin: 0.85, end: 1),
                    duration: AppMotion.entrance,
                    curve: Curves.easeOutBack,
                    builder:
                        (BuildContext context, double scale, Widget? child) {
                          return Transform.scale(scale: scale, child: child);
                        },
                    child: Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        color: (allSucceeded ? colors.success : colors.warning)
                            .withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(AppRadii.lg),
                        border: Border.all(
                          color: allSucceeded ? colors.success : colors.warning,
                        ),
                      ),
                      child: Center(
                        child: AppIcon(
                          allSucceeded ? AppIcons.completed : AppIcons.warning,
                          size: AppIconSizes.xl,
                          color: allSucceeded ? colors.success : colors.warning,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  allSucceeded
                      ? 'Tudo enviado!'
                      : '${delivered.length} de ${items.length} enviados',
                  style: context.textStyles.displaySmall,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  allSucceeded
                      ? 'Todos os ficheiros foram entregues.'
                      : 'Alguns ficheiros não puderam ser enviados.',
                  style: context.textStyles.bodyMedium.copyWith(
                    color: colors.onSurfaceMuted,
                  ),
                  textAlign: TextAlign.center,
                ),
                if (notDelivered.isNotEmpty) ...<Widget>[
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    'Não enviado (${notDelivered.length})',
                    style: context.textStyles.labelMedium.copyWith(
                      color: colors.danger,
                      letterSpacing: 0.8,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  ...notDelivered.map(
                    (TransferItem item) => Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                      child: Card(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppRadii.md),
                          side: BorderSide(color: colors.danger),
                        ),
                        child: ListTile(
                          leading: AppIcon(
                            item.status == TransferStatus.cancelled
                                ? AppIcons.cancel
                                : AppIcons.error,
                            color: colors.danger,
                          ),
                          title: Text(
                            item.fileName,
                            style: context.textStyles.titleSmall,
                          ),
                          subtitle: Text(
                            item.failure?.userMessage ??
                                'Transferência cancelada.',
                            style: context.textStyles.bodySmall.copyWith(
                              color: colors.danger,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
                if (delivered.isNotEmpty) ...<Widget>[
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    'Entregues (${delivered.length})',
                    style: context.textStyles.labelMedium.copyWith(
                      color: colors.success,
                      letterSpacing: 0.8,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  ...delivered.map(
                    (TransferItem item) => Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                      child: Card(
                        child: ListTile(
                          leading: AppIcon(
                            AppIcons.completed,
                            color: colors.success,
                          ),
                          title: Text(
                            item.fileName,
                            style: context.textStyles.titleSmall,
                          ),
                          trailing: Text(
                            _formatBytes(item.totalBytes),
                            style: context.textStyles.mono.copyWith(
                              color: colors.onSurfaceMuted,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          FilledButton.icon(
            onPressed: () {
              controller.clearCompleted();
              unawaited(controller.pickFiles());
            },
            icon: const AppIcon(AppIcons.add, size: AppIconSizes.md),
            label: const Text('Enviar mais ficheiros'),
          ),
          const SizedBox(height: AppSpacing.sm),
          OutlinedButton(
            onPressed: controller.clearCompleted,
            child: const Text('Concluir'),
          ),
        ],
      ),
    );
  }
}

class _DestinationCard extends StatelessWidget {
  const _DestinationCard({required this.destination, this.onDisconnect});

  final TransferDestination destination;
  final VoidCallback? onDisconnect;

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.colors;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          children: <Widget>[
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: BorderRadius.circular(AppRadii.sm),
              ),
              child: Center(
                child: AppIcon(
                  AppIcons.device,
                  size: AppIconSizes.md,
                  color: colors.primary,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    destination.deviceName,
                    style: context.textStyles.titleSmall,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  if (destination.token != null)
                    const StatusBadge(
                      label: 'Emparelhado',
                      icon: AppIcons.shield,
                      tone: StatusTone.success,
                    )
                  else
                    Text(
                      'Por emparelhar',
                      style: context.textStyles.bodySmall.copyWith(
                        color: colors.warning,
                      ),
                    ),
                ],
              ),
            ),
            if (onDisconnect != null)
              IconButton(
                onPressed: onDisconnect,
                icon: const AppIcon(AppIcons.cancel, size: AppIconSizes.md),
                tooltip: 'Desligar',
              ),
          ],
        ),
      ),
    );
  }
}

class _FileItemCard extends StatelessWidget {
  const _FileItemCard({required this.file, required this.onRemove});

  final SelectedFile file;
  final void Function(SelectedFile file) onRemove;

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.colors;

    return Card(
      child: ListTile(
        leading: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(AppRadii.sm),
          ),
          child: Center(
            child: AppIcon(
              AppIcons.forFileName(file.name),
              size: AppIconSizes.md,
              color: colors.primary,
            ),
          ),
        ),
        title: Text(file.name, style: context.textStyles.titleSmall),
        subtitle: Text(
          _formatBytes(file.sizeInBytes),
          style: context.textStyles.bodySmall,
        ),
        trailing: IconButton(
          onPressed: () => onRemove(file),
          icon: const AppIcon(AppIcons.remove, size: AppIconSizes.md),
          tooltip: 'Remover ${file.name}',
        ),
      ),
    );
  }
}

class _EmptySelection extends StatelessWidget {
  const _EmptySelection({required this.isOpen});

  final bool isOpen;

  @override
  Widget build(BuildContext context) {
    if (isOpen) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: AppSpacing.xl),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Center(
          child: Text(
            'Ainda não escolheu ficheiros.',
            style: context.textStyles.bodyMedium.copyWith(
              color: context.colors.onSurfaceMuted,
            ),
          ),
        ),
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.error});

  final Failure error;

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.colors;

    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(AppSpacing.sm),
        decoration: BoxDecoration(
          color: colors.danger.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(AppRadii.sm),
          border: Border.all(color: colors.danger),
        ),
        child: Row(
          children: <Widget>[
            AppIcon(
              AppIcons.error,
              size: AppIconSizes.md,
              color: colors.danger,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                error.userMessage,
                style: context.textStyles.bodySmall.copyWith(
                  color: colors.danger,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QueueItemCard extends StatelessWidget {
  const _QueueItemCard({required this.item, required this.onCancel});

  final TransferItem item;
  final void Function(String id) onCancel;

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.colors;
    final double? progress = item.fraction;
    final String speedText = item.speedBytesPerSecond != null
        ? '${_formatBytes(item.speedBytesPerSecond)}/s'
        : '';

    return Card(
      shape: item.status == TransferStatus.transferring
          ? RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadii.md),
              side: BorderSide(color: colors.primary),
            )
          : null,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                AppIcon(
                  AppIcons.forFileName(item.fileName),
                  size: AppIconSizes.md,
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    item.fileName,
                    style: context.textStyles.titleSmall,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                _QueueStatusBadge(status: item.status),
                if (!item.status.isTerminal)
                  IconButton(
                    onPressed: () => onCancel(item.transferId),
                    icon: const AppIcon(AppIcons.cancel, size: AppIconSizes.sm),
                    tooltip: 'Cancelar transferência',
                  ),
              ],
            ),
            if (!item.status.isTerminal) ...<Widget>[
              const SizedBox(height: AppSpacing.sm),
              AnimatedProgressBar(value: progress, minHeight: 6),
              const SizedBox(height: AppSpacing.xs),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Text(
                    '${_formatBytes(item.bytesTransferred)} / ${_formatBytes(item.totalBytes)}',
                    style: context.textStyles.mono.copyWith(
                      color: colors.onSurfaceMuted,
                    ),
                  ),
                  if (speedText.isNotEmpty)
                    Text(
                      speedText,
                      style: context.textStyles.mono.copyWith(
                        color: colors.primary,
                      ),
                    ),
                ],
              ),
            ],
            if (item.failure != null)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.xs),
                child: Text(
                  item.failure!.userMessage,
                  style: context.textStyles.bodySmall.copyWith(
                    color: colors.danger,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _QueueStatusBadge extends StatelessWidget {
  const _QueueStatusBadge({required this.status});

  final TransferStatus status;

  @override
  Widget build(BuildContext context) {
    final ({String label, IconData icon, StatusTone tone}) spec =
        switch (status) {
          TransferStatus.created => (
            label: 'Criado',
            icon: AppIcons.queued,
            tone: StatusTone.neutral,
          ),
          TransferStatus.validating => (
            label: 'A validar',
            icon: AppIcons.shield,
            tone: StatusTone.neutral,
          ),
          TransferStatus.queued => (
            label: 'Em fila',
            icon: AppIcons.queued,
            tone: StatusTone.neutral,
          ),
          TransferStatus.starting => (
            label: 'A iniciar',
            icon: AppIcons.send,
            tone: StatusTone.info,
          ),
          TransferStatus.transferring => (
            label: 'A transferir',
            icon: AppIcons.send,
            tone: StatusTone.info,
          ),
          TransferStatus.retrying => (
            label: 'A tentar novamente',
            icon: AppIcons.retry,
            tone: StatusTone.warning,
          ),
          TransferStatus.completed => (
            label: 'Concluído',
            icon: AppIcons.completed,
            tone: StatusTone.success,
          ),
          TransferStatus.failed => (
            label: 'Falhou',
            icon: AppIcons.error,
            tone: StatusTone.danger,
          ),
          TransferStatus.cancelled => (
            label: 'Cancelado',
            icon: AppIcons.cancel,
            tone: StatusTone.neutral,
          ),
        };

    return StatusBadge(label: spec.label, icon: spec.icon, tone: spec.tone);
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

String _formatTotal(int? bytes) =>
    bytes == null ? 'Total desconhecido' : _formatBytes(bytes);
