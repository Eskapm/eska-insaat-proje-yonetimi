import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_client.dart';
import '../../core/models/progress_payment.dart';
import '../../core/models/project.dart';
import '../../core/models/transaction.dart';
import '../auth/auth_state.dart';
import '../projects/project_repository.dart';
import '../transactions/transaction_repository.dart';
import 'progress_payment_form_dialog.dart';
import 'progress_payment_repository.dart';

class _ScreenData {
  _ScreenData(this.payments, this.projects, this.transactions);
  final List<ProgressPayment> payments;
  final List<Project> projects;
  final List<AppTransaction> transactions;
}

class ProgressPaymentsScreen extends StatefulWidget {
  const ProgressPaymentsScreen({super.key});

  @override
  State<ProgressPaymentsScreen> createState() => _ProgressPaymentsScreenState();
}

class _ProgressPaymentsScreenState extends State<ProgressPaymentsScreen> {
  late final ProgressPaymentRepository _paymentRepo = ProgressPaymentRepository(context.read<ApiClient>());
  late final ProjectRepository _projectRepo = ProjectRepository(context.read<ApiClient>());
  late final TransactionRepository _transactionRepo = TransactionRepository(context.read<ApiClient>());

  final _currency = NumberFormat.currency(locale: 'tr_TR', symbol: 'TL', decimalDigits: 2);
  final _dateFormat = DateFormat('dd.MM.yyyy');

  late Future<_ScreenData> _future;
  String? _projectFilter;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<_ScreenData> _load() async {
    final isStaff = context.read<AuthState>().currentUser?.isStaff ?? true;
    final results = await Future.wait([
      _paymentRepo.list(),
      _projectRepo.list(),
      isStaff ? _transactionRepo.list() : Future.value(<AppTransaction>[]),
    ]);
    return _ScreenData(
      results[0] as List<ProgressPayment>,
      results[1] as List<Project>,
      results[2] as List<AppTransaction>,
    );
  }

  void _reload() => setState(() => _future = _load());

  Future<void> _approve(ProgressPayment p) async {
    try {
      await _paymentRepo.approve(p.id);
      _reload();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Hakediş onaylandı ve tahsilat işlemi oluşturuldu')),
        );
      }
    } on ApiException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> _createPayment(_ScreenData data) async {
    if (data.projects.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Önce bir proje eklemelisiniz')),
      );
      return;
    }
    final result = await showProgressPaymentFormDialog(
      context,
      projects: data.projects,
      allTransactions: data.transactions,
      allPayments: data.payments,
      initialProjectId: _projectFilter,
    );
    if (result == null) return;
    try {
      await _paymentRepo.create(result);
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
        return const Color(0xFF6B7280);
    }
  }

  String _projectName(List<Project> projects, String id) =>
      projects.where((p) => p.id == id).map((p) => p.name).firstOrNull ?? '—';

  @override
  Widget build(BuildContext context) {
    final isStaff = context.watch<AuthState>().currentUser?.isStaff ?? true;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Hakediş'),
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
                : 'Hakediş kayıtları yüklenirken hata oluştu';
            return Center(child: Text(message));
          }

          final data = snapshot.data!;
          final payments = _projectFilter == null
              ? data.payments
              : data.payments.where((p) => p.projectId == _projectFilter).toList();
          payments.sort((a, b) => b.date.compareTo(a.date));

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
                        onPressed: () => _createPayment(data),
                        icon: const Icon(Icons.add),
                        label: const Text('Yeni Hakediş'),
                      ),
                    ],
                  ],
                ),
              ),
              Expanded(
                child: payments.isEmpty
                    ? Center(child: Text('Kayıt bulunamadı', style: TextStyle(color: Colors.grey[600])))
                    : ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: payments.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final p = payments[index];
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
                                          'Hakediş #${p.paymentNumber} — ${_projectName(data.projects, p.projectId)}',
                                          style: const TextStyle(fontWeight: FontWeight.w600),
                                        ),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: _statusColor(p.status).withValues(alpha: 0.1),
                                          borderRadius: BorderRadius.circular(20),
                                        ),
                                        child: Text(
                                          p.status,
                                          style: TextStyle(color: _statusColor(p.status), fontSize: 12, fontWeight: FontWeight.w600),
                                        ),
                                      ),
                                      if (isStaff && !p.isApproved) ...[
                                        const SizedBox(width: 8),
                                        OutlinedButton.icon(
                                          onPressed: () => _approve(p),
                                          icon: const Icon(Icons.check_circle_outline, size: 16),
                                          label: const Text('Onayla'),
                                          style: OutlinedButton.styleFrom(
                                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                            minimumSize: Size.zero,
                                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${_dateFormat.format(DateTime.tryParse(p.date) ?? DateTime.now())}  •  ${p.description}',
                                    style: TextStyle(color: Colors.grey[600], fontSize: 12.5),
                                  ),
                                  const SizedBox(height: 10),
                                  Wrap(
                                    spacing: 20,
                                    runSpacing: 6,
                                    children: [
                                      _stat('Brüt', _currency.format(p.grossAmountValue)),
                                      _stat('Avans Kesintisi', '-${_currency.format(p.advanceDeductionValue)}'),
                                      _stat('Net Ödeme', _currency.format(p.netPaymentValue), emphasize: true),
                                      _stat('Tahsil Edilen', _currency.format(p.receivedAmountValue)),
                                      _stat(
                                        'Bakiye',
                                        _currency.format(p.balanceValue),
                                        color: p.balanceValue > 0 ? const Color(0xFFF59E0B) : const Color(0xFF16A34A),
                                      ),
                                    ],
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

  Widget _stat(String label, String value, {bool emphasize = false, Color? color}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: const TextStyle(fontSize: 11, color: Color(0xFF9CA3AF))),
        Text(
          value,
          style: TextStyle(
            fontSize: 13,
            fontWeight: emphasize ? FontWeight.bold : FontWeight.w500,
            color: color,
          ),
        ),
      ],
    );
  }
}

extension _FirstOrNull<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
