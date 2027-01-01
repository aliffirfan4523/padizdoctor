import 'package:firebase_core/firebase_core.dart';
// ignore: depend_on_referenced_packages
import 'package:firebase_core_platform_interface/test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:padizdoctor/app.dart';
import 'package:padizdoctor/core/l10n/tr.dart';
import 'package:padizdoctor/features/settings/services/settings_controller.dart';
import 'package:padizdoctor/features/settings/services/settings_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

// The real app, so that a language one of its delegates cannot load shows up
// here and not as a blank screen on the phone.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setupFirebaseCoreMocks();
  setUpAll(() => Firebase.initializeApp());
  tearDown(() => setAppLanguage(AppLanguage.en));

  for (final language in AppLanguage.values) {
    testWidgets('the app opens in ${language.label}', (tester) async {
      SharedPreferences.setMockInitialValues({'language': language.name});
      final controller = SettingsController(SettingsService());
      await controller.loadSettings();

      await tester.pumpWidget(MyApp(settingsController: controller));

      expect(tester.takeException(), isNull);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });
  }
}
