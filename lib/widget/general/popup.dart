import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';

void showItemActions(
  BuildContext context, {
  VoidCallback? onRename,
  VoidCallback? onDelete,
  VoidCallback? onShare,
}) {
  showModalBottomSheet(
    context: context,
    builder: (sheetContext) {
      final cs = Theme.of(sheetContext).colorScheme;
      final textTheme = Theme.of(sheetContext).textTheme;

      return SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(top: 12, bottom: 8),
              decoration: BoxDecoration(
                color: cs.outlineVariant,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            if (onRename != null)
              ListTile(
                leading: SvgPicture.asset(
                  'assets/icons/icon-edit.svg',
                  colorFilter: ColorFilter.mode(cs.onSurface, BlendMode.srcIn),
                ),
                title: Text(
                  'Rename',
                  style: textTheme.bodyLarge?.copyWith(color: cs.onSurface),
                ),
                onTap: () {
                  Navigator.pop(sheetContext);
                  onRename.call();
                },
              ),
            if (onRename != null && (onShare != null || onDelete != null))
              Divider(
                height: 1,
                indent: 16,
                endIndent: 16,
                color: cs.outlineVariant,
              ),
            if (onShare != null)
              ListTile(
                leading: SvgPicture.asset(
                  'assets/icons/icon-share.svg',
                  colorFilter: ColorFilter.mode(cs.onSurface, BlendMode.srcIn),
                ),
                title: Text(
                  'Share',
                  style: textTheme.bodyLarge?.copyWith(color: cs.onSurface),
                ),
                onTap: () {
                  Navigator.pop(sheetContext);
                  onShare.call();
                },
              ),
            if (onShare != null && onDelete != null)
              Divider(
                height: 1,
                indent: 16,
                endIndent: 16,
                color: cs.outlineVariant,
              ),
            if (onDelete != null)
              ListTile(
                leading: SvgPicture.asset(
                  'assets/icons/icon-remove.svg',
                  colorFilter: ColorFilter.mode(cs.error, BlendMode.srcIn),
                ),
                title: Text(
                  'Delete',
                  style: textTheme.bodyLarge?.copyWith(color: cs.error),
                ),
                onTap: () {
                  Navigator.pop(sheetContext);
                  showDeleteDialog(context, onDelete: onDelete);
                },
              ),
            const SizedBox(height: 8),
          ],
        ),
      );
    },
  );
}

void showRenameDialog(
  BuildContext context, {
  String initialName = '',
  ValueChanged<String>? onSave,
}) {
  final renameController = TextEditingController(text: initialName);

  showDialog(
    context: context,
    builder: (dialogContext) {
      final cs = Theme.of(dialogContext).colorScheme;
      final textTheme = Theme.of(dialogContext).textTheme;

      return AlertDialog(
        title: Text(
          'Rename Document',
          style: textTheme.titleLarge?.copyWith(color: cs.onSurface),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              onSave?.call(renameController.text);
            },
            child: const Text('Save'),
          ),
        ],
        content: SizedBox(
          width: 500,
          child: TextField(
            controller: renameController,
            autofocus: true,
            style: textTheme.bodyMedium?.copyWith(color: cs.onSurface),
            cursorColor: cs.primary,
            decoration: InputDecoration(
              hintText: 'Enter file name',
              hintStyle: textTheme.bodyMedium?.copyWith(
                color: cs.onSurfaceVariant,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(color: cs.outlineVariant),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(color: cs.outlineVariant),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(color: cs.primary, width: 2),
              ),
            ),
          ),
        ),
      );
    },
  );
}

void showDeleteDialog(
  BuildContext context, {
  VoidCallback? onDelete,
  String message = 'Delete document scan',
}) {
  showDialog(
    context: context,
    builder: (dialogContext) {
      final cs = Theme.of(dialogContext).colorScheme;
      final textTheme = Theme.of(dialogContext).textTheme;

      return AlertDialog(
        title: Text(
          'Are you sure?',
          style: textTheme.titleLarge?.copyWith(color: cs.onSurface),
        ),
        content: SizedBox(
          width: 500,
          child: Text(
            message,
            style: textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              onDelete?.call();
            },
            style: TextButton.styleFrom(foregroundColor: cs.error),
            child: const Text('Delete'),
          ),
        ],
      );
    },
  );
}

Future<bool?> showScanAgainDialog(BuildContext context) {
  return showDialog<bool>(
    context: context,
    builder: (dialogContext) {
      final cs = Theme.of(dialogContext).colorScheme;
      final textTheme = Theme.of(dialogContext).textTheme;

      return AlertDialog(
        title: Text(
          'Scanning successful!',
          style: textTheme.titleLarge?.copyWith(color: cs.onSurface),
        ),
        content: Text(
          'Document saved. Do you want to scan again? '
          'New pages will be added to this document.',
          style: textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('No, done'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Yes, scan again'),
          ),
        ],
      );
    },
  );
}
