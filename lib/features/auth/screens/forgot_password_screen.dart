import '../../../core/l10n/tr.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/look.dart';
import '../../../core/widgets/form_page.dart';
import '../../../core/widgets/look_widgets.dart';
import '../services/auth_service.dart';

class ForgotPasswordScreen extends StatefulWidget {
  final String email;
  const ForgotPasswordScreen({super.key, this.email = ''});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _form = GlobalKey<FormState>();
  late final _email = TextEditingController(text: widget.email);
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_busy || !_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final email = _email.text.trim();
    final result = await AuthService.instance.sendPasswordReset(email);
    if (!mounted) return;
    if (result == 'success') {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(tr('Link sent to {email}', {'email': email}))));
      Navigator.pop(context);
    } else {
      setState(() {
        _busy = false;
        _error = tr(result);
      });
    }
  }

  @override
  Widget build(BuildContext context) => Form(
        key: _form,
        child: FormPage(
          title: tr('Forgot password'),
          headerHeight: 255,
          children: [
            Text(tr('We will email you a link to set a new password.'),
                style: Look.of(context).bodyText),
            const SizedBox(height: 18),
            LookField(
                label: tr('Email'),
                hint: 'name@example.com',
                controller: _email,
                enabled: !_busy,
                error: _error,
                keyboard: TextInputType.emailAddress,
                onSubmitted: _send,
                validator: checkEmail),
          ],
          footer: [
            const SizedBox(height: 16),
            BigButton(_busy ? tr('Sending…') : tr('Send link'),
                onTap: _busy ? null : _send),
          ],
        ),
      );
}
