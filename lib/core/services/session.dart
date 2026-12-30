import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Guests use the app without an account. Their scans stay on this phone.
const guestUserId = 'guest';
const _guestKey = 'isGuest';

/// The signed-in user's id, or [guestUserId].
String get currentUserId =>
    FirebaseAuth.instance.currentUser?.uid ?? guestUserId;

Future<void> setGuest(bool guest) async =>
    (await SharedPreferences.getInstance()).setBool(_guestKey, guest);

/// The first screen after the splash.
String startRoute(SharedPreferences prefs, {required bool signedIn}) {
  if (prefs.getBool('isFirstTime') ?? true) return '/intro';
  if (signedIn || (prefs.getBool(_guestKey) ?? false)) return '/home';
  return '/login';
}
