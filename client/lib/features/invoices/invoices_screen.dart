import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_client.dart';
import '../../core/models/customer.dart';
import '../../core/models/invoice.dart';
import '../../core/models/project.dart';
import '../../core/models/subcontractor.dart';
import '../auth/auth_state.dart';
import '../customers/customer_repository.dart';
import '../projects/project_repository.dart';
import '../subcontractors/subcontractor_repository.dart';
import 'invoice_form_dialog.dart';
import 'invoice_repository.dart';

class _ScreenData {
  _ScreenData(this.invoices, this.projects, this.customers, this.subcontractors);
  final List<Invoice> invoices;
  final List<Project> projects;
  final List<Customer> customers;
  final List<Subcontractor> subcontractors;
}

class InvoicesScreen extends StatefulWidget {
  const InvoicesScreen({super.key});

  @override
  State<InvoicesScreen> createState() => _InvoicesScreenState();
}

class _InvoicesScreenState extends State<InvoicesScreen> {
  late final InvoiceRepository _repo = InvoiceRepository(context.read<ApiClient>());
  late final ProjectRepository _projectRepo = ProjectRepository(context.read<ApiClient>());
  late final CustomerRepository _customerRepo = CustomerRepository(context.read<ApiClient>());
  late final SubcontractorRepository _subcontractorRepo = SubcontractorRepository(context.read<ApiClient>());

  final _currency = NumberFormat.currency(locale: 'tr_TR', symbol: 'TL', decimalDigits: 2);

  late Future<_ScreenData> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<_ScreenData> _load() async {
    final isStaff = context.read<AuthState>().currentUser?.isStaff ?? true;
    final results = await Future.wait([
      _repo.list(),
      _projectRepo.list(),
      isStaff ? _customerRepo.list() : Future.value(<Customer>[]),
      isStaff ? _subcontractorRepo.list() : Future.value(<Subcontractor>[]),
    ]);
    return _ScreenData(
      results[0] as List<Invoice>,
      results[1] as List<Project>,
      results[2] as List<Customer>,
      results[3] as List<Subcontractor>,
    );
  }

  void _reload() => setState(() => _future = _load());

  Future<void> _create(_ScreenData data) async {
    final result = await showInvoiceFormDialog(
      context,
      projects: data.projects,
      customers: data.customers,
      subcontractors: data.subcontractors,
    );
    if (result == null) return;
    try {
      await _repo.create(result);
      _reload();
    } on ApiException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> _edit(_ScreenData data, Invoice invoice) async {
    final result = await showInvoiceFormDialog(
      context,
      projects: data.projects,
      customers: data.customers,
      subcontractors: data.subcontractors,
      existing: invoice,
    );
    if (result == null) return;
    try {
      await _repo.update(invoice.id, result);
      _reload();
    } on ApiException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> _delete(Invoice invoice) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Faturayı Sil'),
        content: const Text('Bu faturayı silmek istediğinize emin misiniz?'),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Vazgeç')),
          FilledButton(onPressed: () => Navigator.of(context).pop(true), child: const Text('Sil')),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await _repo.delete(invoice.id);
      _reload();
    } on ApiException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'Ödendi':
        return const Color(0xFF16A34A);
      case 'Kısmi Ödendi':
        return const Color(0xFFF59E0B);
      default:
        return const Color(0xFFDC2626);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isStaff = context.watch<AuthState>().currentUser?.isStaff ?? true;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Faturalar'),
        actions: [
          IconButton(onPressed: _reload, icon: const Icon(Icons.refresh)),
          const SizedBox(width: 8),
        ],
      ),
      floatingActionButton: !isStaff
          ? null
          : FutureBuilder<_ScreenData>(
              future: _future,
              builder: (context, snapshot) {
                if (!snapshot.hasData) return const SizedBox.shrink();
                return FloatingActionButton.extended(
                  onPressed: () => _create(snapshot.data!),
                  icon: const Icon(Icons.add),
                  label: const Text('Yeni Fatura'),
                );
              },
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
                : 'Faturalar yüklenirken hata oluştu';
            return Center(child: Text(message));
          }

          final data = snapshot.data!;
          final invoices = [...data.invoices]..sort((a, b) => b.date.compareTo(a.date));

          if (invoices.isEmpty) {
            return Center(child: Text('Kayıt bulunamadı', style: TextStyle(color: Colors.grey[600])));
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: invoices.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final inv = invoices[index];
              return Card(
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  leading: CircleAvatar(
                    backgroundColor: (inv.type == 'Satış' ? const Color(0xFF16A34A) : const Color(0xFFDC2626))
                        .withValues(alpha: 0.12),
                    child: Icon(
                      inv.type == 'Satış' ? Icons.arrow_downward : Icons.arrow_upward,
                      color: inv.type == 'Satış' ? const Color(0xFF16A34A) : const Color(0xFFDC2626),
                      size: 18,
                    ),
                  ),
                  title: Text('${inv.invoiceNumber} — ${inv.type}', style: const TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: Text('${inv.date}  •  ${_currency.format(inv.totalValue)}'),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: _statusColor(inv.status).withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          inv.status,
                          style: TextStyle(color: _statusColor(inv.status), fontSize: 12, fontWeight: FontWeight.w600),
                        ),
                      ),
                      if (isStaff) ...[
                        IconButton(icon: const Icon(Icons.edit_outlined, size: 20), onPressed: () => _edit(data, inv)),
                        IconButton(icon: const Icon(Icons.delete_outline, size: 20), onPressed: () => _delete(inv)),
                      ],
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
