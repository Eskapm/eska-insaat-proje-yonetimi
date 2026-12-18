import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_client.dart';
import '../../core/models/budget_item.dart';
import '../../core/models/project.dart';
import '../auth/auth_state.dart';
import '../projects/project_repository.dart';
import 'budget_item_form_dialog.dart';
import 'budget_item_repository.dart';

class _ScreenData {
  _ScreenData(this.items, this.projects);
  final List<BudgetItem> items;
  final List<Project> projects;
}

class BudgetScreen extends StatefulWidget {
  const BudgetScreen({super.key});

  @override
  State<BudgetScreen> createState() => _BudgetScreenState();
}

class _BudgetScreenState extends State<BudgetScreen> {
  late final BudgetItemRepository _repo = BudgetItemRepository(context.read<ApiClient>());
  late final ProjectRepository _projectRepo = ProjectRepository(context.read<ApiClient>());

  final _currency = NumberFormat.currency(locale: 'tr_TR', symbol: 'TL', decimalDigits: 2);

  late Future<_ScreenData> _future;
  String? _projectFilter;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<_ScreenData> _load() async {
    final results = await Future.wait([_repo.list(), _projectRepo.list()]);
    return _ScreenData(results[0] as List<BudgetItem>, results[1] as List<Project>);
  }

  void _reload() => setState(() => _future = _load());

  Future<void> _create(_ScreenData data) async {
    if (data.projects.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Önce bir proje eklemelisiniz')));
      return;
    }
    final result = await showBudgetItemFormDialog(context, projects: data.projects, initialProjectId: _projectFilter);
    if (result == null) return;
    try {
      await _repo.create(result);
      _reload();
    } on ApiException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> _edit(_ScreenData data, BudgetItem item) async {
    final result = await showBudgetItemFormDialog(context, projects: data.projects, existing: item);
    if (result == null) return;
    try {
      await _repo.update(item.id, result);
      _reload();
    } on ApiException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> _delete(BudgetItem item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Kalemi Sil'),
        content: const Text('Bu bütçe kalemini silmek istediğinize emin misiniz?'),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Vazgeç')),
          FilledButton(onPressed: () => Navigator.of(context).pop(true), child: const Text('Sil')),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await _repo.delete(item.id);
      _reload();
    } on ApiException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  String _projectName(List<Project> projects, String id) =>
      projects.where((p) => p.id == id).map((p) => p.name).firstOrNull ?? '—';

  @override
  Widget build(BuildContext context) {
    final isStaff = context.watch<AuthState>().currentUser?.isStaff ?? true;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Bütçe'),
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
                : 'Bütçe kalemleri yüklenirken hata oluştu';
            return Center(child: Text(message));
          }

          final data = snapshot.data!;
          final items = _projectFilter == null
              ? data.items
              : data.items.where((i) => i.projectId == _projectFilter).toList();

          final plannedTotal = items.fold<double>(0, (sum, i) => sum + i.plannedTotal);
          final actualTotal = items.fold<double>(0, (sum, i) => sum + i.actualTotal);

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String?>(
                        initialValue: _projectFilter,
                        decoration: const InputDecoration(labelText: 'Projeye göre filtrele', isDense: true),
                        items: [
                          const DropdownMenuItem<String?>(value: null, child: Text('Tüm projeler')),
                          ...data.projects.map((p) => DropdownMenuItem<String?>(value: p.id, child: Text(p.name))),
                        ],
                        onChanged: (v) => setState(() => _projectFilter = v),
                      ),
                    ),
                    if (isStaff) ...[
                      const SizedBox(width: 12),
                      FilledButton.icon(
                        onPressed: () => _create(data),
                        icon: const Icon(Icons.add),
                        label: const Text('Yeni Kalem'),
                      ),
                    ],
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                child: Row(
                  children: [
                    Expanded(child: _summaryCard('Planlanan Toplam', _currency.format(plannedTotal))),
                    const SizedBox(width: 12),
                    Expanded(child: _summaryCard('Gerçekleşen Toplam', _currency.format(actualTotal))),
                  ],
                ),
              ),
              Expanded(
                child: items.isEmpty
                    ? Center(child: Text('Kayıt bulunamadı', style: TextStyle(color: Colors.grey[600])))
                    : ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: items.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final item = items[index];
                          return Card(
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          '${item.name} — ${_projectName(data.projects, item.projectId)}',
                                          style: const TextStyle(fontWeight: FontWeight.w600),
                                        ),
                                      ),
                                      if (isStaff) ...[
                                        IconButton(
                                            icon: const Icon(Icons.edit_outlined, size: 20), onPressed: () => _edit(data, item)),
                                        IconButton(icon: const Icon(Icons.delete_outline, size: 20), onPressed: () => _delete(item)),
                                      ],
                                    ],
                                  ),
                                  Text(
                                    '${item.quantity} ${item.unit} × ${_currency.format(item.unitPriceValue)} = ${_currency.format(item.plannedTotal)}',
                                    style: TextStyle(color: Colors.grey[600], fontSize: 12.5),
                                  ),
                                  const SizedBox(height: 8),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(4),
                                    child: LinearProgressIndicator(
                                      value: (item.progress / 100).clamp(0, 1),
                                      minHeight: 6,
                                      backgroundColor: Colors.grey[200],
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text('%${item.progress} tamamlandı  •  ${item.status}',
                                      style: TextStyle(color: Colors.grey[600], fontSize: 11.5)),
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

  Widget _summaryCard(String label, String value) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: Colors.grey[100], borderRadius: BorderRadius.circular(8)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 11.5, color: Color(0xFF6B7280))),
          const SizedBox(height: 2),
          Text(value, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}

extension _FirstOrNull<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
