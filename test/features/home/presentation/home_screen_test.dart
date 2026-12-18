import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:partilha/core/di/di.dart';
import 'package:partilha/core/errors/failure.dart';
import 'package:partilha/core/logging/logging.dart';
import 'package:partilha/core/result/result.dart';
import 'package:partilha/core/routing/routing.dart';
import 'package:partilha/core/theme/theme.dart';
import 'package:partilha/features/discovery/domain/domain.dart';
import 'package:partilha/features/discovery/presentation/discovery_screen.dart';
import 'package:partilha/features/home/presentation/presentation.dart';
import 'package:partilha/features/settings/domain/domain.dart';

import '../../settings/fake_settings_repository.dart';

class _EmptyDiscoveryService implements DiscoveryService {
  @override
  Future<Result<List<DiscoveredDevice>, Failure>> discover() async =>
      const Result<List<DiscoveredDevice>, Failure>.success(
        <DiscoveredDevice>[],
      );

  @override
  Future<Result<void, Failure>> startAdvertising({
    required String deviceId,
    required String deviceName,
    required int port,
    required Map<String, String> capabilities,
    String? interfaceName,
  }) async => const Result<void, Failure>.success(null);

  @override
  Future<Result<void, Failure>> stopAdvertising() async =>
      const Result<void, Failure>.success(null);
}

void main() {
  late FakeSettingsRepository settingsRepo;
  late CurrentRoute currentRoute;

  setUp(() async {
    await injectionContainer.reset();
    configureDependencies(logger: StructuredLogger(sink: RecordingLogSink()));
    settingsRepo = FakeSettingsRepository(
      initial:
          (DeviceName.create('Pixel Bruno') as Success<DeviceName, Failure>)
              .value,
    );
    injectionContainer
      ..overrideLazySingleton<SettingsRepository>(() => settingsRepo)
      ..overrideLazySingleton<DiscoveryService>(_EmptyDiscoveryService.new);
    addTearDown(injectionContainer.reset);
    currentRoute = CurrentRoute();
  });

  Future<void> pump(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: Router<AppRoute>(
          routeInformationParser: const AppRouteInformationParser(),
          routerDelegate: AppRouterDelegate(currentRoute),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('shows stored device name and both primary action cards', (
    tester,
  ) async {
    await pump(tester);

    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.text('Pixel Bruno'), findsOneWidget);
    expect(find.text('Enviar'), findsOneWidget);
    expect(find.text('Receber'), findsOneWidget);
  });

  testWidgets('tapping Enviar navigates to the send discovery screen', (
    tester,
  ) async {
    await pump(tester);

    await tester.tap(find.text('Enviar'));
    await tester.pumpAndSettle();

    expect(currentRoute.value, AppRoute.send);
    expect(find.byType(DiscoveryScreen), findsOneWidget);
  });
}
