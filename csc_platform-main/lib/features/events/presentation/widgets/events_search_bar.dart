import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';

/// Search bar widget for events
class EventsSearchBar extends StatefulWidget {
  final Function(String) onSearch;
  final String? initialQuery;

  const EventsSearchBar({
    super.key,
    required this.onSearch,
    this.initialQuery,
  });

  @override
  State<EventsSearchBar> createState() => _EventsSearchBarState();
}

class _EventsSearchBarState extends State<EventsSearchBar> {
  late final TextEditingController _controller;
  bool _isFocused = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialQuery);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.grey.shade50,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: _isFocused 
                ? AppColors.primary.withValues(alpha: 0.3)
                : Colors.grey.shade200,
            width: _isFocused ? 2 : 1,
          ),
          boxShadow: _isFocused
              ? [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.08),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Focus(
          onFocusChange: (focused) => setState(() => _isFocused = focused),
          child: TextField(
            controller: _controller,
            decoration: InputDecoration(
              hintText: 'Search events...',
              hintStyle: TextStyle(color: Colors.grey.shade400),
              prefixIcon: Icon(
                Icons.search_rounded,
                color: _isFocused ? AppColors.primary : Colors.grey.shade400,
              ),
              suffixIcon: _controller.text.isNotEmpty
                  ? IconButton(
                      icon: Icon(
                        Icons.clear_rounded,
                        color: Colors.grey.shade500,
                      ),
                      onPressed: () {
                        _controller.clear();
                        widget.onSearch('');
                        setState(() {});
                      },
                    )
                  : null,
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 14,
              ),
            ),
            onChanged: (value) {
              setState(() {});
            },
            onSubmitted: widget.onSearch,
          ),
        ),
      ),
    );
  }
}
