import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_client.dart';
import '../../core/models/contract.dart';
import '../../core/models/customer.dart';
import '../../core/models/project.dart';
import '../../core/models/subcontractor.dart';
import '../auth/auth_state.dart';
import '../customers/customer_repository.dart';
import '../projects/project_repository.dart';
import '../subcontractors/subcontractor_repository.dart';
import 'contract_form_dialog.dart';
import 'contract_repository.dart';

class _ScreenData {
  _ScreenData(this.contracts, this.projects, this.customers, this.subcontractors);
  final List<Contract> contracts;
  final List<Project> projects;
  final List<Customer> customers;
  final List<Subcontractor> subcontractors;
}

class ContractsScreen extends StatefulWidget {
  const ContractsScreen({super.key});

  @override
  State<ContractsScreen> createState() => _ContractsScreenState();
}

class _ContractsScreenState extends State<ContractsScreen> {
  late final ContractRepository _repo = ContractRepository(context.read<ApiClient>());
  late final ProjectRepository _projectRepo = ProjectRepository(context.read<ApiClient>());
  late final CustomerRepository _customerRepo = CustomerRepository(context.read<ApiClient>());
  late final SubcontractorRepository _subcontractorRepo = SubcontractorRepository(context.read<ApiClient>());

  final _currency = NumberFormat.currency(locale: 'tr_TR', symbol: 'TL', decimalDigits: 2);

  late Future<_ScreenData> _future;
  String? _projectFilter;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<_ScreenData> _load() async {
    final results = await Future.wait([_repo.list(), _projectRepo.list(), _customerRepo.list(), _subcontractorRepo.list()]);
    return _ScreenData(
      results[0] as List<Contract>,
      results[1] as List<Project>,
      results[2] as List<Customer>,
      results[3] as List<Subcontractor>,
    );
  }

  void _reload() => setState(() => _future = _load());

  Future<void> _create(_ScreenData data) async {
    if (data.projects.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Önce bir proje eklemelisiniz')));
      return;
    }
    final result = await showContractFormDialog(
      context,
      projects: data.projects,
      customers: data.customers,
      subcontractors: data.subcontractors,
      initialProjectId: _projectFilter,
    );
    if (result == null) return;
    try {
      final created = await _repo.create(result.contract);
      for (final item in result.lineItems) {
        await _repo.createLineItem(created.id, item);
      }
      _reload();
    } on ApiException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> _edit(_ScreenData data, Contract contract) async {
    final existingLineItems = contract.isBirimFiyatli ? await _repo.listLineItems(contract.id) : <ContractLineItem>[];
    if (!mounted) return;
    final result = await showContractFormDialog(
      context,
      projects: data.projects,
      customers: data.customers,
      subcontractors: data.subcontractors,
      existing: contract,
      existingLineItems: existingLineItems,
    );
    if (result == null) return;
    try {
      await _repo.update(contract.id, result.contract);
      if (result.contract.isBirimFiyatli) {
        await _repo.deleteLineItemsByContract(contract.id);
        for (final item in result.lineItems) {
          await _repo.createLineItem(contract.id, item);
        }
      }
      _reload();
    } on ApiException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> _delete(Contract contract) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sözleşmeyi Sil'),
        content: const Text('Bu sözleşmeyi silmek istediğinize emin misiniz?'),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Vazgeç')),
          FilledButton(onPressed: () => Navigator.of(context).pop(true), child: const Text('Sil')),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await _repo.delete(contract.id);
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
        title: const Text('Sözleşmeler'),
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
                : 'Sözleşmeler yüklenirken hata oluştu';
            return Center(child: Text(message));
          }

          final data = snapshot.data!;
          final items = _projectFilter == null
              ? data.contracts
              : data.contracts.where((c) => c.projectId == _projectFilter).toList();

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
                        label: const Text('Yeni Sözleşme'),
                      ),
                    ],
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
                          final contract = items[index];
                          return Card(
                            child: ListTile(
                              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                              leading: const CircleAvatar(child: Icon(Icons.description_outlined)),
                              title: Text(contract.title, style: const TextStyle(fontWeight: FontWeight.w600)),
                              subtitle: Text(
                                '${_projectName(data.projects, contract.projectId)} • ${contract.contractType ?? '—'} • '
                                '${_currency.format(contract.totalAmountValue)} • ${contract.status}',
                              ),
                              trailing: isStaff
                                  ? Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        IconButton(
                                          icon: const Icon(Icons.edit_outlined, size: 20),
                                          onPressed: () => _edit(data, contract),
                                        ),
                                        IconButton(
                                          icon: const Icon(Icons.delete_outline, size: 20),
                                          onPressed: () => _delete(contract),
                                        ),
                                      ],
                                    )
                                  : null,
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
