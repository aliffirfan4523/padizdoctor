import '../../../core/l10n/tr.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/look.dart';
import '../../../core/widgets/form_page.dart';
import '../../../core/widgets/look_widgets.dart';
import '../../../model/model.dart';
import '../../user/services/user_service.dart';
import 'keep_scans_screen.dart';
import 'signin_screen.dart' show noInternet;

const _defaultPicture =
    'https://res.cloudinary.com/dijcgzy3v/image/upload/v1766859823/cld-sample-2.jpg';

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _again = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _again.dispose();
    super.dispose();
  }

  Future<void> _signUp() async {
    if (_busy || !_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final user = (await FirebaseAuth.instance.createUserWithEmailAndPassword(
              email: _email.text.trim(), password: _password.text))
          .user!;
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
      if (!doc.exists) {
        await UserService().createUser(
          firebaseUser: user,
          fullName: _name.text.trim(),
          profilePicture: user.photoURL ?? _defaultPicture,
        );
      }
      if (mounted) await finishSignIn(context);
    } on FirebaseException catch (e) {
      _failed(switch (e.code) {
        'email-already-in-use' => tr('This email already has an account.'),
        'invalid-email' => tr('This is not an email address.'),
        'weak-password' => tr('Choose a stronger password.'),
        'network-request-failed' || 'unavailable' => tr(noInternet),
        _ => tr('The account could not be created. Try again.'),
      });
    } catch (_) {
      _failed(tr('The account could not be created. Try again.'));
    }
  }

  void _failed(String message) {
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = message;
    });
  }

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    return Form(
      key: _form,
      child: FormPage(
        title: tr('Create account'),
        children: [
          LookField(
              label: tr('Name'),
              hint: tr('Your name'),
              controller: _name,
              enabled: !_busy,
              keyboard: TextInputType.name,
              validator: (v) =>
                  (v ?? '').trim().isEmpty ? tr('Enter your name.') : null),
          LookField(
              label: tr('Email'),
              hint: 'name@example.com',
              controller: _email,
              enabled: !_busy,
              keyboard: TextInputType.emailAddress,
              validator: checkEmail),
          LookField(
              label: tr('Password'),
              hint: tr('New password'),
              helper: tr('At least 6 characters.'),
              controller: _password,
              enabled: !_busy,
              password: true,
              validator: checkNewPassword),
          LookField(
              label: tr('Password again'),
              hint: tr('Same password'),
              controller: _again,
              enabled: !_busy,
              password: true,
              error: _error,
              onSubmitted: _signUp,
              validator: (v) => v == _password.text
                  ? null
                  : tr('The passwords are not the same.')),
          BigButton(_busy ? tr('Creating…') : tr('Create account'),
              onTap: _busy ? null : _signUp),
          const SizedBox(height: 14),
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(tr('Have an account?'), style: look.small()),
              TextLink(tr('Sign in'),
                  onTap: _busy
                      ? null
                      : () => Navigator.pushReplacementNamed(
                          context, AppRoutes.signin)),
            ],
          ),
        ],
      ),
    );
  }
}
