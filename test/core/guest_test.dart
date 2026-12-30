import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:padizdoctor/core/services/session.dart';
import 'package:padizdoctor/features/auth/screens/signin_screen.dart';
import 'package:padizdoctor/features/settings/services/settings_controller.dart';
import 'package:padizdoctor/features/settings/services/settings_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('a guest goes straight home until they leave guest mode', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    expect(startRoute(prefs, signedIn: false), '/intro');
    await prefs.setBool('isFirstTime', false);
    expect(startRoute(prefs, signedIn: false), '/login');
    expect(startRoute(prefs, signedIn: true), '/home');
    await setGuest(true);
    expect(startRoute(prefs, signedIn: false), '/home');
    await setGuest(false);
    expect(startRoute(prefs, signedIn: false), '/login');
  });

  testWidgets('the sign-in screen opens the app as a guest', (tester) async {
    SharedPreferences.setMockInitialValues({'isFirstTime': false});
    await tester.pumpWidget(MaterialApp(
      home: Builder(
          builder: (context) => SignInScreen(context,
              controller: SettingsController(SettingsService()))),
      routes: {'/home': (_) => const Text('home page')},
    ));
    final button = find.text('Continue as guest');
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(find.text('home page'), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(startRoute(prefs, signedIn: false), '/home');
  });
}
