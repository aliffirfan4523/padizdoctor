import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:padizdoctor/app.dart';
import 'package:padizdoctor/core/l10n/tr.dart';
import 'package:padizdoctor/features/settings/services/settings_controller.dart';
import 'package:padizdoctor/features/settings/services/settings_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  tearDown(() => setAppLanguage(AppLanguage.en));

  test('the choice is kept', () async {
    SharedPreferences.setMockInitialValues({'language': 'ms'});
    final controller = SettingsController(SettingsService());
    await controller.loadSettings();
    expect(controller.language, AppLanguage.ms);
    await controller.updateLanguage(AppLanguage.en);
    expect((await SharedPreferences.getInstance()).getString('language'), 'en');
  });

  testWidgets('screens that are already open change language', (tester) async {
    SharedPreferences.setMockInitialValues({'language': 'en'});
    final controller = SettingsController(SettingsService());
    await controller.loadSettings();
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ListenableBuilder(
      listenable: controller,
      builder: (context, _) => MaterialApp(
        locale: Locale(controller.language.name),
        supportedLocales: const [Locale('en'), Locale('ms')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        builder: (context, child) =>
            Retranslate(controller.language, child: child!),
        home: const _Words(),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Cancel'), findsOneWidget);

    await controller.updateLanguage(AppLanguage.ms);
    await tester.pumpAndSettle();
    expect(find.text('Batal'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

class _Words extends StatelessWidget {
  const _Words();

  @override
  Widget build(BuildContext context) => Scaffold(body: Text(tr('Cancel')));
}
