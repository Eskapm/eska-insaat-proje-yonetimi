import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_client.dart';
import '../../core/models/project.dart';
import '../../core/models/transaction.dart';

class _DashboardData {
  _DashboardData(this.projects, this.transactions);
  final List<Project> projects;
  final List<AppTransaction> transactions;
}

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  late Future<_DashboardData> _future;
  final _currency = NumberFormat.currency(locale: 'tr_TR', symbol: '₺', decimalDigits: 0);

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<_DashboardData> _load() async {
    final api = context.read<ApiClient>();
    final projectsData = await api.get('/api/projects') as List;
    final transactionsData = await api.get('/api/transactions') as List;
    return _DashboardData(
      projectsData.map((e) => Project.fromJson(e as Map<String, dynamic>)).toList(),
      transactionsData.map((e) => AppTransaction.fromJson(e as Map<String, dynamic>)).toList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Gösterge Paneli')),
      body: FutureBuilder<_DashboardData>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            final message = snapshot.error is ApiException
                ? (snapshot.error as ApiException).message
                : 'Veriler yüklenirken hata oluştu';
            return Center(child: Text(message));
          }

          final data = snapshot.data!;
          final activeProjects = data.projects.where((p) => p.status == 'Devam Ediyor').length;
          final income = data.transactions
              .where((t) => t.type == 'Gelir')
              .fold<double>(0, (sum, t) => sum + (double.tryParse(t.amount) ?? 0));
          final expense = data.transactions
              .where((t) => t.type == 'Gider')
              .fold<double>(0, (sum, t) => sum + (double.tryParse(t.amount) ?? 0));

          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 16,
                  runSpacing: 16,
                  children: [
                    _StatCard(
                      label: 'Toplam Proje',
                      value: '${data.projects.length}',
                      icon: Icons.apartment_rounded,
                      color: const Color(0xFF2563EB),
                    ),
                    _StatCard(
                      label: 'Devam Eden',
                      value: '$activeProjects',
                      icon: Icons.timelapse_rounded,
                      color: const Color(0xFFF59E0B),
                    ),
                    _StatCard(
                      label: 'Toplam Gelir',
                      value: _currency.format(income),
                      icon: Icons.trending_up_rounded,
                      color: const Color(0xFF16A34A),
                    ),
                    _StatCard(
                      label: 'Toplam Gider',
                      value: _currency.format(expense),
                      icon: Icons.trending_down_rounded,
                      color: const Color(0xFFDC2626),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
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
                    Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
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
