import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_client.dart';
import '../../core/calc/tax_calculations.dart';
import '../../core/models/project.dart';
import '../../core/models/transaction.dart';
import '../projects/project_repository.dart';
import '../transactions/transaction_repository.dart';

class _ScreenData {
  _ScreenData(this.projects, this.transactions);
  final List<Project> projects;
  final List<AppTransaction> transactions;
}

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  late Future<_ScreenData> _future;
  final _currency = NumberFormat.currency(locale: 'tr_TR', symbol: 'TL', decimalDigits: 2);
  String? _projectFilter;
  bool _isCompany = true;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<_ScreenData> _load() async {
    final api = context.read<ApiClient>();
    final results = await Future.wait([ProjectRepository(api).list(), TransactionRepository(api).list()]);
    return _ScreenData(results[0] as List<Project>, results[1] as List<AppTransaction>);
  }

  void _reload() => setState(() => _future = _load());

  String _projectName(List<Project> projects, String id) =>
      projects.where((p) => p.id == id).map((p) => p.name).firstOrNull ?? '—';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Raporlar'),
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
                : 'Rapor verileri yüklenirken hata oluştu';
            return Center(child: Text(message));
          }

          final data = snapshot.data!;
          final transactions = _projectFilter == null
              ? data.transactions
              : data.transactions.where((t) => t.projectId == _projectFilter).toList();

          final incomes = transactions
              .where((t) => t.type == 'Gelir')
              .map((t) => TaxLineItem(amount: double.tryParse(t.amount) ?? 0))
              .toList();
          final expenses = transactions
              .where((t) => t.type == 'Gider')
              .map((t) => TaxLineItem(amount: double.tryParse(t.amount) ?? 0))
              .toList();
          final summary = calculateTaxSummary(incomes, expenses, isCompany: _isCompany);

          final byProject = <String, _ProjectTotals>{};
          for (final t in transactions) {
            final totals = byProject.putIfAbsent(t.projectId, () => _ProjectTotals());
            final amount = double.tryParse(t.amount) ?? 0;
            if (t.type == 'Gelir') {
              totals.income += amount;
            } else {
              totals.expense += amount;
            }
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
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
                    const SizedBox(width: 12),
                    SegmentedButton<bool>(
                      segments: const [
                        ButtonSegment(value: true, label: Text('Şirket (Kurumlar V.)')),
                        ButtonSegment(value: false, label: Text('Şahıs (Gelir V.)')),
                      ],
                      selected: {_isCompany},
                      onSelectionChanged: (v) => setState(() => _isCompany = v.first),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Wrap(
                  spacing: 16,
                  runSpacing: 16,
                  children: [
                    _StatCard(
                      label: 'Toplam Gelir',
                      value: _currency.format(summary.grossIncome),
                      icon: Icons.trending_up_rounded,
                      color: const Color(0xFF16A34A),
                    ),
                    _StatCard(
                      label: 'Toplam Gider',
                      value: _currency.format(summary.grossExpense),
                      icon: Icons.trending_down_rounded,
                      color: const Color(0xFFDC2626),
                    ),
                    _StatCard(
                      label: 'Kar / Zarar',
                      value: _currency.format(summary.profit),
                      icon: Icons.account_balance_wallet_outlined,
                      color: summary.profit >= 0 ? const Color(0xFF16A34A) : const Color(0xFFDC2626),
                    ),
                    _StatCard(
                      label: 'Net Kar (Vergi Sonrası)',
                      value: _currency.format(summary.netProfit),
                      icon: Icons.savings_outlined,
                      color: const Color(0xFF2563EB),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                const Text('KDV Özeti', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                const SizedBox(height: 10),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        _kv('Tahsil Edilen KDV (gelirler)', _currency.format(summary.kdv.collected)),
                        _kv('Ödenen KDV (giderler)', _currency.format(summary.kdv.paid)),
                        const Divider(),
                        _kv(
                          'Ödenecek Net KDV',
                          _currency.format(summary.kdv.netPayable),
                          emphasize: true,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Text(_isCompany ? 'Kurumlar Vergisi' : 'Gelir Vergisi', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                const SizedBox(height: 10),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        if (_isCompany)
                          _kv('Kurumlar Vergisi (%25)', _currency.format(summary.corporateTax), emphasize: true)
                        else ...[
                          _kv('Gelir Vergisi', _currency.format(summary.incomeTaxAmount), emphasize: true),
                          _kv('Efektif Oran', '%${summary.incomeTaxEffectiveRate.toStringAsFixed(1)}'),
                        ],
                        const Divider(),
                        _kv('Toplam Vergi Yükü', _currency.format(summary.totalTaxBurden)),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                const Text('Projeye Göre Dağılım', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                const SizedBox(height: 10),
                if (byProject.isEmpty)
                  Text('Kayıt bulunamadı', style: TextStyle(color: Colors.grey[600]))
                else
                  Card(
                    child: Column(
                      children: byProject.entries.map((entry) {
                        final totals = entry.value;
                        return ListTile(
                          title: Text(_projectName(data.projects, entry.key)),
                          subtitle: Text(
                            'Gelir: ${_currency.format(totals.income)}   •   Gider: ${_currency.format(totals.expense)}',
                          ),
                          trailing: Text(
                            _currency.format(totals.income - totals.expense),
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: (totals.income - totals.expense) >= 0 ? const Color(0xFF16A34A) : const Color(0xFFDC2626),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                const SizedBox(height: 12),
                Text(
                  'Bu rapor tahmini bir özettir; resmi beyan ve vergi işlemleri için mali müşavirinize danışın.',
                  style: TextStyle(color: Colors.grey[500], fontSize: 11.5, fontStyle: FontStyle.italic),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _kv(String label, String value, {bool emphasize = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(color: Colors.grey[700], fontSize: 13)),
          Text(
            value,
            style: TextStyle(fontWeight: emphasize ? FontWeight.bold : FontWeight.w500, fontSize: emphasize ? 14 : 13),
          ),
        ],
      ),
    );
  }
}

class _ProjectTotals {
  double income = 0;
  double expense = 0;
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.label, required this.value, required this.icon, required this.color});

  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 220,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10)),
                alignment: Alignment.center,
                child: Icon(icon, color: color, size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(label, style: TextStyle(color: Colors.grey[600], fontSize: 12.5)),
                    const SizedBox(height: 2),
                    Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

extension _FirstOrNull<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
