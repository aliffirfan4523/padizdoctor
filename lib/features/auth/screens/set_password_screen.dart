import '../../../core/l10n/tr.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/look.dart';
import '../../../core/widgets/form_page.dart';
import '../../../core/widgets/look_widgets.dart';
import '../services/auth_service.dart';

/// For accounts made with Google, to also sign in with email and password.
class SetPasswordScreen extends StatefulWidget {
  const SetPasswordScreen({super.key});

  @override
  State<SetPasswordScreen> createState() => _SetPasswordScreenState();
}

class _SetPasswordScreenState extends State<SetPasswordScreen> {
  final _form = GlobalKey<FormState>();
  final _new = TextEditingController();
  final _again = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _new.dispose();
    _again.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy || !_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final result = await AuthService.instance.linkEmailPassword(_new.text);
    if (!mounted) return;
    if (result == 'success') {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(tr('Password set'))));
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
          title: tr('Set a password'),
          children: [
            Text(tr('Then you can also sign in with your email.'),
                style: Look.of(context).bodyText),
            const SizedBox(height: 18),
            LookField(
                label: tr('New password'),
                hint: tr('New password'),
                helper: tr('At least 6 characters.'),
                controller: _new,
                password: true,
                enabled: !_busy,
                validator: checkNewPassword),
            LookField(
                label: tr('New password again'),
                hint: tr('Same password'),
                controller: _again,
                password: true,
                enabled: !_busy,
                error: _error,
                onSubmitted: _save,
                validator: (v) =>
                    v == _new.text ? null : tr('The passwords are not the same.')),
          ],
          footer: [
            const SizedBox(height: 16),
            BigButton(_busy ? tr('Saving…') : tr('Save password'),
                onTap: _busy ? null : _save),
          ],
        ),
      );
}
