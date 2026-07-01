import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_colors.dart';

/// Main page with bottom navigation shell
class MainPage extends StatelessWidget {
  final Widget child;

  const MainPage({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: child,
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 20,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            child: NavigationBar(
              elevation: 0,
              backgroundColor: Colors.transparent,
              indicatorColor: AppColors.primary.withValues(alpha: 0.12),
              height: 65,
              labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
              selectedIndex: _getSelectedIndex(context),
              onDestinationSelected: (index) => _onDestinationSelected(context, index),
              destinations: [
                NavigationDestination(
                  icon: Icon(Icons.home_outlined, color: Colors.grey.shade500),
                  selectedIcon: Icon(Icons.home_rounded, color: AppColors.primary),
                  label: 'Home',
                ),
                NavigationDestination(
                  icon: Icon(Icons.campaign_outlined, color: Colors.grey.shade500),
                  selectedIcon: Icon(Icons.campaign_rounded, color: AppColors.primary),
                  label: 'News',
                ),
                NavigationDestination(
                  icon: Icon(Icons.event_outlined, color: Colors.grey.shade500),
                  selectedIcon: Icon(Icons.event_rounded, color: AppColors.primary),
                  label: 'Events',
                ),
                NavigationDestination(
                  icon: Icon(Icons.how_to_vote_outlined, color: Colors.grey.shade500),
                  selectedIcon: Icon(Icons.how_to_vote_rounded, color: AppColors.primary),
                  label: 'Vote',
                ),
                NavigationDestination(
                  icon: Icon(Icons.person_outline, color: Colors.grey.shade500),
                  selectedIcon: Icon(Icons.person_rounded, color: AppColors.primary),
                  label: 'Profile',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  int _getSelectedIndex(BuildContext context) {
    final location = GoRouterState.of(context).matchedLocation;
    
    if (location.startsWith('/home')) return 0;
    if (location.startsWith('/announcements')) return 1;
    if (location.startsWith('/events')) return 2;
    if (location.startsWith('/elections')) return 3;
    if (location.startsWith('/profile')) return 4;
    
    return 0;
  }

  void _onDestinationSelected(BuildContext context, int index) {
    switch (index) {
      case 0:
        context.go(Routes.home);
        break;
      case 1:
        context.go(Routes.announcements);
        break;
      case 2:
        context.go(Routes.events);
        break;
      case 3:
        context.go(Routes.elections);
        break;
      case 4:
        context.go(Routes.profile);
        break;
    }
  }
}
