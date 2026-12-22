import 'package:flutter/material.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/widgets/widgets.dart';
import '../../../data/models/project.dart';

class ProjectDetailPage extends StatefulWidget {
  const ProjectDetailPage({super.key, required this.project});
  final Project project;

  @override
  State<ProjectDetailPage> createState() => _ProjectDetailPageState();
}

class _ProjectDetailPageState extends State<ProjectDetailPage> {
  int _page = 0;

  @override
  Widget build(BuildContext context) {
    final p = widget.project;
    final theme = Theme.of(context);
    final images = p.images.isEmpty ? <String?>[null] : p.images;
    return Scaffold(
      appBar: AppBar(title: Text(p.title)),
      body: ListView(children: [
        AspectRatio(
          aspectRatio: 4 / 3,
          child: Stack(children: [
            PageView.builder(
              itemCount: images.length,
              onPageChanged: (i) => setState(() => _page = i),
              itemBuilder: (_, i) => AppImage(images[i]),
            ),
            if (images.length > 1)
              Positioned(
                bottom: 10,
                left: 0,
                right: 0,
                child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  for (var i = 0; i < images.length; i++)
                    Container(
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(shape: BoxShape.circle, color: i == _page ? Colors.white : Colors.white54),
                    ),
                ]),
              ),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(p.title, style: theme.textTheme.headlineSmall),
            const SizedBox(height: 6),
            InfoRow(icon: Icons.location_on_outlined, text: p.location),
            InfoRow(icon: Icons.square_foot, text: p.surface.isEmpty ? '' : '${context.tr('surface')}: ${p.surface}'),
            const SizedBox(height: 14),
            Text(p.description, style: theme.textTheme.bodyLarge),
          ]),
        ),
      ]),
    );
  }
}
