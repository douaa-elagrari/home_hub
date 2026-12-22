import 'package:flutter/material.dart';

import '../../../app/di.dart';
import '../../../core/security/sanitizer.dart';
import '../../../core/security/validators.dart';
import '../../../core/widgets/widgets.dart';
import '../../../data/models/document.dart';
import '../../../data/repositories/catalog_repositories.dart';
import '../../auth/session_x.dart';
import 'editor_scaffold.dart';

class DocumentFormPage extends StatefulWidget {
  const DocumentFormPage({super.key, this.item});
  final DocumentItem? item;
  @override
  State<DocumentFormPage> createState() => _DocumentFormPageState();
}

class _DocumentFormPageState extends State<DocumentFormPage> {
  late final _title = TextEditingController(text: widget.item?.title);
  late final _link = TextEditingController(text: widget.item?.link);
  late final _description = TextEditingController(text: widget.item?.description);
  late String? _image = widget.item?.image;

  @override
  void dispose() {
    for (final c in [_title, _link, _description]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final repo = sl<DocumentRepository>();
    final values = {
      'title': Sanitizer.singleLine(_title.text),
      'link': _link.text.trim(),
      'description': Sanitizer.text(_description.text, maxLength: 500),
      'image': _image,
    };
    final me = context.me.id;
    widget.item == null ? await repo.create(values, actorId: me) : await repo.update(widget.item!.id, values, actorId: me);
  }

  @override
  Widget build(BuildContext context) => EditorScaffold(
        title: widget.item == null ? 'addDocument' : 'editDocument',
        onSave: _save,
        children: [
          ImageField(value: _image, onChanged: (v) => setState(() => _image = v)),
          AppTextField(controller: _title, label: 'title', maxLength: 120, validator: Validators.required),
          AppTextField(controller: _link, label: 'documentLink', icon: Icons.link, keyboardType: TextInputType.url, maxLength: 500, validator: Validators.httpsUrl),
          AppTextField(controller: _description, label: 'description', maxLines: 3, maxLength: 500),
        ],
      );
}
