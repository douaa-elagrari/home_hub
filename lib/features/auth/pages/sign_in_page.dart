import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/di.dart';
import '../../../app/navigation.dart';
import '../../../core/config/app_config.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/security/validators.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/widgets.dart';
import '../../../data/repositories/auth_repository.dart';
import '../cubit/auth_form_cubit.dart';
import '../cubit/session_cubit.dart';
import '../widgets/auth_scaffold.dart';

class SignInPage extends StatelessWidget {
  const SignInPage({super.key, this.proMode = false});
  final bool proMode;

  @override
  Widget build(BuildContext context) => BlocProvider(
        create: (_) => AuthFormCubit(sl<AuthRepository>()),
        child: _SignInView(proMode: proMode),
      );
}

class _SignInView extends StatefulWidget {
  const _SignInView({required this.proMode});
  final bool proMode;

  @override
  State<_SignInView> createState() => _SignInViewState();
}

class _SignInViewState extends State<_SignInView> {
  final _form = GlobalKey<FormState>();
  final _id = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _id.dispose();
    _password.dispose();
    super.dispose();
  }

  void _submit() {
    if (_form.currentState?.validate() ?? false) {
      FocusScope.of(context).unfocus();
      context.read<AuthFormCubit>().signIn(_id.text, _password.text);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return BlocConsumer<AuthFormCubit, AuthFormState>(
      listener: (context, state) {
        final user = state.user;
        if (user != null) {
          _password.clear();
          context.read<SessionCubit>().signedIn(user);
          context.goTo(AppRoutes.homeFor(user));
        }
      },
      builder: (context, state) {
        final locked = state.lockSeconds > 0;
        return AuthScaffold(
          title: widget.proMode ? 'signInPro' : 'signIn',
          subtitle: 'signInSubtitle',
          icon: widget.proMode ? Icons.engineering_rounded : Icons.home_rounded,
          child: AutofillGroup(
            child: Form(
              key: _form,
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                if (state.error != null)
                  AuthBanner(
                    text: locked ? context.tr('errorLocked', {'s': state.lockSeconds}) : context.tr(state.error!),
                    icon: locked ? Icons.lock_clock_outlined : Icons.error_outline,
                  ),
                AppTextField(
                  controller: _id,
                  label: 'emailOrUsername',
                  icon: Icons.person_outline_rounded,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  maxLength: 254,
                  enabled: !locked,
                  autofillHints: const [AutofillHints.email, AutofillHints.username],
                  validator: Validators.identifier,
                  onChanged: (_) => context.read<AuthFormCubit>().clearError(),
                ),
                const SizedBox(height: 14),
                PasswordField(
                  controller: _password,
                  validator: Validators.required,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _submit(),
                  onChanged: (_) => context.read<AuthFormCubit>().clearError(),
                ),
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: TextButton(
                    onPressed: () => Navigator.pushNamed(context, AppRoutes.forgotPassword),
                    child: Text(context.tr('forgotPassword')),
                  ),
                ),
                const SizedBox(height: 8),
                PrimaryButton(label: 'signIn', loading: state.loading, onPressed: locked ? null : _submit),
                const SizedBox(height: 18),
                Wrap(alignment: WrapAlignment.center, crossAxisAlignment: WrapCrossAlignment.center, children: [
                  Text(context.tr('noAccount'), style: theme.textTheme.bodyMedium),
                  TextButton(
                    onPressed: () => Navigator.pushNamed(context, AppRoutes.signUp, arguments: widget.proMode),
                    child: Text(context.tr('signUp')),
                  ),
                ]),
                if (!AppConfig.isRemoteConfigured)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      const Icon(Icons.cloud_off_outlined, size: 16, color: AppColors.warning),
                      const SizedBox(width: 6),
                      Flexible(child: Text(context.tr('offlineModeHint'), style: theme.textTheme.bodySmall)),
                    ]),
                  ),
              ]),
            ),
          ),
        );
      },
    );
  }
}
