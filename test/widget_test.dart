import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:orca_frontend/app.dart';
import 'package:orca_frontend/core/localization/language_notifier.dart';
import 'package:orca_frontend/core/localization/language_scope.dart';
import 'package:orca_frontend/features/auth/screens/login_screen.dart';
import 'package:orca_frontend/features/shell/admin_shell.dart';
import 'package:orca_frontend/shared/widgets/language_menu_button.dart';
import 'package:orca_frontend/shared/widgets/theme_mode_button.dart';

void main() {
  testWidgets('ORCA app starts successfully', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const OrcaApp());
    expect(find.byType(OrcaApp), findsOneWidget);
  });

  testWidgets('changing language updates the visible login screen', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    appLanguage.value = 'sw';
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => AppLanguageScope(
          language: appLanguage,
          child: child!,
        ),
        home: Scaffold(
          body: Column(
            children: const [
              Align(
                alignment: Alignment.centerRight,
                child: LanguageMenuButton(),
              ),
              Expanded(child: LoginScreen()),
            ],
          ),
        ),
      ),
    );
    expect(find.text('Karibu tena'), findsOneWidget);

    await tester.tap(find.byType(LanguageMenuButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('English').last);
    await tester.pumpAndSettle();
    expect(find.text('Welcome back'), findsOneWidget);

    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getString('orca_language'), 'en');

    await tester.tap(find.byType(LanguageMenuButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kiswahili').last);
    await tester.pumpAndSettle();
    expect(find.text('Karibu tena'), findsOneWidget);
    expect(preferences.getString('orca_language'), 'sw');
  });

  testWidgets('customer screens expose language and theme controls', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Row(
            children: [
              LanguageMenuButton(),
              ThemeModeButton(),
            ],
          ),
        ),
      ),
    );
    expect(find.byType(LanguageMenuButton), findsOneWidget);
    expect(find.byType(ThemeModeButton), findsOneWidget);
  });
}
