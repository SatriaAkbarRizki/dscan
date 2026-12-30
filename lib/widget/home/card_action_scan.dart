import 'package:dscan/flow/ocr_flow.dart' show runOcrFromGallery;
import 'package:dscan/flow/scan_flow.dart' show runScan;
import 'package:dscan/riverpod/document.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class CardActionScanHome extends ConsumerWidget {
  const CardActionScanHome({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      children: [
        _ScanOptionCard(
          icon: Icons.photo_camera_outlined,
          highlighted: true,
          title: 'Scan with Camera',
          subtitle: 'Live viewfinder with auto-edge crop',
          onTap: () => runScan(context, ref, ScanSource.camera),
        ),
        const SizedBox(height: 12),
        _ScanOptionCard(
          icon: Icons.photo_library_outlined,
          highlighted: false,
          title: 'Scan by Image',
          subtitle: 'Import photos from your device gallery',
          onTap: () => runScan(context, ref, ScanSource.gallery),
        ),
        const SizedBox(height: 12),
        _ScanOptionCard(
          icon: Icons.text_fields,
          highlighted: false,
          title: 'OCR Text from Image',
          subtitle: 'Extract text without saving to documents',
          onTap: () => runOcrFromGallery(context, ref),
        ),
      ],
    );
  }
}

class _ScanOptionCard extends StatelessWidget {
  final IconData icon;
  final bool highlighted;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _ScanOptionCard({
    required this.icon,
    required this.highlighted,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Material(
      color: cs.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: cs.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: highlighted ? cs.primary : cs.surfaceContainer,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  icon,
                  size: 24,
                  color: highlighted ? cs.onPrimary : cs.primary,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: textTheme.titleMedium?.copyWith(
                        color: cs.onSurface,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: textTheme.bodyMedium?.copyWith(
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Icon(Icons.chevron_right, size: 20, color: cs.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }
}
