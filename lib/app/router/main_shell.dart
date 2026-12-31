import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../shared/navigation/main_navigation_bar.dart';

class MainShell extends StatelessWidget {
  const MainShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: MainNavigationBar(
        currentIndex: navigationShell.currentIndex,
        enabledCount: navigationShell.route.branches.length,
        onSelected: (index) {
          navigationShell.goBranch(
            index,
            initialLocation: index == navigationShell.currentIndex,
          );
        },
      ),
    );
  }
}