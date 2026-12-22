import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'ids.dart';

/// Picks pictures and copies them into the app's private folder so they
/// survive cache clean-ups. Size and type are checked before accepting.
class ImageStore {
  const ImageStore._();

  static const _allowed = {'.jpg', '.jpeg', '.png', '.webp', '.heic'};
  static const maxBytes = 8 * 1024 * 1024;

  static Future<String?> pickOne() async {
    final list = await _pick(multi: false);
    return list.isEmpty ? null : list.first;
  }

  static Future<List<String>> pickMany() => _pick(multi: true);

  static Future<List<String>> _pick({required bool multi}) async {
    final picker = ImagePicker();
    final files = multi
        ? await picker.pickMultiImage(maxWidth: 1600, imageQuality: 85, limit: 10)
        : [?await picker.pickImage(source: ImageSource.gallery, maxWidth: 1600, imageQuality: 85)];
    final dir = Directory(p.join((await getApplicationDocumentsDirectory()).path, 'media'));
    if (!dir.existsSync()) dir.createSync(recursive: true);
    final out = <String>[];
    for (final f in files) {
      final ext = p.extension(f.path).toLowerCase();
      if (!_allowed.contains(ext) || await f.length() > maxBytes) continue;
      final target = p.join(dir.path, '${newId()}$ext');
      await File(f.path).copy(target);
      out.add(target);
    }
    return out;
  }
}
