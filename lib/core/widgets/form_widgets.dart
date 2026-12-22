import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n/app_localizations.dart';

/// Text field whose validator returns localisation keys.
class AppTextField extends StatelessWidget {
  const AppTextField({
    super.key,
    required this.controller,
    required this.label,
    this.icon,
    this.validator,
    this.obscure = false,
    this.keyboardType,
    this.maxLines = 1,
    this.maxLength,
    this.textInputAction,
    this.onSubmitted,
    this.suffix,
    this.enabled = true,
    this.autofillHints,
    this.inputFormatters,
    this.onChanged,
  });

  final TextEditingController controller;
  final String label;
  final IconData? icon;
  final String? Function(String?)? validator;
  final bool obscure;
  final TextInputType? keyboardType;
  final int maxLines;
  final int? maxLength;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;
  final ValueChanged<String>? onChanged;
  final Widget? suffix;
  final bool enabled;
  final Iterable<String>? autofillHints;
  final List<TextInputFormatter>? inputFormatters;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      obscureText: obscure,
      enableSuggestions: !obscure,
      autocorrect: !obscure,
      keyboardType: keyboardType,
      maxLines: obscure ? 1 : maxLines,
      maxLength: maxLength,
      enabled: enabled,
      autofillHints: autofillHints,
      inputFormatters: inputFormatters,
      textInputAction: textInputAction,
      onFieldSubmitted: onSubmitted,
      onChanged: onChanged,
      decoration: InputDecoration(
        labelText: context.tr(label),
        prefixIcon: icon == null ? null : Icon(icon),
        suffixIcon: suffix,
        counterText: '',
        alignLabelWithHint: maxLines > 1,
      ),
      validator: validator == null
          ? null
          : (v) {
              final key = validator!(v);
              return key == null ? null : context.tr(key);
            },
    );
  }
}

class PasswordField extends StatefulWidget {
  const PasswordField({super.key, required this.controller, this.label = 'password', this.validator, this.textInputAction, this.onSubmitted, this.onChanged, this.newPassword = false});

  final TextEditingController controller;
  final String label;
  final String? Function(String?)? validator;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;
  final ValueChanged<String>? onChanged;
  final bool newPassword;

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool _hidden = true;

  @override
  Widget build(BuildContext context) => AppTextField(
        controller: widget.controller,
        label: widget.label,
        icon: Icons.lock_outline_rounded,
        obscure: _hidden,
        maxLength: 72,
        validator: widget.validator,
        textInputAction: widget.textInputAction,
        onSubmitted: widget.onSubmitted,
        onChanged: widget.onChanged,
        autofillHints: [widget.newPassword ? AutofillHints.newPassword : AutofillHints.password],
        suffix: IconButton(
          tooltip: context.tr(_hidden ? 'showPassword' : 'hidePassword'),
          icon: Icon(_hidden ? Icons.visibility_off_outlined : Icons.visibility_outlined),
          onPressed: () => setState(() => _hidden = !_hidden),
        ),
      );
}

class PasswordStrengthBar extends StatelessWidget {
  const PasswordStrengthBar({super.key, required this.strength});
  final int strength; // 0..3

  @override
  Widget build(BuildContext context) {
    const colors = [Colors.transparent, Colors.redAccent, Colors.orange, Colors.green];
    const labels = ['', 'strengthWeak', 'strengthMedium', 'strengthStrong'];
    return Row(children: [
      for (var i = 1; i <= 3; i++)
        Expanded(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            height: 5,
            margin: const EdgeInsets.only(right: 4),
            decoration: BoxDecoration(
              color: i <= strength ? colors[strength] : Colors.grey.withValues(alpha: 0.25),
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        ),
      const SizedBox(width: 8),
      SizedBox(width: 70, child: Text(strength == 0 ? '' : context.tr(labels[strength]), style: TextStyle(fontSize: 12, color: colors[strength]))),
    ]);
  }
}

class PrimaryButton extends StatelessWidget {
  const PrimaryButton({super.key, required this.label, required this.onPressed, this.loading = false, this.icon});

  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final child = loading
        ? const SizedBox(height: 22, width: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white))
        : Row(mainAxisSize: MainAxisSize.min, children: [
            if (icon != null) ...[Icon(icon, size: 20), const SizedBox(width: 8)],
            Text(context.tr(label)),
          ]);
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(onPressed: loading ? null : onPressed, child: child),
    );
  }
}
