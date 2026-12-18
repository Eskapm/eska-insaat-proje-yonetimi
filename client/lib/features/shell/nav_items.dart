import 'package:flutter/material.dart';

import '../../core/models/user.dart';

class NavItem {
  final String label;
  final IconData icon;
  final String? sectionLabel;
  /// Müşteri hesaplarına açılabilecek modül anahtarı (bkz. customerModuleKeys).
  /// null ise bu öğe yalnızca personele (staff) gösterilir.
  final String? customerModuleKey;
  const NavItem(this.label, this.icon, {this.sectionLabel, this.customerModuleKey});
}

const navItems = <NavItem>[
  NavItem('Ana Sayfa', Icons.home_rounded, sectionLabel: 'Menü', customerModuleKey: '_always'),
  NavItem('Projeler', Icons.apartment_rounded, customerModuleKey: '_always'),
  NavItem('Gelir/Gider', Icons.swap_horiz_rounded),
  NavItem('Puantaj', Icons.fact_check_rounded, customerModuleKey: 'puantaj'),
  NavItem('Şantiye Defteri', Icons.menu_book_rounded, customerModuleKey: 'santiye_defteri'),
  NavItem('Faturalar', Icons.receipt_long_rounded, customerModuleKey: 'faturalar'),
  NavItem('Hakediş', Icons.request_quote_rounded, customerModuleKey: 'hakedis'),
  NavItem('Sözleşmeler', Icons.description_rounded),
  NavItem('Ödeme Planları', Icons.event_available_rounded),
  NavItem('Dökümanlar', Icons.folder_copy_rounded),
  NavItem('İş Programı', Icons.event_note_rounded, customerModuleKey: 'is_programi'),
  NavItem('Bütçe & Keşif', Icons.calculate_rounded, customerModuleKey: 'butce'),
  NavItem('Taşeron/Tedarikçi', Icons.engineering_rounded),
  NavItem('Müşteriler', Icons.people_alt_rounded),
  NavItem('Raporlar', Icons.bar_chart_rounded),
  NavItem('Abonelik Planları', Icons.credit_card_rounded),
  NavItem('Aboneliğim', Icons.workspace_premium_rounded),
  NavItem('Takım Yönetimi', Icons.groups_rounded),
  NavItem('Yönetim Paneli', Icons.admin_panel_settings_rounded, sectionLabel: 'Yönetim'),
];

/// Giriş yapan kullanıcının rolüne göre görünür olması gereken menü öğeleri.
/// staff her şeyi görür; customer sadece Ana Sayfa/Projeler ve kendisine
/// açılan modülleri görür (ör. Puantaj, Şantiye Defteri).
List<NavItem> visibleNavItems(AppUser? user) {
  if (user == null || user.isStaff) return navItems;
  return navItems.where((item) {
    final key = item.customerModuleKey;
    if (key == null) return false;
    if (key == '_always') return true;
    return user.visibleModules.contains(key);
  }).toList();
}
