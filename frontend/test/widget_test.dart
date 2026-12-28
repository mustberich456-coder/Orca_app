import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orca_frontend/core/constants/app_constants.dart';
import 'package:orca_frontend/core/localization/language_notifier.dart';
import 'package:orca_frontend/core/theme/theme_notifier.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:orca_frontend/app.dart';

void main() {
  testWidgets('ORCA app shows the login screen', (tester) async {
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(const OrcaApp());

    expect(find.text('ORCA FINANCING'), findsOneWidget);
    expect(find.text('INGIA'), findsOneWidget);
  });

  testWidgets('language and theme preferences update the whole app',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    appThemeMode.value = ThemeMode.dark;
    appLanguage.value = 'sw';

    await tester.pumpWidget(const OrcaApp());
    expect(find.text('INGIA'), findsOneWidget);
    expect(
      tester.widget<Scaffold>(find.byType(Scaffold).first).backgroundColor,
      const Color(0xFF0D0F14),
    );

    await updateLanguage('en');
    await tester.pumpAndSettle();
    expect(find.text('SIGN IN'), findsOneWidget);

    await updateThemeMode(ThemeMode.light);
    await tester.pumpAndSettle();
    expect(
      tester.widget<Scaffold>(find.byType(Scaffold).first).backgroundColor,
      kLightBackground,
    );
    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getString('orca_language'), 'en');
    expect(preferences.getBool('orca_dark_mode'), false);
  });
}
