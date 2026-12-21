import 'package:dscan/model/scan_settings.dart';
import 'package:dscan/riverpod/settings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class ItemScanningSettings extends ConsumerWidget {
  const ItemScanningSettings({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(scanSettingsProvider);
    final notifier = ref.read(scanSettingsProvider.notifier);

    return Card(
      elevation: 2,
      child: Column(
        children: [
          ListTile(
            contentPadding: EdgeInsets.only(left: 10, right: 10),
            leading: const Icon(
              Icons.document_scanner_outlined,
              size: 22,
              color: Color(0xFF334E68),
            ),
            title: Text(
              "Auto-capture",
              style: Theme.of(context).textTheme.labelMedium,
            ),
            subtitle: Text(
              "Automatically detect and scan",
              style: Theme.of(context).textTheme.bodySmall,
            ),
            trailing: Switch(
              value: settings.autoCapture,
              padding: EdgeInsets.all(0),
              activeTrackColor: Theme.of(context).primaryColor,
              onChanged: (value) => notifier.setAutoCapture(value),
            ),
          ),
          ListTile(
            contentPadding: EdgeInsets.only(left: 10, right: 10),
            leading: const Icon(
              Icons.high_quality_outlined,
              size: 22,
              color: Color(0xFF334E68),
            ),
            title: Text(
              "Quality",
              style: Theme.of(context).textTheme.labelMedium,
            ),
            subtitle: Text(
              "Affects scanned document output",
              style: Theme.of(context).textTheme.bodySmall,
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  settings.quality.label,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const Icon(Icons.chevron_right, color: Colors.grey),
              ],
            ),
            onTap: () =>
                _showQualityPicker(context, notifier, settings.quality),
          ),
        ],
      ),
    );
  }

  void _showQualityPicker(
    BuildContext context,
    ScanSettingsNotifier notifier,
    ScanQuality selected,
  ) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(top: 12, bottom: 8),
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Scan Quality',
                  style: Theme.of(sheetContext).textTheme.titleSmall,
                ),
              ),
            ),
            for (final quality in ScanQuality.values)
              ListTile(
                leading: Icon(
                  quality == selected
                      ? Icons.radio_button_checked
                      : Icons.radio_button_unchecked,
                  color: quality == selected
                      ? Theme.of(sheetContext).primaryColor
                      : Colors.grey,
                ),
                title: Text(
                  quality.label,
                  style: Theme.of(sheetContext).textTheme.labelMedium,
                ),
                subtitle: Text(
                  quality.description,
                  style: Theme.of(sheetContext).textTheme.bodySmall,
                ),
                onTap: () {
                  notifier.setQuality(quality);
                  Navigator.pop(sheetContext);
                },
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}
