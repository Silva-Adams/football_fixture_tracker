import 'package:material_ui/material_ui.dart';

/// Team crest or competition emblem from a URL, with a neutral placeholder
/// while loading and when the image is missing or fails to load.
class TeamCrest extends StatelessWidget {
  const TeamCrest({super.key, required this.url, this.size = 28});

  final String? url;
  final double size;

  @override
  Widget build(BuildContext context) {
    final placeholder = Icon(
      Icons.shield_outlined,
      size: size * 0.85,
      color: Theme.of(context).colorScheme.outline,
    );

    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: size,
        child: url == null || url!.isEmpty
            ? placeholder
            : Image.network(
                url!,
                fit: BoxFit.contain,
                // Decode at display size rather than full resolution.
                cacheWidth:
                    (size * MediaQuery.devicePixelRatioOf(context)).round(),
                errorBuilder: (_, _, _) => placeholder,
                frameBuilder: (_, child, frame, wasSync) =>
                    wasSync || frame != null ? child : placeholder,
              ),
      ),
    );
  }
}
