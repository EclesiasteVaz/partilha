import 'dart:async';

import 'package:flutter/material.dart';
import 'package:partilha/core/di/di.dart';
import 'package:partilha/core/errors/failure.dart';
import 'package:partilha/core/routing/routing.dart';
import 'package:partilha/core/theme/theme.dart';
import 'package:partilha/features/discovery/domain/domain.dart';
import 'package:partilha/features/discovery/presentation/discovery_controller.dart';
import 'package:partilha/features/file_transfer/domain/domain.dart';
import 'package:partilha/features/file_transfer/presentation/presentation.dart';

/// Finds nearby Partilha receivers.
class DiscoveryScreen extends StatefulWidget {
  const DiscoveryScreen({required this.controller, super.key});

  final DiscoveryController controller;

  @override
  State<DiscoveryScreen> createState() => _DiscoveryScreenState();
}

class _DiscoveryScreenState extends State<DiscoveryScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(widget.controller.search());
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (BuildContext context, _) {
        final DiscoveryState state = widget.controller.state;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Enviar para'),
            actions: <Widget>[
              IconButton(
                tooltip: 'Ler código QR',
                icon: const AppIcon(AppIcons.scan, size: AppIconSizes.md),
                onPressed: () {
                  pushRoute(context, AppRoute.scanQr);
                },
              ),
            ],
          ),
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: AppSpacing.maxContentWidth,
                ),
                child: _Body(state: state, controller: widget.controller),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.state, required this.controller});

  final DiscoveryState state;
  final DiscoveryController controller;

  @override
  Widget build(BuildContext context) {
    return switch (state.status) {
      DiscoveryStatus.initial ||
      DiscoveryStatus.discovering => const _Scanning(),
      DiscoveryStatus.empty => _Empty(onScan: controller.search),
      DiscoveryStatus.error => _Error(
        error: state.error,
        onRetry: controller.search,
      ),
      DiscoveryStatus.stopped => _Stopped(onScan: controller.search),
      DiscoveryStatus.devicesFound => _DeviceList(
        devices: state.devices,
        onRefresh: controller.search,
        onDeviceSelected: (DiscoveredDevice device) {
          injectionContainer.resolve<TransferController>().setDestination(
            TransferDestination(
              deviceId: device.deviceId,
              deviceName: device.deviceName,
              address: device.address,
              port: device.port,
            ),
          );
          pushRoute(context, AppRoute.scanQr);
        },
      ),
    };
  }
}

