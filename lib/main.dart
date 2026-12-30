import 'package:camera/camera.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get_it/get_it.dart';
import 'package:padizdoctor/features/auth/services/auth_service.dart';

import 'firebase_options.dart';
import 'app.dart';
import 'features/settings/services/settings_controller.dart';
import 'features/settings/services/settings_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // The screens are designed for an upright phone.
  await SystemChrome.setPreferredOrientations(
      [DeviceOrientation.portraitUp, DeviceOrientation.portraitDown]);

  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(['Figtree'],
        await rootBundle.loadString('assets/fonts/Figtree-OFL.txt'));
  });

  final settingsController = SettingsController(SettingsService());

  await settingsController.loadSettings();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  await AuthService.instance.initializeGoogleSignIn();

  final cameras = await availableCameras();
  GetIt.instance.registerSingleton<List<CameraDescription>>(cameras);

  runApp(
    MyApp(settingsController: settingsController),
  );
}
