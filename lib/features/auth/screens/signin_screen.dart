import '../../../core/l10n/tr.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/look.dart';
import '../../../core/widgets/form_page.dart';
import '../../../core/widgets/look_widgets.dart';
import '../../../model/model.dart';
import '../services/auth_service.dart';
import 'forgot_password_screen.dart';
import 'keep_scans_screen.dart';

const noInternet =
    'No internet. Signing in needs it once. You can use the app as a guest.';

class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key});

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _run(Future<bool> Function() signIn, String failed) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    String? error;
    try {
      if (await signIn()) {
        if (mounted) await finishSignIn(context);
        return;
      }
      error = failed;
    } on FirebaseAuthException catch (e) {
      error = switch (e.code) {
        'invalid-credential' ||
        'wrong-password' ||
        'user-not-found' =>
          tr('Email or password is wrong.'),
        'network-request-failed' => tr(noInternet),
        'too-many-requests' => tr('Too many tries. Wait a little and try again.'),
        _ => failed,
      };
    } catch (_) {
      error = failed;
    }
    if (mounted) {
      setState(() {
        _busy = false;
        _error = error;
      });
    }
  }

  void _emailSignIn() {
    if (_busy || !_form.currentState!.validate()) return;
    _run(() async {
      final value = await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: _email.text.trim(), password: _password.text);
      return value.user != null;
    }, tr('Sign in did not work. Try again.'));
  }

  void _googleSignIn() => _run(
      () async => (await AuthService.instance.signInWithGoogle())?.user != null,
      tr('Google sign-in did not work. Try again.'));

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    return Form(
      key: _form,
      child: FormPage(
        title: tr('Sign in'),
        children: [
          LookField(
              label: tr('Email'),
              hint: 'name@example.com',
              controller: _email,
              enabled: !_busy,
              keyboard: TextInputType.emailAddress,
              validator: checkEmail),
          LookField(
              label: tr('Password'),
              hint: tr('Your password'),
              controller: _password,
              enabled: !_busy,
              password: true,
              error: _error,
              onSubmitted: _emailSignIn,
              validator: (v) =>
                  (v ?? '').isEmpty ? tr('Enter your password.') : null),
          Align(
            alignment: Alignment.centerRight,
            child: TextLink(tr('Forgot password?'),
                onTap: _busy
                    ? null
                    : () => Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                            builder: (_) => ForgotPasswordScreen(
                                email: _email.text.trim())))),
          ),
          const SizedBox(height: 8),
          BigButton(_busy ? tr('Signing in…') : tr('Sign in'),
              onTap: _busy ? null : _emailSignIn),
          const SizedBox(height: 8),
          BigButton(tr('Continue with Google'),
              kind: ButtonKind.soft, onTap: _busy ? null : _googleSignIn),
          const SizedBox(height: 14),
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(tr('No account yet?'), style: look.small()),
              TextLink(tr('Create account'),
                  onTap: _busy
                      ? null
                      : () => Navigator.pushReplacementNamed(
                          context, AppRoutes.signup)),
            ],
          ),
        ],
      ),
    );
  }
}
