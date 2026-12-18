import 'dart:async';

import 'package:flutter/material.dart';
import 'package:partilha/core/theme/theme.dart';
import 'package:partilha/features/settings/domain/domain.dart';
import 'package:partilha/features/settings/presentation/settings_controller.dart';

/// Where the user sets the name this device is known by.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({required this.controller, super.key});

  final SettingsController controller;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final TextEditingController _field;

  @override
  void initState() {
    super.initState();
    _field = TextEditingController();
    widget.controller.addListener(_onControllerChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(widget.controller.load());
    });
  }

  void _onControllerChanged() {
    _syncField(widget.controller.state.draftName);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onControllerChanged);
    _field.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final double width = MediaQuery.sizeOf(context).width;

    return ListenableBuilder(
      listenable: widget.controller,
      builder: (BuildContext context, _) {
        final SettingsState state = widget.controller.state;

        return Scaffold(
          appBar: AppBar(title: const Text('Definições')),
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: AppSpacing.maxContentWidth,
                ),
                child: ListView(
                  padding: EdgeInsets.symmetric(
                    horizontal: AppSpacing.pageHorizontal(width),
                    vertical: AppSpacing.md,
                  ),
                  children: <Widget>[
                    _DeviceNameSection(
                      field: _field,
                      controller: widget.controller,
                      state: state,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    const _StorageSection(),
                    const SizedBox(height: AppSpacing.lg),
                    const _TechnicalInfoSection(),
                    const SizedBox(height: AppSpacing.lg),
                    Center(
                      child: Text(
                        'Partilha · Código aberto',
                        style: context.textStyles.bodySmall,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  /// Pushes [draft] into the field only when it differs from what is shown.
  void _syncField(String? draft) {
    if (draft == null || draft == _field.text) return;
    _field.value = TextEditingValue(
      text: draft,
      selection: TextSelection.collapsed(offset: draft.length),
    );
  }
}

class _DeviceNameSection extends StatelessWidget {
  const _DeviceNameSection({
    required this.field,
    required this.controller,
    required this.state,
  });

  final TextEditingController field;
  final SettingsController controller;
  final SettingsState state;

  @override
  Widget build(BuildContext context) {
    final bool busy = state.status == SettingsStatus.saving;
    final AppColors colors = context.colors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          'IDENTIDADE DO DISPOSITIVO',
          style: context.textStyles.labelMedium.copyWith(letterSpacing: 0.8),
        ),
        const SizedBox(height: AppSpacing.xs),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Nome do dispositivo',
                  style: context.textStyles.titleMedium,
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  'Este é o nome que os dispositivos próximos vão ver.',
                  style: context.textStyles.bodySmall,
                ),
                const SizedBox(height: AppSpacing.md),
                TextField(
                  controller: field,
                  enabled: !busy,
                  maxLength: DeviceName.maxLength,
                  textInputAction: TextInputAction.done,
                  onChanged: controller.onDraftChanged,
                  onSubmitted: busy ? null : (_) => controller.save(),
                  decoration: InputDecoration(
                    hintText: DeviceName.fallback.value,
                    filled: true,
                    fillColor: colors.surface,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppRadii.sm),
                      borderSide: BorderSide(color: colors.outlineStrong),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppRadii.sm),
                      borderSide: BorderSide(color: colors.outline),
                    ),
                    helperText: 'Até ${DeviceName.maxLength} caracteres',
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Wrap(
                  spacing: AppSpacing.md,
                  runSpacing: AppSpacing.sm,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    FilledButton.icon(
                      onPressed: busy ? null : controller.save,
                      icon: busy
                          ? const SizedBox.square(
                              dimension: AppIconSizes.sm,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const AppIcon(
                              AppIcons.completed,
                              size: AppIconSizes.sm,
                            ),
                      label: const Text('Guardar'),
                    ),
                    _StatusLine(state: state),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _StorageSection extends StatelessWidget {
  const _StorageSection();

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.colors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          'ARMAZENAMENTO (RECEÇÃO)',
          style: context.textStyles.labelMedium.copyWith(letterSpacing: 0.8),
        ),
        const SizedBox(height: AppSpacing.xs),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              children: <Widget>[
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: colors.secondary.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(AppRadii.sm),
                  ),
                  child: Center(
                    child: AppIcon(
                      AppIcons.folder,
                      size: AppIconSizes.md,
                      color: colors.secondary,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Pasta Transferências',
                        style: context.textStyles.titleSmall,
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        'Local predefinido pelo sistema',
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
    );
  }
}

class _TechnicalInfoSection extends StatelessWidget {
  const _TechnicalInfoSection();

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.colors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          'INFORMAÇÃO TÉCNICA',
          style: context.textStyles.labelMedium.copyWith(letterSpacing: 0.8),
        ),
        const SizedBox(height: AppSpacing.xs),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              children: <Widget>[
                AppIcon(
                  AppIcons.shield,
                  size: AppIconSizes.md,
                  color: colors.onSurfaceMuted,
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Identidade local do dispositivo',
                        style: context.textStyles.titleSmall,
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        'Token persistente ativo · Sem registo de pares',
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
    );
  }
}

/// Reports the outcome of the last action in text.
class _StatusLine extends StatelessWidget {
  const _StatusLine({required this.state});

  final SettingsState state;

  @override
  Widget build(BuildContext context) {
    final ({String message, IconData icon, Color color})? status = _status(
      context,
      state,
    );

    if (status == null) return const SizedBox.shrink();

    return Semantics(
      liveRegion: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          AppIcon(status.icon, size: AppIconSizes.sm, color: status.color),
          const SizedBox(width: AppSpacing.xs),
          Flexible(
            child: Text(
              status.message,
              style: context.textStyles.bodySmall.copyWith(color: status.color),
            ),
          ),
        ],
      ),
    );
  }

  static ({String message, IconData icon, Color color})? _status(
    BuildContext context,
    SettingsState state,
  ) {
    if (state.status == SettingsStatus.loading) return null;

    if (state.error case final error?) {
      return (
        message: error.userMessage,
        icon: AppIcons.error,
        color: context.colors.danger,
      );
    }

    return switch (state.status) {
      SettingsStatus.saved => (
        message: 'Nome guardado.',
        icon: AppIcons.completed,
        color: context.colors.success,
      ),
      _ => null,
    };
  }
}
