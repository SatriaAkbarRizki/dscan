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
            const Icon(Icons.search),
            Expanded(
              child: TextField(
                controller: _controller,
                onChanged: (value) {
                  widget.onChanged?.call(value);
                  setState(() {});
                },
                style: Theme.of(context).textTheme.labelMedium,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: "Search recent scans",
                  hintStyle: Theme.of(context).textTheme.labelMedium,
                  border: InputBorder.none,
                ),
              ),
            ),
            if (_controller.text.isNotEmpty)
              IconButton(
                tooltip: 'Clear search',
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                icon: const Icon(Icons.close, size: 20),
                onPressed: _clear,
              ),
          ],
        ),
      ),
    );
  }
}
