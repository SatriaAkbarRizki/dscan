import 'package:flutter/material.dart';

class SearchBoxRecent extends StatefulWidget {
  final ValueChanged<String>? onChanged;

  const SearchBoxRecent({super.key, this.onChanged});

  @override
  State<SearchBoxRecent> createState() => _SearchBoxRecentState();
}

class _SearchBoxRecentState extends State<SearchBoxRecent> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _clear() {
    _controller.clear();
    widget.onChanged?.call('');
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      width: double.infinity,
      height: 48,
      decoration: BoxDecoration(
        color: cs.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: cs.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Row(
          children: [
            Icon(Icons.search, size: 20, color: cs.onSurfaceVariant),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                controller: _controller,
                onChanged: (value) {
                  widget.onChanged?.call(value);
                  setState(() {});
                },
                style: textTheme.bodyMedium?.copyWith(color: cs.onSurface),
                cursorColor: cs.primary,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  isDense: true,
                  contentPadding: EdgeInsets.zero,
                  hintText: 'Search recent scans',
                  hintStyle: textTheme.bodyMedium?.copyWith(
                    color: cs.onSurfaceVariant,
                  ),
                  border: InputBorder.none,
                ),
              ),
            ),
            if (_controller.text.isNotEmpty)
              IconButton(
                tooltip: 'Clear search',
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                visualDensity: VisualDensity.compact,
                icon: Icon(Icons.close, size: 20, color: cs.onSurfaceVariant),
                onPressed: _clear,
              ),
          ],
        ),
      ),
    );
  }
}
