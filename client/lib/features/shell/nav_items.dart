import 'package:flutter/material.dart';

class NavItem {
  final String label;
  final IconData icon;
  const NavItem(this.label, this.icon);
}

const navItems = <NavItem>[
  NavItem('Gösterge Paneli', Icons.dashboard_rounded),
  NavItem('Projeler', Icons.apartment_rounded),
  NavItem('Müşteriler', Icons.people_alt_rounded),
  NavItem('Taşeronlar', Icons.engineering_rounded),
  NavItem('İşlemler', Icons.swap_horiz_rounded),
  NavItem('Hakediş', Icons.request_quote_rounded),
  NavItem('Puantaj', Icons.fact_check_rounded),
  NavItem('Şantiye Defteri', Icons.menu_book_rounded),
  NavItem('Faturalar', Icons.receipt_long_rounded),
  NavItem('Bütçe', Icons.account_balance_wallet_rounded),
  NavItem('Raporlar', Icons.bar_chart_rounded),
  NavItem('İş Programı', Icons.event_note_rounded),
];
