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
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
    ),
    builder: (sheetContext) => Column(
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
        if (onRename != null)
          ListTile(
            leading: SvgPicture.asset('assets/icons/icon-edit.svg'),
            title: Text(
              'Rename',
              style: Theme.of(
                context,
              ).textTheme.labelSmall?.copyWith(fontSize: 12),
            ),
            onTap: () {
              Navigator.pop(sheetContext);
              onRename.call();
            },
          ),
        if (onRename != null && (onShare != null || onDelete != null))
          Divider(height: 1, indent: 16, endIndent: 16),
        if (onShare != null)
          ListTile(
            leading: SvgPicture.asset('assets/icons/icon-share.svg'),
            title: Text(
              'Share',
              style: Theme.of(
                sheetContext,
              ).textTheme.labelSmall?.copyWith(fontSize: 12),
            ),
            onTap: () {
              Navigator.pop(sheetContext);
              onShare.call();
            },
          ),
        if (onShare != null && onDelete != null)
          Divider(height: 1, indent: 16, endIndent: 16),
        if (onDelete != null)
          ListTile(
            leading: SvgPicture.asset(
              'assets/icons/icon-remove.svg',
              colorFilter: ColorFilter.mode(Colors.red, BlendMode.srcIn),
            ),
            title: Text(
              'Delete',
              style: Theme.of(
                context,
              ).textTheme.labelSmall?.copyWith(fontSize: 12, color: Colors.red),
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
}

void showRenameDialog(
  BuildContext context, {
  String initialName = '',
  ValueChanged<String>? onSave,
}) {
  final TextEditingController renameController =
      TextEditingController(text: initialName);

  showDialog(
    context: context,

    builder: (dialogContext) => AlertDialog(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      title: Text(
        'Rename Document',
        style: Theme.of(context).textTheme.titleSmall,
      ),

      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext),
          child: Text(
            'Cancel',
            style: Theme.of(
              context,
            ).textTheme.labelSmall?.copyWith(fontSize: 12),
          ),
        ),
        TextButton(
          onPressed: () {
            Navigator.pop(dialogContext);
            onSave?.call(renameController.text);
          },
          child: Text(
            'Save',
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              fontSize: 12,
              color: Theme.of(context).primaryColor,
            ),
          ),
        ),
      ],

      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(20.0)),
      ),
      content: Builder(
        builder: (context) {
          return SizedBox(
            width: 500,
            child: TextField(
              controller: renameController,
              autofocus: true,
              decoration: InputDecoration(
                hintText: 'Enter file name',
                border: OutlineInputBorder(),
                focusedBorder: OutlineInputBorder(
                  borderSide: BorderSide(color: Theme.of(context).primaryColor),
                ),
                enabledBorder: OutlineInputBorder(
                  borderSide: BorderSide(color: Theme.of(context).primaryColor),
                ),
              ),
            ),
          );
        },
      ),
    ),
  );
}

void showDeleteDialog(
  BuildContext context, {
  VoidCallback? onDelete,
  String message = 'Delete document scan',
}) {
  showDialog(
    context: context,

    builder: (dialogContext) => AlertDialog(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      title: Text(
        'Are you sure?',
        style: Theme.of(context).textTheme.titleSmall,
      ),

      content: Builder(
        builder: (context) {
          return SizedBox(
            width: 500,
            child: Text(
              message,
              style: Theme.of(
                context,
              ).textTheme.labelSmall?.copyWith(fontSize: 12),
            ),
          );
        },
      ),

      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext),
          child: Text(
            'Cancel',
            style: Theme.of(
              context,
            ).textTheme.labelSmall?.copyWith(fontSize: 12),
          ),
        ),
        TextButton(
          onPressed: () {
            Navigator.pop(dialogContext);
            onDelete?.call();
          },
          style: ButtonStyle(
            overlayColor: WidgetStatePropertyAll(const Color(0xffffe5d9)),
          ),
          child: Text(
            'Delete',
            style: Theme.of(
              context,
            ).textTheme.labelSmall?.copyWith(fontSize: 12, color: Colors.red),
          ),
        ),
      ],

      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(20.0)),
      ),
    ),
  );
}

Future<bool?> showScanAgainDialog(BuildContext context) {
  return showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      title: Text(
        'Scanning successful!',
        style: Theme.of(context).textTheme.titleSmall,
      ),
      content: Text(
        'Document saved. Do you want to scan again? '
        'New pages will be added to this document.',
        style: Theme.of(context).textTheme.bodySmall,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: Text(
            'No, done',
            style: Theme.of(
              context,
            ).textTheme.labelSmall?.copyWith(fontSize: 12),
          ),
        ),
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, true),
          child: Text(
            'Yes, scan again',
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              fontSize: 12,
              color: Theme.of(context).primaryColor,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(20.0)),
      ),
    ),
  );
}
