import 'package:flutter/material.dart';

class AppBottomNavigationBar extends StatelessWidget {
  const AppBottomNavigationBar({
    super.key,
    required this.selectedIndex,
    required this.onDestinationSelected,
  });

  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return NavigationBar(
      height: 68,
      selectedIndex: selectedIndex,
      indicatorColor: Colors.transparent,
      onDestinationSelected: onDestinationSelected,
      destinations: [
        NavigationDestination(
          icon: Icon(Icons.home_outlined, color: colors.onSurfaceVariant),
          selectedIcon: Icon(Icons.home, color: colors.primary),
          label: 'Listas',
        ),
        NavigationDestination(
          icon: Icon(Icons.settings_outlined, color: colors.onSurfaceVariant),
          selectedIcon: Icon(Icons.settings, color: colors.primary),
          label: 'Configurações',
        ),
      ],
    );
  }
}
