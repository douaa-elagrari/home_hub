import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Displays an image from a bundled asset, an https URL or a local file,
/// with a neutral placeholder when missing or broken.
class AppImage extends StatelessWidget {
  const AppImage(this.source, {super.key, this.width, this.height, this.fit = BoxFit.cover, this.radius = 0, this.icon = Icons.image_outlined});

  final String? source;
  final double? width;
  final double? height;
  final BoxFit fit;
  final double radius;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final placeholder = Container(
      width: width,
      height: height,
      color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.08),
      alignment: Alignment.center,
      child: Icon(icon, color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.5)),
    );
    final src = source;
    Widget img;
    Widget err(BuildContext _, Object _, StackTrace? _) => placeholder;
    if (src == null || src.isEmpty) {
      img = placeholder;
    } else if (src.startsWith('assets/')) {
      img = Image.asset(src, width: width, height: height, fit: fit, errorBuilder: err);
    } else if (src.startsWith('https://')) {
      img = Image.network(src, width: width, height: height, fit: fit, errorBuilder: err);
    } else if (!kIsWeb) {
      img = Image.file(File(src), width: width, height: height, fit: fit, errorBuilder: err);
    } else {
      img = placeholder;
    }
    return radius == 0 ? img : ClipRRect(borderRadius: BorderRadius.circular(radius), child: img);
  }
}

class AppAvatar extends StatelessWidget {
  const AppAvatar({super.key, this.image, required this.name, this.radius = 24, this.background});

  final String? image;
  final String name;
  final double radius;
  final Color? background;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    if (image != null && image!.isNotEmpty) {
      return ClipOval(child: AppImage(image, width: radius * 2, height: radius * 2, icon: Icons.person));
    }
    final initials = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).take(2).map((p) => p[0].toUpperCase()).join();
    return CircleAvatar(
      radius: radius,
      backgroundColor: background ?? scheme.primary.withValues(alpha: 0.12),
      child: Text(initials.isEmpty ? '?' : initials,
          style: TextStyle(color: scheme.primary, fontWeight: FontWeight.w800, fontSize: radius * 0.7)),
    );
  }
}
