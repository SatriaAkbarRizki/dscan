import 'package:flutter/material.dart';

class SearchBoxRecent extends StatelessWidget {
  final ValueChanged<String>? onChanged;

  const SearchBoxRecent({super.key, this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: 50,
      decoration: BoxDecoration(
        color: Colors.grey[200],
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Row(
          spacing: 10,
          mainAxisAlignment: MainAxisAlignment.start,
          children: [
            Icon(Icons.search),
            Expanded(
              child: TextField(
                onChanged: onChanged,
                style: Theme.of(context).textTheme.labelMedium,
                decoration: InputDecoration(
                  hintText: "Search recent scans",
                  hintStyle: Theme.of(context).textTheme.labelMedium,
                  border: InputBorder.none,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
