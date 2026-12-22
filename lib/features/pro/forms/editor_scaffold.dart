import 'package:flutter/material.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/utils/image_store.dart';
import '../../../core/utils/logger.dart';
import '../../../core/widgets/widgets.dart';

/// Common layout + save handling for every listing editor.
class EditorScaffold extends StatefulWidget {
  const EditorScaffold({super.key, required this.title, required this.onSave, required this.children});

  final String title;
  final Future<void> Function() onSave;
  final List<Widget> children;

  @override
  State<EditorScaffold> createState() => _EditorScaffoldState();
}

class _EditorScaffoldState extends State<EditorScaffold> {
  final _form = GlobalKey<FormState>();
  bool _saving = false;

  Future<void> _save() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);
    try {
      await widget.onSave();
      if (!mounted) return;
      showSnack(context, 'saved');
      Navigator.pop(context, true);
    } on AppException catch (e) {
      if (mounted) showSnack(context, e.message, error: true);
    } catch (e, s) {
      Log.e('Save failed', error: e, stack: s);
      if (mounted) showSnack(context, 'errorGeneric', error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(context.tr(widget.title))),
        body: FormBody(
          child: Form(
            key: _form,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              for (final w in widget.children) Padding(padding: const EdgeInsets.only(bottom: 14), child: w),
              const SizedBox(height: 8),
              PrimaryButton(label: 'save', loading: _saving, onPressed: _save),
            ]),
          ),
        ),
      );
}

/// Single image picker field.
class ImageField extends StatelessWidget {
  const ImageField({super.key, required this.value, required this.onChanged});
  final String? value;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () async {
        final p = await ImageStore.pickOne();
        if (p != null) onChanged(p);
      },
      child: Stack(children: [
        AspectRatio(aspectRatio: 16 / 9, child: AppImage(value, radius: 16, icon: Icons.add_photo_alternate_outlined)),
        if (value != null)
          PositionedDirectional(
            top: 6,
            end: 6,
            child: IconButton.filledTonal(tooltip: context.tr('remove'), icon: const Icon(Icons.close), onPressed: () => onChanged(null)),
          ),
        if (value == null)
          Positioned.fill(child: Center(child: Padding(padding: const EdgeInsets.only(top: 60), child: Text(context.tr('addPhoto'))))),
      ]),
    );
  }
}