class _Scanning extends StatelessWidget {
  const _Scanning();

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.colors;
    final double width = MediaQuery.sizeOf(context).width;

    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: AppSpacing.pageHorizontal(width),
        vertical: AppSpacing.md,
      ),
      child: Column(
        children: <Widget>[
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                SizedBox(
                  width: 180,
                  height: 180,
                  child: Stack(
                    alignment: Alignment.center,
                    children: <Widget>[
                      Container(
                        width: 180,
                        height: 180,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: colors.primary.withValues(alpha: 0.18),
                          ),
                        ),
                      ),
                      Container(
                        width: 128,
                        height: 128,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: colors.primary.withValues(alpha: 0.32),
                          ),
                        ),
                      ),
                      Container(
                        width: 78,
                        height: 78,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: colors.primary.withValues(alpha: 0.14),
                          border: Border.all(color: colors.primary),
                        ),
                        child: Center(
                          child: AppIcon(
                            AppIcons.radar,
                            size: AppIconSizes.lg,
                            color: colors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  'A procurar dispositivos…',
                  style: context.textStyles.titleLarge,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Abra o modo Receber no outro dispositivo, na mesma rede Wi-Fi.',
                  style: context.textStyles.bodyMedium.copyWith(
                    color: colors.onSurfaceMuted,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => pushRoute(context, AppRoute.scanQr),
              icon: const AppIcon(AppIcons.scan, size: AppIconSizes.sm),
              label: const Text('Ler código QR'),
            ),
          ),
        ],
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.onScan});

  final Future<void> Function() onScan;

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.colors;
    final double width = MediaQuery.sizeOf(context).width;

    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: AppSpacing.pageHorizontal(width),
        vertical: AppSpacing.md,
      ),
      child: Column(
        children: <Widget>[
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        color: colors.surfaceMuted,
                        borderRadius: BorderRadius.circular(AppRadii.md),
                        border: Border.all(color: colors.outline),
                      ),
                      child: Center(
                        child: AppIcon(
                          AppIcons.wifi,
                          size: AppIconSizes.lg,
                          color: colors.onSurfaceMuted,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      'Nenhum dispositivo encontrado',
                      style: context.textStyles.titleMedium,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Confirme dois pontos antes de tentar de novo:',
                      style: context.textStyles.bodySmall,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        child: Column(
                          children: <Widget>[
                            Row(
                              children: <Widget>[
                                AppIcon(
                                  AppIcons.completed,
                                  size: AppIconSizes.sm,
                                  color: colors.primary,
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                Expanded(
                                  child: Text(
                                    'Ambos os dispositivos no mesmo Wi-Fi',
                                    style: context.textStyles.bodyMedium,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Row(
                              children: <Widget>[
                                AppIcon(
                                  AppIcons.completed,
                                  size: AppIconSizes.sm,
                                  color: colors.primary,
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                Expanded(
                                  child: Text(
                                    'Ecrã «Receber» aberto no outro dispositivo',
                                    style: context.textStyles.bodyMedium,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: onScan,
              icon: const AppIcon(AppIcons.retry, size: AppIconSizes.sm),
              label: const Text('Procurar novamente'),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => pushRoute(context, AppRoute.scanQr),
              icon: const AppIcon(AppIcons.scan, size: AppIconSizes.sm),
              label: const Text('Ler código QR'),
            ),
          ),
        ],
      ),
    );
  }
}

class _Error extends StatelessWidget {
  const _Error({required this.error, required this.onRetry});

  final Failure? error;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.colors;
    final String message = error?.userMessage ?? 'A procura falhou.';
    final double width = MediaQuery.sizeOf(context).width;

    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: AppSpacing.pageHorizontal(width),
        vertical: AppSpacing.md,
      ),
      child: Column(
        children: <Widget>[
          Expanded(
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
                  'Não foi possível procurar',
                  style: context.textStyles.titleMedium,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  message,
                  style: context.textStyles.bodySmall,
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: onRetry,
              icon: const AppIcon(AppIcons.retry, size: AppIconSizes.sm),
              label: const Text('Tentar novamente'),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => pushRoute(context, AppRoute.scanQr),
              icon: const AppIcon(AppIcons.scan, size: AppIconSizes.sm),
              label: const Text('Ler código QR'),
            ),
          ),
        ],
      ),
    );
  }
}

class _Stopped extends StatelessWidget {
  const _Stopped({required this.onScan});

  final Future<void> Function() onScan;

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.colors;
    final double width = MediaQuery.sizeOf(context).width;

    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: AppSpacing.pageHorizontal(width),
        vertical: AppSpacing.md,
      ),
      child: Column(
        children: <Widget>[
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: colors.surfaceMuted,
                    borderRadius: BorderRadius.circular(AppRadii.md),
                    border: Border.all(color: colors.outline),
                  ),
                  child: Center(
                    child: AppIcon(
                      AppIcons.wifi,
                      size: AppIconSizes.lg,
                      color: colors.onSurfaceMuted,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Text('Procura parada', style: context.textStyles.titleMedium),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Inicie uma nova procura quando estiver pronto.',
                  style: context.textStyles.bodySmall,
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: onScan,
              icon: const AppIcon(AppIcons.retry, size: AppIconSizes.sm),
              label: const Text('Procurar novamente'),
            ),
          ),
        ],
      ),
    );
  }
}

class _DeviceList extends StatelessWidget {
  const _DeviceList({
    required this.devices,
    required this.onRefresh,
    this.onDeviceSelected,
  });

  final List<DiscoveredDevice> devices;
  final Future<void> Function() onRefresh;
  final void Function(DiscoveredDevice device)? onDeviceSelected;

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.colors;
    final double width = MediaQuery.sizeOf(context).width;
    final String countLabel = devices.length == 1
        ? '1 dispositivo próximo'
        : '${devices.length} dispositivos próximos';

    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: AppSpacing.pageHorizontal(width),
      ),
      child: Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    countLabel,
                    style: context.textStyles.bodyMedium.copyWith(
                      color: colors.onSurfaceMuted,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: onRefresh,
                  icon: const AppIcon(AppIcons.retry, size: AppIconSizes.sm),
                  label: const Text('Atualizar'),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              children: <Widget>[
                ...devices.map(
                  (DiscoveredDevice device) => Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: Card(
                      child: ListTile(
                        leading: Container(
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
                        title: Text(
                          device.deviceName,
                          style: context.textStyles.titleSmall,
                        ),
                        subtitle: Text(
                          'Pronto a receber',
                          style: context.textStyles.bodySmall,
                        ),
                        trailing: Icon(
                          Icons.chevron_right,
                          color: colors.onSurfaceMuted,
                        ),
                        onTap: () {
                          onDeviceSelected?.call(device);
                        },
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Row(
                      children: <Widget>[
                        AppIcon(
                          AppIcons.qrCode,
                          size: AppIconSizes.md,
                          color: colors.primary,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                'O próximo passo pede o código QR',
                                style: context.textStyles.titleSmall,
                              ),
                              const SizedBox(height: AppSpacing.xxs),
                              Text(
                                'Garante que envia para o dispositivo certo.',
                                style: context.textStyles.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => pushRoute(context, AppRoute.scanQr),
              icon: const AppIcon(AppIcons.scan, size: AppIconSizes.sm),
              label: const Text('Ler código QR'),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
      ),
    );
  }
}
