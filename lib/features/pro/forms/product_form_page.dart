import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../app/di.dart';
import '../../../core/security/sanitizer.dart';
import '../../../core/security/validators.dart';
import '../../../core/widgets/widgets.dart';
import '../../../data/models/product.dart';
import '../../../data/repositories/catalog_repositories.dart';
import '../../auth/session_x.dart';
import 'editor_scaffold.dart';

class ProductFormPage extends StatefulWidget {
  const ProductFormPage({super.key, this.item});
  final Product? item;
  @override
  State<ProductFormPage> createState() => _ProductFormPageState();
}

class _ProductFormPageState extends State<ProductFormPage> {
  late final _name = TextEditingController(text: widget.item?.name);
  late final _category = TextEditingController(text: widget.item?.category);
  late final _price = TextEditingController(text: widget.item == null ? '' : widget.item!.price.toStringAsFixed(0));
  late final _stock = TextEditingController(text: '${widget.item?.stock ?? 1}');
  late final _description = TextEditingController(text: widget.item?.description);
  late String? _image = widget.item?.image;

  @override
  void dispose() {
    for (final c in [_name, _category, _price, _stock, _description]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final repo = sl<ProductRepository>();
    final values = {
      'name': Sanitizer.singleLine(_name.text),
      'category': Sanitizer.singleLine(_category.text, maxLength: 40),
      'price': double.parse(_price.text.trim().replaceAll(',', '.')),
      'stock': int.parse(_stock.text.trim()),
      'description': Sanitizer.text(_description.text, maxLength: 1000),
      'image': _image,
    };
    final me = context.me.id;
    widget.item == null ? await repo.create(values, actorId: me) : await repo.update(widget.item!.id, values, actorId: me);
  }

  @override
  Widget build(BuildContext context) => EditorScaffold(
        title: widget.item == null ? 'addProduct' : 'editProduct',
        onSave: _save,
        children: [
          ImageField(value: _image, onChanged: (v) => setState(() => _image = v)),
          AppTextField(controller: _name, label: 'name', maxLength: 120, validator: Validators.required),
          AppTextField(controller: _category, label: 'category', maxLength: 40, validator: Validators.required),
          AppTextField(controller: _price, label: 'priceDzd', keyboardType: const TextInputType.numberWithOptions(decimal: true), maxLength: 12, validator: Validators.price),
          AppTextField(controller: _stock, label: 'stock', keyboardType: TextInputType.number, maxLength: 6,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly], validator: Validators.required),
          AppTextField(controller: _description, label: 'description', maxLines: 5, maxLength: 1000),
        ],
      );
}
