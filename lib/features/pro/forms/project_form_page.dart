import 'package:flutter/material.dart';

import '../../../app/di.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/security/sanitizer.dart';
import '../../../core/security/validators.dart';
import '../../../core/utils/image_store.dart';
import '../../../core/widgets/widgets.dart';
import '../../../data/models/project.dart';
import '../../../data/repositories/catalog_repositories.dart';
import '../../auth/session_x.dart';
import 'editor_scaffold.dart';

class ProjectFormPage extends StatefulWidget {
  const ProjectFormPage({super.key, this.item});
  final Project? item;
  @override
  State<ProjectFormPage> createState() => _ProjectFormPageState();
}

class _ProjectFormPageState extends State<ProjectFormPage> {
  late final _title = TextEditingController(text: widget.item?.title);
  late final _location = TextEditingController(text: widget.item?.location);
  late final _surface = TextEditingController(text: widget.item?.surface);
  late final _description = TextEditingController(text: widget.item?.description);
  late final List<String> _images = [...?widget.item?.images];

  @override
  void dispose() {
    for (final c in [_title, _location, _surface, _description]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final repo = sl<ProjectRepository>();
    final p = Project(
      id: '',
      ownerId: '',
      title: Sanitizer.singleLine(_title.text),
      location: Sanitizer.singleLine(_location.text, maxLength: 80),
      surface: Sanitizer.singleLine(_surface.text, maxLength: 30),
      description: Sanitizer.text(_description.text, maxLength: 2000),
      images: _images,
    );
    final values = p.toMap()
      ..remove('id')
      ..remove('owner_id');
    final me = context.me.id;
    widget.item == null ? await repo.create(values, actorId: me) : await repo.update(widget.item!.id, values, actorId: me);
  }

  @override
  Widget build(BuildContext context) => EditorScaffold(
        title: widget.item == null ? 'addProject' : 'editProject',
        onSave: _save,
        children: [
          SizedBox(
            height: 110,
            child: ListView(scrollDirection: Axis.horizontal, children: [
              for (final img in _images)
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 8),
                  child: Stack(children: [
                    AppImage(img, width: 140, height: 110, radius: 12),
                    PositionedDirectional(
                      top: 2,
                      end: 2,
                      child: IconButton.filledTonal(
                        visualDensity: VisualDensity.compact,
                        tooltip: context.tr('remove'),
                        icon: const Icon(Icons.close, size: 16),
                        onPressed: () => setState(() => _images.remove(img)),
                      ),
                    ),
                  ]),
                ),
              if (_images.length < 10)
                InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () async {
                    final picked = await ImageStore.pickMany();
                    setState(() => _images.addAll(picked.take(10 - _images.length)));
                  },
                  child: Container(
                    width: 110,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.4)),
                    ),
                    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      const Icon(Icons.add_photo_alternate_outlined),
                      Text(context.tr('addPhotos'), textAlign: TextAlign.center),
                    ]),
                  ),
                ),
            ]),
          ),
          AppTextField(controller: _title, label: 'title', maxLength: 120, validator: Validators.required),
          AppTextField(controller: _location, label: 'location', icon: Icons.location_on_outlined, maxLength: 80),
          AppTextField(controller: _surface, label: 'surface', icon: Icons.square_foot, maxLength: 30),
          AppTextField(controller: _description, label: 'description', maxLines: 5, maxLength: 2000),
        ],
      );
}
