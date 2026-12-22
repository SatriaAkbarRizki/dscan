import 'package:dscan/widget/general/scan_thumbnail.dart';
import 'package:flutter/material.dart';

class ItemScanGeneral extends StatelessWidget {
  final String title;
  final String subtitle;
  final int pageCount;
  final String? imagePath;
  final int? heroDocumentId;
  final List<String>? heroPagePaths;

  const ItemScanGeneral({
    super.key,
    required this.title,
    required this.subtitle,
    this.pageCount = 0,
    this.imagePath,
    this.heroDocumentId,
    this.heroPagePaths,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final pageLabel = '$pageCount page${pageCount == 1 ? '' : 's'}';
    final paths = heroPagePaths ?? const <String>[];
    final useHero = heroDocumentId != null && paths.isNotEmpty;

    final thumbnail = Container(
      width: 48,
      height: 64,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: cs.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: useHero
          ? Stack(
              fit: StackFit.expand,
              children: [
                for (var i = paths.length - 1; i >= 0; i--)
                  Positioned.fill(
                    child: Hero(
                      tag: documentPageHeroTag(heroDocumentId!, i + 1),
                      flightShuttleBuilder:
                          (flightContext, animation, direction, from, to) =>
                              scanHeroFlightShuttle(
                                flightContext,
                                animation,
                                direction,
                                from,
                                to,
                                paths[i],
                              ),
                      child: i == 0
                          ? ScanThumbnail(imagePath: paths[i], height: 64)
                          : const SizedBox.expand(),
                    ),
                  ),
              ],
            )
          : ScanThumbnail(imagePath: imagePath, height: 64),
    );

    return Row(
      children: [
        thumbnail,
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.titleMedium?.copyWith(color: cs.onSurface),
              ),
              const SizedBox(height: 4),
              Text(
                '$pageLabel • $subtitle',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.labelSmall?.copyWith(
                  color: cs.onSurfaceVariant,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Icon(Icons.chevron_right, size: 20, color: cs.onSurfaceVariant),
      ],
    );
  }
}
