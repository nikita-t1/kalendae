import '../palette.dart';
import 'package:material_ui/material_ui.dart';
import '../event_keywords.dart';

final _words = RegExp(r'[\p{L}\p{M}\p{N}]+', unicode: true);

String? eventArt(String title) {
  for (final word in _words.allMatches(title.toLowerCase())) {
    final image = eventKeywords[word[0]];
    if (image != null) return image;
  }
  return null;
}

class EventArt extends StatelessWidget {
  const EventArt(this.name, {super.key, this.banner = false});

  final String name;
  final bool banner;

  static Widget? thumbnail(String title) {
    final image = eventArt(title);
    return image == null ? null : EventArt(image);
  }

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(Palette.radiusControl),
    child: SizedBox(
      width: banner ? double.infinity : 52,
      height: banner ? null : 40,
      child: Image.asset(
        'assets/event-art/$name.webp',
        fit: BoxFit.cover,
        excludeFromSemantics: true,
        gaplessPlayback: true,
      ),
    ),
  );
}
