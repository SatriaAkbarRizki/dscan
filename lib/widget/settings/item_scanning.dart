import 'package:dscan/model/scan_settings.dart';
import 'package:dscan/riverpod/settings.dart';
import 'package:dscan/widget/general/segmented_control.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class ItemScanningSettings extends ConsumerWidget {
  const ItemScanningSettings({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(scanSettingsProvider);
    final notifier = ref.read(scanSettingsProvider.notifier);
    final cs = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Text(
            'Capture',
            style: textTheme.labelMedium?.copyWith(color: cs.onSurfaceVariant),
          ),
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: cs.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: cs.outlineVariant),
          ),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () =>
                      notifier.setAutoCapture(!settings.autoCapture),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Auto-capture',
                              style: textTheme.bodyLarge?.copyWith(
                                color: cs.onSurface,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Automatically snap when document edges steady.',
                              style: textTheme.bodyMedium?.copyWith(
                                color: cs.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 16),
                      Switch(
                        value: settings.autoCapture,
                        onChanged: (value) => notifier.setAutoCapture(value),
                      ),
                    ],
                  ),
                ),
              ),
              Divider(height: 1, color: cs.outlineVariant),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Scan quality',
                            style: textTheme.bodyLarge?.copyWith(
                              color: cs.onSurface,
                            ),
                          ),
                        ),
                        Text(
                          '${settings.quality.label} (${settings.quality.dpiLabel})',
                          style: textTheme.labelSmall?.copyWith(
                            color: cs.primary,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    SegmentedControl<ScanQuality>(
                      options: const [
                        ScanQuality.high,
                        ScanQuality.medium,
                        ScanQuality.low,
                      ],
                      selected: settings.quality,
                      labelBuilder: (quality) => quality.label,
                      onChanged: (quality) => notifier.setQuality(quality),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
