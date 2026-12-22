import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/di.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/security/sanitizer.dart';
import '../../../core/security/validators.dart';
import '../../../core/utils/image_store.dart';
import '../../../core/widgets/widgets.dart';
import '../../../data/models/app_user.dart';
import '../../../data/repositories/profile_repository.dart';
import '../../auth/cubit/session_cubit.dart';

class EditProfilePage extends StatefulWidget {
  const EditProfilePage({super.key});

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  final _form = GlobalKey<FormState>();
  late final AppUser _user = context.read<SessionCubit>().user!;
  late final _fullName = TextEditingController(text: _user.fullName);
  late final _company = TextEditingController(text: _user.companyName);
  late final _phone = TextEditingController(text: _user.phone);
  late final _city = TextEditingController(text: _user.city);
  late final _address = TextEditingController(text: _user.address);
  late final _profession = TextEditingController(text: _user.profession);
  late final _vat = TextEditingController(text: _user.vatNumber);
  late final _description = TextEditingController(text: _user.description);
  late final _rate = TextEditingController(text: _user.hourlyRate == 0 ? '' : _user.hourlyRate.toStringAsFixed(0));
  late String? _avatar = _user.avatar;
  bool _saving = false;

  @override
  void dispose() {
    for (final c in [_fullName, _company, _phone, _city, _address, _profession, _vat, _description, _rate]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickAvatar() async {
    try {
      final path = await ImageStore.pickOne();
      if (path != null) setState(() => _avatar = path);
    } catch (_) {
      if (mounted) showSnack(context, 'errorImage', error: true);
    }
  }

  Future<void> _save() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);
    try {
      final updated = _user.copyWith(
        fullName: Sanitizer.singleLine(_fullName.text, maxLength: 80),
        companyName: Sanitizer.singleLine(_company.text, maxLength: 80),
        phone: Sanitizer.phone(_phone.text),
        city: Sanitizer.singleLine(_city.text, maxLength: 60),
        address: Sanitizer.text(_address.text, maxLength: 200),
        profession: Sanitizer.singleLine(_profession.text, maxLength: 60),
        vatNumber: Sanitizer.singleLine(_vat.text, maxLength: 30),
        description: Sanitizer.text(_description.text, maxLength: 600),
        hourlyRate: double.tryParse(_rate.text.trim()) ?? 0,
        avatar: _avatar,
      );
      await sl<ProfileRepository>().update(updated, actorId: _user.id);
      if (!mounted) return;
      await context.read<SessionCubit>().refresh();
      if (!mounted) return;
      showSnack(context, 'profileSaved');
      Navigator.pop(context);
    } on AppException catch (e) {
      if (mounted) showSnack(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final role = _user.role;
    const gap = SizedBox(height: 14);
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('editProfile'))),
      body: FormBody(
        child: Form(
          key: _form,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Center(
              child: Stack(children: [
                AppAvatar(image: _avatar, name: _user.displayName, radius: 56),
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: IconButton.filled(tooltip: context.tr('changePhoto'), onPressed: _pickAvatar, icon: const Icon(Icons.camera_alt_outlined, size: 20)),
                ),
              ]),
            ),
            const SizedBox(height: 8),
            Center(child: Text(_user.email, style: Theme.of(context).textTheme.bodyMedium)),
            const SizedBox(height: 20),
            if (role == UserRole.company)
              AppTextField(controller: _company, label: 'companyName', icon: Icons.apartment_outlined, maxLength: 80, validator: Validators.required)
            else
              AppTextField(controller: _fullName, label: 'fullName', icon: Icons.badge_outlined, maxLength: 80, validator: Validators.required),
            gap,
            AppTextField(controller: _phone, label: 'phone', icon: Icons.phone_outlined, keyboardType: TextInputType.phone, maxLength: 16,
                validator: (v) => Validators.phone(v, optional: !role.isPro)),
            gap,
            AppTextField(controller: _city, label: 'city', icon: Icons.location_city_outlined, maxLength: 60),
            gap,
            AppTextField(controller: _address, label: 'address', icon: Icons.location_on_outlined, maxLength: 200),
            if (role == UserRole.freelancer) ...[
              gap,
              AppTextField(controller: _profession, label: 'profession', icon: Icons.handyman_outlined, maxLength: 60, validator: Validators.required),
            ],
            if (role.isPro) ...[
              gap,
              AppTextField(
                controller: _rate,
                label: 'hourlyRate',
                icon: Icons.payments_outlined,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                maxLength: 8,
                validator: (v) => Validators.price(v, optional: true),
              ),
              gap,
              AppTextField(controller: _description, label: 'aboutMe', icon: Icons.notes, maxLines: 4, maxLength: 600),
            ],
            if (role == UserRole.company) ...[
              gap,
              AppTextField(controller: _vat, label: 'vatNumber', icon: Icons.receipt_long_outlined, maxLength: 30),
            ],
            const SizedBox(height: 24),
            PrimaryButton(label: 'save', loading: _saving, onPressed: _save),
          ]),
        ),
      ),
    );
  }
}
