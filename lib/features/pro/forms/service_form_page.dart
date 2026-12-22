import 'package:flutter/material.dart';

import '../../../app/di.dart';
import '../../../core/security/sanitizer.dart';
import '../../../core/security/validators.dart';
import '../../../core/widgets/widgets.dart';
import '../../../data/models/service_item.dart';
import '../../../data/repositories/catalog_repositories.dart';
import '../../auth/session_x.dart';
import 'editor_scaffold.dart';

class ServiceFormPage extends StatefulWidget {
  const ServiceFormPage({super.key, this.item});
  final ServiceItem? item;
  @override
  State<ServiceFormPage> createState() => _ServiceFormPageState();
}

class _ServiceFormPageState extends State<ServiceFormPage> {
  late final _title = TextEditingController(text: widget.item?.title);
  late final _category = TextEditingController(text: widget.item?.category);
  late final _price = TextEditingController(text: widget.item == null ? '' : widget.item!.price.toStringAsFixed(0));
  late final _description = TextEditingController(text: widget.item?.description);

  @override
  void dispose() {
    for (final c in [_title, _category, _price, _description]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final repo = sl<ServiceRepository>();
    final values = {
      'title': Sanitizer.singleLine(_title.text),
      'category': Sanitizer.singleLine(_category.text, maxLength: 40),
      'price': double.parse(_price.text.trim().replaceAll(',', '.')),
      'description': Sanitizer.text(_description.text, maxLength: 1000),
    };
    final me = context.me.id;
    widget.item == null ? await repo.create(values, actorId: me) : await repo.update(widget.item!.id, values, actorId: me);
  }

  @override
  Widget build(BuildContext context) => EditorScaffold(
        title: widget.item == null ? 'addService' : 'editService',
        onSave: _save,
        children: [
          AppTextField(controller: _title, label: 'title', maxLength: 120, validator: Validators.required),
          AppTextField(controller: _category, label: 'category', maxLength: 40, validator: Validators.required),
          AppTextField(controller: _price, label: 'priceDzd', keyboardType: const TextInputType.numberWithOptions(decimal: true), maxLength: 12, validator: Validators.price),
          AppTextField(controller: _description, label: 'description', maxLines: 5, maxLength: 1000),
        ],
      );
}
