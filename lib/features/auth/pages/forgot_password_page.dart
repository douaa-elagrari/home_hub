import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/di.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/security/validators.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/widgets.dart';
import '../../../data/repositories/auth_repository.dart';
import '../cubit/auth_form_cubit.dart';
import '../widgets/auth_scaffold.dart';

/// Sends a reset link through the backend (Supabase Auth e-mail). The
/// answer is identical whether the address exists or not.
class ForgotPasswordPage extends StatefulWidget {
  const ForgotPasswordPage({super.key});

  @override
  State<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends State<ForgotPasswordPage> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => AuthFormCubit(sl<AuthRepository>()),
      child: BlocBuilder<AuthFormCubit, AuthFormState>(
        builder: (context, state) => AuthScaffold(
          title: 'forgotPasswordTitle',
          subtitle: 'forgotPasswordSubtitle',
          icon: Icons.lock_reset_rounded,
          child: Form(
            key: _form,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              if (state.error != null) AuthBanner(text: context.tr(state.error!)),
              if (state.info != null)
                AuthBanner(text: context.tr(state.info!), color: AppColors.success, icon: Icons.mark_email_read_outlined),
              AppTextField(
                controller: _email,
                label: 'email',
                icon: Icons.alternate_email_rounded,
                keyboardType: TextInputType.emailAddress,
                validator: Validators.email,
              ),
              const SizedBox(height: 20),
              PrimaryButton(
                label: 'sendResetLink',
                loading: state.loading,
                onPressed: () {
                  if (_form.currentState?.validate() ?? false) {
                    context.read<AuthFormCubit>().resetPassword(_email.text);
                  }
                },
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
