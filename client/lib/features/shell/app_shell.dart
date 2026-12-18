import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/theme/theme_controller.dart';
import '../auth/auth_state.dart';
import '../budget/budget_screen.dart';
import '../contracts/contracts_screen.dart';
import '../customers/customers_screen.dart';
import '../dashboard/dashboard_screen.dart';
import '../documents/documents_screen.dart';
import '../invoices/invoices_screen.dart';
import '../payment_plans/payment_plans_screen.dart';
import '../placeholder/placeholder_screen.dart';
import '../progress_payments/progress_payments_screen.dart';
import '../projects/projects_screen.dart';
import '../reports/reports_screen.dart';
import '../site_diary/site_diary_screen.dart';
import '../subcontractors/subcontractors_screen.dart';
import '../tasks/tasks_screen.dart';
import '../team/team_screen.dart';
import '../timesheets/timesheets_screen.dart';
import '../transactions/transactions_screen.dart';
import 'nav_items.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _selected = 0;

  bool _sidebarVisible = true;

  Widget _pageFor(NavItem item) {
    switch (item.label) {
      case 'Ana Sayfa':
        return const DashboardScreen();
      case 'Projeler':
        return const ProjectsScreen();
      case 'Hakediş':
        return const ProgressPaymentsScreen();
      case 'Müşteriler':
        return const CustomersScreen();
      case 'Taşeron/Tedarikçi':
        return const SubcontractorsScreen();
      case 'Gelir/Gider':
        return const TransactionsScreen();
      case 'Puantaj':
        return const TimesheetsScreen();
      case 'Şantiye Defteri':
        return const SiteDiaryScreen();
      case 'Faturalar':
        return const InvoicesScreen();
      case 'Bütçe & Keşif':
        return const BudgetScreen();
      case 'İş Programı':
        return const TasksScreen();
      case 'Raporlar':
        return const ReportsScreen();
      case 'Takım Yönetimi':
        return const TeamScreen();
      case 'Sözleşmeler':
        return const ContractsScreen();
      case 'Ödeme Planları':
        return const PaymentPlansScreen();
      case 'Dökümanlar':
        return const DocumentsScreen();
      default:
        return PlaceholderScreen(title: item.label);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthState>().currentUser;
    final items = visibleNavItems(user);
    final selected = _selected < items.length ? _selected : 0;
    final isNarrow = MediaQuery.of(context).size.width < 900;

    final sidebar = _Sidebar(
      items: items,
      selected: selected,
      onSelect: (i) => setState(() => _selected = i),
      userLabel: user?.fullName ?? user?.username ?? '',
      companyLabel: user?.companyName,
    );

    final content = Column(
      children: [
        _TopHeaderBar(
          onToggleSidebar: () => setState(() => _sidebarVisible = !_sidebarVisible),
        ),
        const Divider(height: 1),
        Expanded(child: _pageFor(items[selected])),
      ],
    );

    if (isNarrow) {
      return Scaffold(
        drawer: Drawer(child: sidebar),
        body: content,
      );
    }

    return Scaffold(
      body: Row(
        children: [
          if (_sidebarVisible) ...[
            SizedBox(width: 260, child: sidebar),
            const VerticalDivider(width: 1),
          ],
          Expanded(child: content),
        ],
      ),
    );
  }
}

class _TopHeaderBar extends StatelessWidget {
  const _TopHeaderBar({required this.onToggleSidebar});

  final VoidCallback onToggleSidebar;

  @override
  Widget build(BuildContext context) {
    final themeController = context.watch<ThemeController>();
    final isDark = themeController.mode == ThemeMode.dark;

    // Tema karanlık olsa da logo her zaman net görünsün diye bu şerit
    // temadan bağımsız sabit açık (gri/beyaz) tonda tutulur; bu yüzden
    // üzerindeki ikon/yazı renkleri de sabit koyu tonda tutulur.
    const foreground = Color(0xFF111827);
    return Container(
      height: 64,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      color: const Color(0xFFF3F4F6),
      child: IconTheme.merge(
        data: const IconThemeData(color: foreground),
        child: Row(
          children: [
            IconButton(
              tooltip: 'Menüyü göster/gizle',
              icon: const Icon(Icons.view_sidebar_outlined),
              onPressed: onToggleSidebar,
            ),
            const SizedBox(width: 4),
            Image.asset('assets/images/eska_logo.png', height: 26),
            const SizedBox(width: 10),
            const Text(
              'İnşaat Proje Yönetim Sistemi',
              style: TextStyle(fontWeight: FontWeight.w600, color: foreground),
            ),
            const Spacer(),
            IconButton(
              tooltip: isDark ? 'Aydınlık temaya geç' : 'Karanlık temaya geç',
              icon: Icon(isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined),
              onPressed: () => context.read<ThemeController>().toggle(),
            ),
            IconButton(
              tooltip: 'Çıkış yap',
              icon: const Icon(Icons.logout_rounded),
              onPressed: () => context.read<AuthState>().logout(),
            ),
          ],
        ),
      ),
    );
  }
}

class _Sidebar extends StatelessWidget {
  const _Sidebar({
    required this.items,
    required this.selected,
    required this.onSelect,
    required this.userLabel,
    required this.companyLabel,
  });

  final List<NavItem> items;
  final int selected;
  final ValueChanged<int> onSelect;
  final String userLabel;
  final String? companyLabel;

  @override
  Widget build(BuildContext context) {
    // Logo her zaman net görünsün diye kenar menü de (tema ne olursa olsun)
    // sabit açık tonda tutulur; bu yüzden üzerindeki yazı/ikon renkleri de
    // sabit koyu/gri tonlarla ayarlanır.
    const background = Color(0xFFF3F4F6);
    const foreground = Color(0xFF111827);
    const inactive = Color(0xFF6B7280);
    const divider = Color(0xFFE5E7EB);
    return Container(
      color: background,
      child: Column(
        children: [
          const SizedBox(height: 20),
          Image.asset('assets/images/eska_logo.png', height: 52),
          const SizedBox(height: 10),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 12),
            child: Text(
              'İnşaat Proje Yönetim Sistemi',
              textAlign: TextAlign.center,
              style: TextStyle(color: foreground, fontSize: 11.5, fontWeight: FontWeight.w500),
            ),
          ),
          const SizedBox(height: 16),
          const Divider(color: divider, height: 1),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: items.length,
              itemBuilder: (context, index) {
                final item = items[index];
                final isActive = index == selected;
                final tile = Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                  child: Material(
                    color: isActive ? AppTheme.primary.withValues(alpha: 0.1) : Colors.transparent,
                    borderRadius: BorderRadius.circular(8),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(8),
                      onTap: () => onSelect(index),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                        child: Row(
                          children: [
                            Icon(item.icon, size: 19, color: isActive ? AppTheme.primary : inactive),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                item.label,
                                style: TextStyle(
                                  color: isActive ? AppTheme.primary : inactive,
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

                if (item.sectionLabel == null) return tile;

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (index != 0) const SizedBox(height: 8),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 4, 12, 6),
                      child: Text(
                        item.sectionLabel!,
                        style: const TextStyle(
                          color: Color(0xFF6B7280),
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ),
                    tile,
                  ],
                );
              },
            ),
          ),
          const Divider(color: divider, height: 1),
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
                        style: const TextStyle(color: foreground, fontSize: 13, fontWeight: FontWeight.w600),
                      ),
                      if (companyLabel != null && companyLabel!.isNotEmpty)
                        Text(
                          companyLabel!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: inactive, fontSize: 11.5),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
