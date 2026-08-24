import 'dart:io';

import 'package:flutter/material.dart';

class ScanThumbnail extends StatelessWidget {
  final String? imagePath;
  final double? width;
  final double height;

  const ScanThumbnail({
    super.key,
    required this.imagePath,
    this.width,
    required this.height,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      color: Colors.grey[300],
      child: imagePath == null
          ? _fallback(context)
          : Image.file(
              File(imagePath!),
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => _fallback(context),
            ),
    );
  }

  Widget _fallback(BuildContext context) => Icon(
        Icons.description_outlined,
        size: 32,
        color: Colors.grey[500],
      );
}

String formatScanDate(DateTime date) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(date.year, date.month, date.day);
  final difference = today.difference(day).inDays;
  if (difference == 0) return 'Today';
  if (difference == 1) return 'Yesterday';
  return '${date.day}/${date.month}/${date.year}';
}
