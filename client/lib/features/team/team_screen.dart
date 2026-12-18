import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_client.dart';
import '../../core/models/customer.dart';
import '../../core/models/team_member.dart';
import '../auth/auth_state.dart';
import '../customers/customer_repository.dart';
import 'team_member_form_dialog.dart';
import 'team_repository.dart';

class _ScreenData {
  _ScreenData(this.members, this.customers);
  final List<TeamMember> members;
  final List<Customer> customers;
}

class TeamScreen extends StatefulWidget {
  const TeamScreen({super.key});

  @override
  State<TeamScreen> createState() => _TeamScreenState();
}

class _TeamScreenState extends State<TeamScreen> {
  late final TeamRepository _repo = TeamRepository(context.read<ApiClient>());
  late final CustomerRepository _customerRepo = CustomerRepository(context.read<ApiClient>());
  late Future<_ScreenData> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<_ScreenData> _load() async {
    final results = await Future.wait([_repo.list(), _customerRepo.list()]);
    return _ScreenData(results[0] as List<TeamMember>, results[1] as List<Customer>);
  }

  void _reload() => setState(() => _future = _load());

  Future<void> _create(List<Customer> customers) async {
    final result = await showTeamMemberFormDialog(context, customers: customers);
    if (result == null) return;
    try {
      await _repo.create(result);
      _reload();
    } on ApiException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> _edit(List<Customer> customers, TeamMember member) async {
    final result = await showTeamMemberFormDialog(context, customers: customers, existing: member);
    if (result == null) return;
    try {
      await _repo.update(member.id, result);
      _reload();
    } on ApiException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> _delete(TeamMember member) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hesabı Sil'),
        content: Text('${member.fullName ?? member.username} hesabını silmek istediğinize emin misiniz?'),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Vazgeç')),
          FilledButton(onPressed: () => Navigator.of(context).pop(true), child: const Text('Sil')),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await _repo.delete(member.id);
      _reload();
    } on ApiException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  String _customerName(List<Customer> customers, String? id) =>
      customers.where((c) => c.id == id).map((c) => c.displayName).firstOrNull ?? '—';

  @override
  Widget build(BuildContext context) {
    final currentUserId = context.read<AuthState>().currentUser?.id;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Takım Yönetimi'),
        actions: [
          IconButton(onPressed: _reload, icon: const Icon(Icons.refresh)),
          const SizedBox(width: 8),
        ],
      ),
      body: FutureBuilder<_ScreenData>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            final message = snapshot.error is ApiException
                ? (snapshot.error as ApiException).message
                : 'Hesaplar yüklenirken hata oluştu';
            return Center(child: Text(message));
          }

          final data = snapshot.data!;
          final members = [...data.members]
            ..sort((a, b) => a.role == b.role ? (a.fullName ?? a.username).compareTo(b.fullName ?? b.username) : (a.role == 'staff' ? -1 : 1));

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Personel ve müşteri portalı hesaplarını buradan yönetin.',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Colors.grey[600]),
                      ),
                    ),
                    FilledButton.icon(
                      onPressed: () => _create(data.customers),
                      icon: const Icon(Icons.person_add_alt_1),
                      label: const Text('Yeni Hesap'),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: members.isEmpty
                    ? Center(child: Text('Henüz hesap yok', style: TextStyle(color: Colors.grey[600])))
                    : ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: members.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final m = members[index];
                          final isCustomer = m.isCustomer;
                          return Card(
                            child: ListTile(
                              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                              leading: CircleAvatar(
                                child: Icon(isCustomer ? Icons.person_pin_outlined : Icons.badge_outlined),
                              ),
                              title: Text(
                                m.fullName ?? m.username,
                                style: const TextStyle(fontWeight: FontWeight.w600),
                              ),
                              subtitle: Text(
                                isCustomer
                                    ? 'Müşteri Girişi — ${_customerName(data.customers, m.customerId)}'
                                    : 'Personel — @${m.username}',
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (isCustomer)
                                    Padding(
                                      padding: const EdgeInsets.only(right: 8),
                                      child: Wrap(
                                        spacing: 4,
                                        children: m.visibleModules
                                            .map((k) => Chip(
                                                  label: Text(moduleLabels[k] ?? k, style: const TextStyle(fontSize: 11)),
                                                  visualDensity: VisualDensity.compact,
                                                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                                ))
                                            .toList(),
                                      ),
                                    ),
                                  IconButton(
                                    icon: const Icon(Icons.edit_outlined, size: 20),
                                    onPressed: () => _edit(data.customers, m),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.delete_outline, size: 20),
                                    onPressed: m.id == currentUserId ? null : () => _delete(m),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

extension _FirstOrNull<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
