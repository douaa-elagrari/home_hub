import 'package:flutter/material.dart';

import '../../../app/di.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/security/sanitizer.dart';
import '../../../core/security/validators.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/widgets.dart';
import '../../../data/models/offer.dart';
import '../../../data/repositories/catalog_repositories.dart';
import '../../auth/session_x.dart';
import 'editor_scaffold.dart';

class OfferFormPage extends StatefulWidget {
  const OfferFormPage({super.key, this.item});
  final Offer? item;
  @override
  State<OfferFormPage> createState() => _OfferFormPageState();
}

class _OfferFormPageState extends State<OfferFormPage> {
  late final _title = TextEditingController(text: widget.item?.title);
  late final _discount = TextEditingController(text: widget.item == null ? '' : widget.item!.discount.toStringAsFixed(0));
  late final _description = TextEditingController(text: widget.item?.description);
  late String? _image = widget.item?.image;
  late DateTime _expires = DateTime.tryParse(widget.item?.expiresAt ?? '')?.toLocal() ?? DateTime.now().add(const Duration(days: 14));

  @override
  void dispose() {
    for (final c in [_title, _discount, _description]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final repo = sl<OfferRepository>();
    final end = DateTime(_expires.year, _expires.month, _expires.day, 23, 59).toUtc();
    final values = {
      'title': Sanitizer.singleLine(_title.text),
      'discount': double.parse(_discount.text.trim()),
      'description': Sanitizer.text(_description.text, maxLength: 500),
      'image': _image,
      'expires_at': end.toIso8601String(),
    };
    final me = context.me.id;
    widget.item == null ? await repo.create(values, actorId: me) : await repo.update(widget.item!.id, values, actorId: me);
  }

  @override
  Widget build(BuildContext context) => EditorScaffold(
        title: widget.item == null ? 'addOffer' : 'editOffer',
        onSave: _save,
        children: [
          ImageField(value: _image, onChanged: (v) => setState(() => _image = v)),
          AppTextField(controller: _title, label: 'title', maxLength: 120, validator: Validators.required),
          AppTextField(controller: _discount, label: 'discountPercent', keyboardType: TextInputType.number, maxLength: 3, validator: Validators.percent),
          OutlinedButton.icon(
            icon: const Icon(Icons.event_outlined),
            label: Text(context.tr('validUntil', {'d': Formatters.date(_expires.toIso8601String(), locale: context.langCode)})),
            onPressed: () async {
              final now = DateTime.now();
              final d = await showDatePicker(context: context, firstDate: now, lastDate: now.add(const Duration(days: 365)), initialDate: _expires.isBefore(now) ? now : _expires);
              if (d != null) setState(() => _expires = d);
            },
          ),
          AppTextField(controller: _description, label: 'description', maxLines: 3, maxLength: 500),
        ],
      );
}
