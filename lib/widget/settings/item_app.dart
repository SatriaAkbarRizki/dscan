import 'package:dscan/model/app_theme.dart';
import 'package:dscan/riverpod/settings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class ItemAppScreen extends ConsumerWidget {
  const ItemAppScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeColor = ref.watch(themeColorProvider);

    return Card(
      elevation: 2,
      child: Column(
        children: [
          ListTile(
            contentPadding: const EdgeInsets.only(left: 10, right: 10),
            leading: const Icon(
              Icons.notifications_outlined,
              size: 22,
              color: Color(0xFF334E68),
            ),
            title: Text(
              "Notifications",
              style: Theme.of(context).textTheme.labelMedium,
            ),
            trailing: Switch(
              value: true,
              padding: const EdgeInsets.all(0),
              activeTrackColor: Theme.of(context).primaryColor,
              onChanged: (value) {},
            ),
          ),
          ListTile(
            contentPadding: const EdgeInsets.only(left: 10, right: 10),
            leading: const Icon(
              Icons.style_outlined,
              size: 22,
              color: Color(0xFF334E68),
            ),
            title: Text(
              "Theme",
              style: Theme.of(context).textTheme.labelMedium,
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(
                    color: themeColor.color,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  themeColor.label,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const Icon(Icons.chevron_right, color: Colors.grey),
              ],
            ),
            onTap: () => _showThemeColorPicker(context, ref, themeColor),
          ),
          ListTile(
            contentPadding: const EdgeInsets.only(left: 10, right: 10),
            leading: const Icon(
              Icons.monetization_on_outlined,
              size: 22,
              color: Color(0xFF334E68),
            ),
            title: Text(
              "You like?, donate me :)",
              style: Theme.of(context).textTheme.labelMedium,
            ),
            trailing: const SizedBox(
              width: 50,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [Icon(Icons.chevron_right, color: Colors.grey)],
              ),
            ),
            onTap: () {},
          ),
        ],
      ),
    );
  }

  void _showThemeColorPicker(
    BuildContext context,
    WidgetRef ref,
    AppThemeColor selected,
  ) {
    final notifier = ref.read(themeColorProvider.notifier);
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
                  'Theme Color',
                  style: Theme.of(sheetContext).textTheme.titleSmall,
                ),
              ),
            ),
            for (final color in AppThemeColor.values)
              ListTile(
                leading: Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    color: color.color,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                ),
                title: Text(
                  color.label,
                  style: Theme.of(sheetContext).textTheme.labelMedium,
                ),
                trailing: color == selected
                    ? Icon(
                        Icons.check,
                        color: Theme.of(sheetContext).primaryColor,
                      )
                    : null,
                onTap: () {
                  notifier.setThemeColor(color);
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
