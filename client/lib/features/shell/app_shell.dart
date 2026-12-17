import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../auth/auth_state.dart';
import '../dashboard/dashboard_screen.dart';
import '../placeholder/placeholder_screen.dart';
import '../progress_payments/progress_payments_screen.dart';
import '../projects/projects_screen.dart';
import 'nav_items.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _selected = 0;

  Widget _pageFor(int index) {
    switch (navItems[index].label) {
      case 'Gösterge Paneli':
        return const DashboardScreen();
      case 'Projeler':
        return const ProjectsScreen();
      case 'Hakediş':
        return const ProgressPaymentsScreen();
      default:
        return PlaceholderScreen(title: navItems[index].label);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthState>().currentUser;
    final isNarrow = MediaQuery.of(context).size.width < 900;

    final sidebar = _Sidebar(
      selected: _selected,
      onSelect: (i) => setState(() => _selected = i),
      userLabel: user?.fullName ?? user?.username ?? '',
      companyLabel: user?.companyName,
    );

    if (isNarrow) {
      return Scaffold(
        appBar: AppBar(title: Text(navItems[_selected].label)),
        drawer: Drawer(child: sidebar),
        body: _pageFor(_selected),
      );
    }

    return Scaffold(
      body: Row(
        children: [
          SizedBox(width: 260, child: sidebar),
          const VerticalDivider(width: 1),
          Expanded(child: _pageFor(_selected)),
        ],
      ),
    );
  }
}

class _Sidebar extends StatelessWidget {
  const _Sidebar({
    required this.selected,
    required this.onSelect,
    required this.userLabel,
    required this.companyLabel,
  });

  final int selected;
  final ValueChanged<int> onSelect;
  final String userLabel;
  final String? companyLabel;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppTheme.sidebarBg,
      child: Column(
        children: [
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppTheme.primary,
                  borderRadius: BorderRadius.circular(8),
                ),
                alignment: Alignment.center,
                child: const Text('EY', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              ),
              const SizedBox(width: 10),
              const Text(
                'Eska Yapı',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
              ),
            ],
          ),
          const SizedBox(height: 24),
          const Divider(color: Color(0xFF1F2937), height: 1),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: navItems.length,
              itemBuilder: (context, index) {
                final item = navItems[index];
                final isActive = index == selected;
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                  child: Material(
                    color: isActive ? AppTheme.sidebarBgActive : Colors.transparent,
                    borderRadius: BorderRadius.circular(8),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(8),
                      onTap: () => onSelect(index),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                        child: Row(
                          children: [
                            Icon(item.icon, size: 19, color: isActive ? Colors.white : const Color(0xFF9CA3AF)),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                item.label,
                                style: TextStyle(
                                  color: isActive ? Colors.white : const Color(0xFF9CA3AF),
                                  fontSize: 13.5,
                                  fontWeight: isActive ? FontWeight.w600 : FontWeight.normal,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const Divider(color: Color(0xFF1F2937), height: 1),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                const CircleAvatar(
                  radius: 16,
                  backgroundColor: AppTheme.primary,
                  child: Icon(Icons.person, size: 18, color: Colors.white),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        userLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600),
                      ),
                      if (companyLabel != null && companyLabel!.isNotEmpty)
                        Text(
                          companyLabel!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Color(0xFF9CA3AF), fontSize: 11.5),
                        ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Çıkış yap',
                  icon: const Icon(Icons.logout, size: 18, color: Color(0xFF9CA3AF)),
                  onPressed: () => context.read<AuthState>().logout(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
