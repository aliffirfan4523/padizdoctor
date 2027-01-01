import 'core/l10n/tr.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:padizdoctor/l10n/app_localizations.dart';
import 'package:padizdoctor/features/auth/screens/choose_screen.dart';
import 'package:padizdoctor/features/auth/screens/signin_screen.dart';
import 'package:padizdoctor/features/auth/screens/signup_screen.dart';
import 'package:padizdoctor/features/auth/screens/change_password_page.dart';
import 'package:padizdoctor/features/user/screens/detection_analysis_result.dart';
import '../../../model/model.dart';

import 'features/main_wrapper/app_navigation_view.dart';
import 'core/theme/look.dart';
import 'features/onboarding/screens/intro_page.dart';
import 'features/onboarding/services/splash_decider.dart';
import 'features/settings/services/settings_controller.dart';

class MyApp extends StatelessWidget {
  const MyApp({
    super.key,
    required this.settingsController,
  });

  final SettingsController settingsController;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: settingsController,
      builder: (BuildContext context, Widget? child) {
        return MaterialApp(
          restorationScopeId: 'app',
          debugShowCheckedModeBanner: false,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: const [Locale('en'), Locale('ms')],
          locale: Locale(settingsController.language.name),
          // Constant widgets would keep the old words without this.
          builder: (context, child) =>
              Retranslate(settingsController.language, child: child!),
          onGenerateTitle: (BuildContext context) =>
              AppLocalizations.of(context)!.appTitle,
          theme: Look.theme(Brightness.light),
          darkTheme: Look.theme(Brightness.dark),
          themeMode: settingsController.themeMode,
          home: const SplashDecider(),

          // ── Simple routes (no required constructor arguments) ─────────────
          routes: {
            AppRoutes.intro: (_) => const IntroPage(),
            AppRoutes.home: (_) =>
                MainNavigationView(controller: settingsController),
            AppRoutes.login: (_) =>
                ChooseScreen(controller: settingsController),
            AppRoutes.signin: (_) => const SignInScreen(),
            AppRoutes.signup: (_) => const SignUpScreen(),
            AppRoutes.changePassword: (_) => const ChangePasswordPage(),
          },

          // ── Parametric routes (require typed arguments) ───────────────────
          onGenerateRoute: (RouteSettings routeSettings) {
            switch (routeSettings.name) {
              case AppRoutes.analysisResult:
                final args = routeSettings.arguments as AnalysisResultsArgs;
                return MaterialPageRoute<void>(
                  settings: routeSettings,
                  builder: (_) => AnalysisResultsScreen(
                    recordId: args.recordId,
                    imageId: args.imageId,
                    userId: args.userId,
                    cachedImageData: args.cachedImageData,
                    cachedRecordData: args.cachedRecordData,
                  ),
                );

              default:
                return MaterialPageRoute<void>(
                  settings: routeSettings,
                  builder: (_) =>
                      MainNavigationView(controller: settingsController),
                );
            }
          },
        );
      },
    );
  }
}

/// Rebuilds every screen, open ones too, when the language changes.
class Retranslate extends StatefulWidget {
  final AppLanguage language;
  final Widget child;
  const Retranslate(this.language, {required this.child});

  @override
  State<Retranslate> createState() => _RetranslateState();
}

class _RetranslateState extends State<Retranslate> {
  @override
  void didUpdateWidget(Retranslate old) {
    super.didUpdateWidget(old);
    if (old.language == widget.language) return;
    void rebuild(Element element) {
      element.markNeedsBuild();
      element.visitChildren(rebuild);
    }

    WidgetsBinding.instance
        .addPostFrameCallback((_) => (context as Element).visitChildren(rebuild));
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
