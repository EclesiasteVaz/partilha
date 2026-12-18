import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:partilha/core/theme/theme.dart';

void main() {
  testWidgets('StatusBadge renders both icon and text label', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: const Scaffold(
          body: StatusBadge(
            label: 'Emparelhado',
            icon: AppIcons.shield,
            tone: StatusTone.success,
          ),
        ),
      ),
    );

    expect(find.text('Emparelhado'), findsOneWidget);
    expect(find.byType(AppIcon), findsOneWidget);
    final AppIcon renderedIcon = tester.widget<AppIcon>(find.byType(AppIcon));
    expect(renderedIcon.icon, AppIcons.shield);
    expect(renderedIcon.color, AppColors.neonDark.success);
  });
}
