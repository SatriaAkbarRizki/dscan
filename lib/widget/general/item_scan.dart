import 'package:dscan/widget/general/scan_thumbnail.dart';
import 'package:flutter/material.dart';

class ItemScanGeneral extends StatelessWidget {
  final String title;
  final String subtitle;
  final int pageCount;
  final String? imagePath;

  const ItemScanGeneral({
    super.key,
    required this.title,
    required this.subtitle,
    this.pageCount = 0,
    this.imagePath,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final pageLabel = '$pageCount page${pageCount == 1 ? '' : 's'}';

    return Row(
      children: [
        Container(
          width: 48,
          height: 64,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: cs.outlineVariant),
          ),
          clipBehavior: Clip.antiAlias,
          child: ScanThumbnail(imagePath: imagePath, height: 64),
        ),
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
