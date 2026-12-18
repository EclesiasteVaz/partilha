import 'dart:async';

import 'package:flutter/material.dart';
import 'package:partilha/core/di/di.dart';
import 'package:partilha/core/routing/routing.dart';
import 'package:partilha/core/theme/theme.dart';
import 'package:partilha/features/file_transfer/presentation/presentation.dart';
import 'package:partilha/features/settings/domain/domain.dart';
import 'package:partilha/features/settings/presentation/settings_controller.dart';

/// Task-oriented entry screen for Partilha.
///
/// Surfaces the two primary user intents (**Enviar** and **Receber**) while
/// keeping device identity visible and editable through Settings.
class HomeScreen extends StatefulWidget {
  const HomeScreen({required this.settingsController, super.key});

  final SettingsController settingsController;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(widget.settingsController.load());
    });
  }

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.colors;
    final double width = MediaQuery.sizeOf(context).width;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppSpacing.maxContentWidth,
            ),
            child: SingleChildScrollView(
              padding: EdgeInsets.symmetric(
                horizontal: AppSpacing.pageHorizontal(width),
                vertical: AppSpacing.md,
              ),
              child: ListenableBuilder(
                listenable: widget.settingsController,
                builder: (BuildContext context, _) {
                  final String? draft =
                      widget.settingsController.state.draftName;
                  final String deviceName =
                      (draft != null && draft.trim().isNotEmpty)
                      ? draft.trim()
                      : DeviceName.fallback.value;

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Flexible(
                            child: Semantics(
                              button: true,
                              label:
                                  'Dispositivo $deviceName. Alterar nome nas definições.',
                              child: InkWell(
                                borderRadius: BorderRadius.circular(
                                  AppRadii.full,
                                ),
                                onTap: () =>
                                    pushRoute(context, AppRoute.settings),
                                child: Container(
                                  constraints: const BoxConstraints(
                                    minHeight: 40,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: AppSpacing.sm,
                                    vertical: AppSpacing.xs,
                                  ),
                                  decoration: BoxDecoration(
                                    color: colors.surfaceMuted,
                                    borderRadius: BorderRadius.circular(
                                      AppRadii.full,
                                    ),
                                    border: Border.all(color: colors.outline),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: <Widget>[
                                      AppIcon(
                                        AppIcons.device,
                                        size: AppIconSizes.sm,
                                        color: colors.primary,
                                      ),
                                      const SizedBox(width: AppSpacing.xs),
                                      Flexible(
                                        child: Text(
                                          deviceName,
                                          style: context.textStyles.labelLarge,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          DecoratedBox(
                            decoration: BoxDecoration(
                              color: colors.surfaceMuted,
                              shape: BoxShape.circle,
                              border: Border.all(color: colors.outline),
                            ),
                            child: IconButton(
                              tooltip: 'Definições',
                              onPressed: () =>
                                  pushRoute(context, AppRoute.settings),
                              icon: const AppIcon(
                                AppIcons.settings,
                                size: AppIconSizes.md,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      Text('Partilha', style: context.textStyles.displayLarge),
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        'Envie ou receba ficheiros na rede local.',
                        style: context.textStyles.bodyLarge.copyWith(
                          color: colors.onSurfaceMuted,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      FadeSlideEntrance(
                        child: _ActionHeroCard(
                          title: 'Enviar',
                          subtitle: 'Procurar dispositivos ou ler código QR',
                          pillLabel: 'Escolher ficheiros',
                          icon: AppIcons.send,
                          accent: colors.primary,
                          onAccent: colors.onPrimary,
                          onTap: () => pushRoute(context, AppRoute.send),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      FadeSlideEntrance(
                        offsetY: 18,
                        child: _ActionHeroCard(
                          title: 'Receber',
                          subtitle: 'Ficar visível e mostrar código QR',
                          pillLabel: 'Guardar em Transferências',
                          icon: AppIcons.receive,
                          accent: colors.secondary,
                          onAccent: colors.onSecondary,
                          onTap: () {
                            unawaited(
                              injectionContainer
                                  .resolve<ReceiverController>()
                                  .startReceiving(),
                            );
                            pushRoute(context, AppRoute.showQr);
                          },
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: AppSpacing.sm,
                        ),
                        decoration: BoxDecoration(
                          color: colors.surfaceMuted,
                          borderRadius: BorderRadius.circular(AppRadii.md),
                          border: Border.all(color: colors.outline),
                        ),
                        child: Row(
                          children: <Widget>[
                            AppIcon(
                              AppIcons.wifi,
                              size: AppIconSizes.sm,
                              color: colors.onSurfaceMuted,
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: Text(
                                'Rede Wi-Fi local · Sem nuvem nem histórico',
                                style: context.textStyles.bodySmall,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ActionHeroCard extends StatelessWidget {
  const _ActionHeroCard({
    required this.title,
    required this.subtitle,
    required this.pillLabel,
    required this.icon,
    required this.accent,
    required this.onAccent,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final String pillLabel;
  final IconData icon;
  final Color accent;
  final Color onAccent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.colors;

    return Semantics(
      button: true,
      label: '$title. $subtitle',
      child: PressScale(
        onTap: onTap,
        child: Material(
          color: colors.surfaceMuted,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.lg),
            side: BorderSide(
              color: colors.outlineStrong.withValues(alpha: 0.45),
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Stack(
              children: <Widget>[
                Positioned(
                  right: -46,
                  top: -46,
                  child: IgnorePointer(
                    child: Container(
                      width: 190,
                      height: 190,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: accent.withValues(alpha: 0.08),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  right: -12,
                  top: -12,
                  child: IgnorePointer(
                    child: Container(
                      width: 112,
                      height: 112,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: accent.withValues(alpha: 0.08),
                      ),
                    ),
                  ),
                ),
                ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 180),
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: <Widget>[
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: <Widget>[
                            Container(
                              width: 56,
                              height: 56,
                              decoration: BoxDecoration(
                                color: accent,
                                borderRadius: BorderRadius.circular(
                                  AppRadii.md,
                                ),
                              ),
                              child: Center(
                                child: AppIcon(icon, size: 26, color: onAccent),
                              ),
                            ),
                            AppIcon(
                              AppIcons.chevronRight,
                              size: AppIconSizes.md,
                              color: accent,
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Text(title, style: context.textStyles.displaySmall),
                        const SizedBox(height: AppSpacing.xxs),
                        Text(
                          subtitle,
                          style: context.textStyles.bodyMedium.copyWith(
                            color: colors.onSurfaceMuted,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.sm,
                            vertical: AppSpacing.xxs + 2,
                          ),
                          decoration: BoxDecoration(
                            color: accent.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(AppRadii.full),
                          ),
                          child: Text(
                            pillLabel,
                            style: context.textStyles.labelMedium.copyWith(
                              color: accent,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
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
    );
  }
}
