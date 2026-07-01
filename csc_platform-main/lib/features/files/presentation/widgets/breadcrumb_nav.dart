import 'package:flutter/material.dart';
import '../bloc/files_state.dart';

/// Breadcrumb navigation widget for folder navigation
class BreadcrumbNav extends StatelessWidget {
  final List<BreadcrumbItem> breadcrumbs;
  final ValueChanged<int> onBreadcrumbTap;

  const BreadcrumbNav({
    super.key,
    required this.breadcrumbs,
    required this.onBreadcrumbTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 40,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: breadcrumbs.length,
        separatorBuilder: (context, index) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Icon(
            Icons.chevron_right,
            size: 20,
            color: Colors.grey[400],
          ),
        ),
        itemBuilder: (context, index) {
          final breadcrumb = breadcrumbs[index];
          final isLast = index == breadcrumbs.length - 1;

          return GestureDetector(
            onTap: isLast ? null : () => onBreadcrumbTap(index),
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: isLast
                      ? Theme.of(context).colorScheme.primary.withValues(alpha: 0.1)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (index == 0)
                      Icon(
                        Icons.folder_outlined,
                        size: 16,
                        color: isLast
                            ? Theme.of(context).colorScheme.primary
                            : Colors.grey[600],
                      ),
                    if (index == 0) const SizedBox(width: 4),
                    Text(
                      breadcrumb.name,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: isLast
                                ? Theme.of(context).colorScheme.primary
                                : Colors.grey[600],
                            fontWeight:
                                isLast ? FontWeight.w600 : FontWeight.normal,
                          ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
