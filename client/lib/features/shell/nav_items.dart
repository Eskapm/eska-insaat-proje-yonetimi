import 'package:flutter/material.dart';

class NavItem {
  final String label;
  final IconData icon;
  final String? sectionLabel;
  const NavItem(this.label, this.icon, {this.sectionLabel});
}

const navItems = <NavItem>[
  NavItem('Ana Sayfa', Icons.home_rounded, sectionLabel: 'Menü'),
  NavItem('Projeler', Icons.apartment_rounded),
  NavItem('Gelir/Gider', Icons.swap_horiz_rounded),
  NavItem('Puantaj', Icons.fact_check_rounded),
  NavItem('Şantiye Defteri', Icons.menu_book_rounded),
  NavItem('Faturalar', Icons.receipt_long_rounded),
  NavItem('Hakediş', Icons.request_quote_rounded),
  NavItem('Sözleşmeler', Icons.description_rounded),
  NavItem('Ödeme Planları', Icons.event_available_rounded),
  NavItem('Dökümanlar', Icons.folder_copy_rounded),
  NavItem('İş Programı', Icons.event_note_rounded),
  NavItem('Bütçe & Keşif', Icons.calculate_rounded),
  NavItem('Taşeron/Tedarikçi', Icons.engineering_rounded),
  NavItem('Müşteriler', Icons.people_alt_rounded),
  NavItem('Raporlar', Icons.bar_chart_rounded),
  NavItem('Abonelik Planları', Icons.credit_card_rounded),
  NavItem('Aboneliğim', Icons.workspace_premium_rounded),
  NavItem('Takım Yönetimi', Icons.groups_rounded),
  NavItem('Yönetim Paneli', Icons.admin_panel_settings_rounded, sectionLabel: 'Yönetim'),
];
