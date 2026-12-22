import 'package:flutter/material.dart';

import '../../../app/di.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/security/validators.dart';
import '../../../core/widgets/widgets.dart';
import '../../../data/repositories/auth_repository.dart';
import '../../auth/session_x.dart';

class ChangePasswordPage extends StatefulWidget {
  const ChangePasswordPage({super.key});

  @override
  State<ChangePasswordPage> createState() => _ChangePasswordPageState();
}

class _ChangePasswordPageState extends State<ChangePasswordPage> {
  final _form = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _next = TextEditingController();
  final _confirm = TextEditingController();
  bool _saving = false;
  int _strength = 0;

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);
    try {
      await sl<AuthRepository>().changePassword(context.me, _current.text, _next.text);
      if (!mounted) return;
      showSnack(context, 'passwordChanged');
      Navigator.pop(context);
    } on AppException catch (e) {
      if (mounted) showSnack(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('changePassword'))),
      body: FormBody(
        child: Form(
          key: _form,
          child: Column(children: [
            PasswordField(controller: _current, label: 'currentPassword', validator: Validators.required),
            const SizedBox(height: 14),
            PasswordField(
              controller: _next,
              label: 'newPassword',
              newPassword: true,
              validator: (v) => Validators.password(v) ?? (v == _current.text ? 'errorSamePassword' : null),
              onChanged: (v) => setState(() => _strength = Validators.passwordStrength(v)),
            ),
            const SizedBox(height: 8),
            PasswordStrengthBar(strength: _strength),
            const SizedBox(height: 14),
            PasswordField(controller: _confirm, label: 'confirmPassword', validator: Validators.confirm(() => _next.text)),
            const SizedBox(height: 24),
            PrimaryButton(label: 'save', loading: _saving, onPressed: _save),
          ]),
        ),
      ),
    );
  }
}
