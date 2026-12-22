import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/di.dart';
import '../../../app/navigation.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/security/validators.dart';
import '../../../core/widgets/widgets.dart';
import '../../../data/models/app_user.dart';
import '../../../data/repositories/auth_repository.dart';
import '../cubit/auth_form_cubit.dart';
import '../cubit/session_cubit.dart';
import '../widgets/auth_scaffold.dart';

/// One sign-up form for the three account types. Fields adapt to the role.
class SignUpPage extends StatelessWidget {
  const SignUpPage({super.key, this.proMode = false});
  final bool proMode;

  @override
  Widget build(BuildContext context) => BlocProvider(
        create: (_) => AuthFormCubit(sl<AuthRepository>()),
        child: _SignUpView(proMode: proMode),
      );
}

class _SignUpView extends StatefulWidget {
  const _SignUpView({required this.proMode});
  final bool proMode;

  @override
  State<_SignUpView> createState() => _SignUpViewState();
}

class _SignUpViewState extends State<_SignUpView> {
  final _form = GlobalKey<FormState>();
  late UserRole _role = widget.proMode ? UserRole.freelancer : UserRole.client;
  final _c = {
    for (final k in ['username', 'email', 'password', 'confirm', 'fullName', 'phone', 'city', 'profession', 'company', 'vat', 'description'])
      k: TextEditingController(),
  };
  bool _acceptTerms = false;
  int _strength = 0;

  @override
  void dispose() {
    for (final c in _c.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _submit() {
    if (!(_form.currentState?.validate() ?? false)) return;
    if (!_acceptTerms) {
      showSnack(context, 'errorTerms', error: true);
      return;
    }
    context.read<AuthFormCubit>().signUp(SignUpData(
          role: _role,
          username: _c['username']!.text,
          email: _c['email']!.text,
          password: _c['password']!.text,
          fullName: _c['fullName']!.text,
          phone: _c['phone']!.text,
          city: _c['city']!.text,
          profession: _c['profession']!.text,
          companyName: _c['company']!.text,
          vatNumber: _c['vat']!.text,
          description: _c['description']!.text,
        ));
  }

  @override
  Widget build(BuildContext context) {
    final isCompany = _role == UserRole.company;
    final isFreelancer = _role == UserRole.freelancer;
    const gap = SizedBox(height: 14);

    return BlocConsumer<AuthFormCubit, AuthFormState>(
      listener: (context, state) {
        final user = state.user;
        if (user != null) {
          context.read<SessionCubit>().signedIn(user);
          showSnack(context, 'accountCreated');
          context.goTo(AppRoutes.homeFor(user));
        }
      },
      builder: (context, state) => AuthScaffold(
        title: widget.proMode ? 'createProAccount' : 'createAccount',
        subtitle: 'signUpSubtitle',
        icon: Icons.person_add_alt_1_rounded,
        child: AutofillGroup(
          child: Form(
            key: _form,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              if (state.error != null) AuthBanner(text: context.tr(state.error!)),
              if (widget.proMode) ...[
                SegmentedButton<UserRole>(
                  segments: [
                    ButtonSegment(value: UserRole.freelancer, icon: const Icon(Icons.person_outline), label: Text(context.tr('roleFreelancer'))),
                    ButtonSegment(value: UserRole.company, icon: const Icon(Icons.apartment_outlined), label: Text(context.tr('roleCompany'))),
                  ],
                  selected: {_role},
                  onSelectionChanged: (s) => setState(() => _role = s.first),
                ),
                gap,
              ],
              if (isCompany) ...[
                AppTextField(controller: _c['company']!, label: 'companyName', icon: Icons.apartment_outlined, maxLength: 80, validator: Validators.required),
                gap,
              ] else ...[
                AppTextField(controller: _c['fullName']!, label: 'fullName', icon: Icons.badge_outlined, maxLength: 80,
                    autofillHints: const [AutofillHints.name], validator: Validators.required),
                gap,
              ],
              AppTextField(controller: _c['username']!, label: 'username', icon: Icons.alternate_email, maxLength: 30,
                  autofillHints: const [AutofillHints.newUsername], validator: Validators.username),
              gap,
              AppTextField(controller: _c['email']!, label: 'email', icon: Icons.mail_outline, keyboardType: TextInputType.emailAddress,
                  maxLength: 254, autofillHints: const [AutofillHints.email], validator: Validators.email),
              gap,
              if (_role.isPro) ...[
                AppTextField(controller: _c['phone']!, label: 'phone', icon: Icons.phone_outlined, keyboardType: TextInputType.phone,
                    maxLength: 16, validator: (v) => Validators.phone(v)),
                gap,
                AppTextField(controller: _c['city']!, label: 'city', icon: Icons.location_on_outlined, maxLength: 60, validator: Validators.required),
                gap,
              ],
              if (isFreelancer) ...[
                AppTextField(controller: _c['profession']!, label: 'profession', icon: Icons.handyman_outlined, maxLength: 60, validator: Validators.required),
                gap,
              ],
              if (isCompany) ...[
                AppTextField(controller: _c['vat']!, label: 'vatNumber', icon: Icons.receipt_long_outlined, maxLength: 30),
                gap,
                AppTextField(controller: _c['description']!, label: 'description', icon: Icons.notes, maxLines: 3, maxLength: 600),
                gap,
              ],
              PasswordField(
                controller: _c['password']!,
                newPassword: true,
                validator: Validators.password,
                onChanged: (v) => setState(() => _strength = Validators.passwordStrength(v)),
              ),
              const SizedBox(height: 8),
              PasswordStrengthBar(strength: _strength),
              gap,
              PasswordField(
                controller: _c['confirm']!,
                label: 'confirmPassword',
                newPassword: true,
                validator: Validators.confirm(() => _c['password']!.text),
                textInputAction: TextInputAction.done,
              ),
              const SizedBox(height: 8),
              CheckboxListTile(
                value: _acceptTerms,
                onChanged: (v) => setState(() => _acceptTerms = v ?? false),
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                title: Text(context.tr('acceptTerms'), style: Theme.of(context).textTheme.bodyMedium),
              ),
              const SizedBox(height: 8),
              PrimaryButton(label: 'signUp', loading: state.loading, onPressed: _submit),
              const SizedBox(height: 10),
              Wrap(alignment: WrapAlignment.center, crossAxisAlignment: WrapCrossAlignment.center, children: [
                Text(context.tr('haveAccount')),
                TextButton(onPressed: () => Navigator.maybePop(context), child: Text(context.tr('signIn'))),
              ]),
            ]),
          ),
        ),
      ),
    );
  }
}
