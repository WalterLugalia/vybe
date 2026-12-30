import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text_styles.dart';

class NavDestination {
  const NavDestination({required this.label, required this.icon});

  final String label;
  final IconData icon;
}

const List<NavDestination> mainDestinations = [
  NavDestination(label: 'Discover', icon: Icons.home_outlined),
  NavDestination(label: 'Circles', icon: Icons.radio_button_checked),
  NavDestination(label: 'Create', icon: Icons.add),
  NavDestination(label: 'Missions', icon: Icons.auto_awesome_outlined),
  NavDestination(label: 'Profile', icon: Icons.person_outline),
];

class MainNavigationBar extends StatelessWidget {
  const MainNavigationBar({
    super.key,
    required this.currentIndex,
    required this.enabledCount,
    required this.onSelected,
  });

  final int currentIndex;
  final int enabledCount;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.background,
        border: Border(top: BorderSide(color: AppColors.navBorder)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(7, 10, 7, 8),
          child: Row(
            children: [
              for (var i = 0; i < mainDestinations.length; i++)
                Expanded(
                  child: _NavItem(
                    destination: mainDestinations[i],
                    selected: i == currentIndex,
                    enabled: i < enabledCount,
                    onTap: () => onSelected(i),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.destination,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  final NavDestination destination;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.navActive : AppColors.navInactive;

    return Semantics(
      button: true,
      selected: selected,
      enabled: enabled,
      label: destination.label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: enabled ? onTap : null,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(destination.icon, size: 20, color: color),
            const SizedBox(height: 6),
            Text(
              destination.label,
              maxLines: 1,
              style: AppTextStyles.label.copyWith(fontSize: 10, color: color),
            ),
          ],
        ),
      ),
    );
  }
}