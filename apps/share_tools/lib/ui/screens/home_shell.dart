import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_tools_ui/share_tools_ui.dart';

import '../../state/auth_controller.dart';
import '../../state/requests_controller.dart';
import '../../state/tools_controller.dart';
import 'add_edit_tool_screen.dart';
import 'explore_screen.dart';
import 'my_tools_screen.dart';
import 'profile_screen.dart';
import 'requests_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _selectedIndex = 0;
  String? _loadedKey;

  static const _screens = [
    ExploreScreen(),
    MyToolsScreen(),
    RequestsScreen(),
    ProfileScreen(),
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final profile = context.read<AuthController>().profile;
    if (profile != null) {
      final key = '${profile.id}:${profile.neighborhoodNormalized}';
      if (_loadedKey != key) {
        _loadedKey = key;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          context.read<ToolsController>().loadAll(profile);
          context.read<RequestsController>().loadAll(profile.id);
        });
      }
    }
  }

  void _openAddTool() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const AddEditToolScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final badgeCount = context.watch<RequestsController>().attentionBadgeCount;
    final isWide = MediaQuery.sizeOf(context).width >= 760;

    final body = IndexedStack(
      index: _selectedIndex,
      children: _screens,
    );

    if (isWide) {
      return Scaffold(
        body: Row(
          children: [
            Container(
              decoration: const BoxDecoration(
                color: AppColors.surface,
                border: Border(right: BorderSide(color: AppColors.border)),
              ),
              child: NavigationRail(
                backgroundColor: AppColors.surface,
                selectedIndex: _selectedIndex,
                extended: MediaQuery.sizeOf(context).width >= 1060,
                indicatorColor: AppColors.primaryLight,
                leading: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 16, 12, 12),
                  child: Column(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(
                          Icons.handyman_rounded,
                          color: Colors.white,
                          size: 24,
                        ),
                      ),
                      const SizedBox(height: 14),
                      FilledButton.icon(
                        onPressed: _openAddTool,
                        icon: const Icon(Icons.add_rounded, size: 18),
                        label: Text(
                          MediaQuery.sizeOf(context).width >= 1060
                              ? 'Share Tool'
                              : '',
                        ),
                        style: FilledButton.styleFrom(
                          padding: EdgeInsets.symmetric(
                            horizontal: MediaQuery.sizeOf(context).width >= 1060
                                ? 14
                                : 10,
                            vertical: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                onDestinationSelected: (index) {
                  setState(() => _selectedIndex = index);
                },
                destinations: [
                  const NavigationRailDestination(
                    icon: Icon(Icons.explore_outlined),
                    selectedIcon: Icon(Icons.explore_rounded),
                    label: Text('Explore'),
                  ),
                  const NavigationRailDestination(
                    icon: Icon(Icons.home_repair_service_outlined),
                    selectedIcon: Icon(Icons.home_repair_service_rounded),
                    label: Text('My Tools'),
                  ),
                  NavigationRailDestination(
                    icon: Badge(
                      isLabelVisible: badgeCount > 0,
                      backgroundColor: AppColors.accent,
                      label: Text('$badgeCount'),
                      child: const Icon(Icons.swap_horiz_rounded),
                    ),
                    selectedIcon: Badge(
                      isLabelVisible: badgeCount > 0,
                      backgroundColor: AppColors.accent,
                      label: Text('$badgeCount'),
                      child: const Icon(Icons.swap_horizontal_circle_rounded),
                    ),
                    label: const Text('Activity'),
                  ),
                  const NavigationRailDestination(
                    icon: Icon(Icons.person_outline_rounded),
                    selectedIcon: Icon(Icons.person_rounded),
                    label: Text('Profile'),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1080),
                  child: body,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      body: body,
      floatingActionButton: (_selectedIndex == 0 || _selectedIndex == 1)
          ? FloatingActionButton.extended(
              onPressed: _openAddTool,
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add_rounded),
              label: const Text(
                'Share Tool',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            )
          : null,
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: NavigationBar(
          selectedIndex: _selectedIndex,
          onDestinationSelected: (index) {
            setState(() => _selectedIndex = index);
          },
          destinations: [
            const NavigationDestination(
              icon: Icon(Icons.explore_outlined),
              selectedIcon: Icon(Icons.explore_rounded),
              label: 'Explore',
            ),
            const NavigationDestination(
              icon: Icon(Icons.home_repair_service_outlined),
              selectedIcon: Icon(Icons.home_repair_service_rounded),
              label: 'My Tools',
            ),
            NavigationDestination(
              icon: Badge(
                isLabelVisible: badgeCount > 0,
                backgroundColor: AppColors.accent,
                label: Text('$badgeCount'),
                child: const Icon(Icons.swap_horiz_rounded),
              ),
              selectedIcon: Badge(
                isLabelVisible: badgeCount > 0,
                backgroundColor: AppColors.accent,
                label: Text('$badgeCount'),
                child: const Icon(Icons.swap_horizontal_circle_rounded),
              ),
              label: 'Activity',
            ),
            const NavigationDestination(
              icon: Icon(Icons.person_outline_rounded),
              selectedIcon: Icon(Icons.person_rounded),
              label: 'Profile',
            ),
          ],
        ),
      ),
    );
  }
}
