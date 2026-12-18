import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_client.dart';
import '../../core/models/contract.dart';
import '../../core/models/customer.dart';
import '../../core/models/project.dart';
import '../../core/models/subcontractor.dart';
import '../../core/models/transaction.dart';
import '../../core/state/active_project_state.dart';
import '../auth/auth_state.dart';
import '../contracts/contract_repository.dart';
import '../customers/customer_repository.dart';
import '../documents/document_repository.dart';
import '../project_comments/project_comments_screen.dart';
import '../projects/project_form_dialog.dart';
import '../projects/project_repository.dart';
import '../subcontractors/subcontractor_repository.dart';
import '../transactions/transaction_repository.dart';

class _DashboardData {
  _DashboardData(this.projects, this.transactions, this.customers, this.subcontractors, this.contracts);
  final List<Project> projects;
  final List<AppTransaction> transactions;
  final List<Customer> customers;
  final List<Subcontractor> subcontractors;
  final List<Contract> contracts;
}

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  late final ProjectRepository _projectRepo = ProjectRepository(context.read<ApiClient>());
  late final TransactionRepository _transactionRepo = TransactionRepository(context.read<ApiClient>());
  late final CustomerRepository _customerRepo = CustomerRepository(context.read<ApiClient>());
  late final SubcontractorRepository _subcontractorRepo = SubcontractorRepository(context.read<ApiClient>());
  late final ContractRepository _contractRepo = ContractRepository(context.read<ApiClient>());
  late final DocumentRepository _documentRepo = DocumentRepository(context.read<ApiClient>());

  late Future<_DashboardData> _future;
  final _currency = NumberFormat.currency(locale: 'tr_TR', symbol: '₺', decimalDigits: 0);
  final _dateFormat = DateFormat('dd.MM.yyyy');

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<_DashboardData> _load() async {
    final isStaff = context.read<AuthState>().currentUser?.isStaff ?? true;
    final results = await Future.wait([
      _projectRepo.list(),
      isStaff ? _transactionRepo.list() : Future.value(<AppTransaction>[]),
      isStaff ? _customerRepo.list() : Future.value(<Customer>[]),
      isStaff ? _subcontractorRepo.list() : Future.value(<Subcontractor>[]),
      isStaff ? _contractRepo.list() : Future.value(<Contract>[]),
    ]);
    return _DashboardData(
      results[0] as List<Project>,
      results[1] as List<AppTransaction>,
      results[2] as List<Customer>,
      results[3] as List<Subcontractor>,
      results[4] as List<Contract>,
    );
  }

  void _reload() => setState(() => _future = _load());

  Future<void> _createProject(_DashboardData data) async {
    final result = await showProjectFormDialog(
      context,
      projectRepo: _projectRepo,
      customerRepo: _customerRepo,
      subcontractorRepo: _subcontractorRepo,
      contractRepo: _contractRepo,
      documentRepo: _documentRepo,
      customers: data.customers,
      subcontractors: data.subcontractors,
      contracts: data.contracts,
    );
    if (result == null) return;
    _reload();
  }

  Future<void> _editProject(_DashboardData data, Project project) async {
    final result = await showProjectFormDialog(
      context,
      projectRepo: _projectRepo,
      customerRepo: _customerRepo,
      subcontractorRepo: _subcontractorRepo,
      contractRepo: _contractRepo,
      documentRepo: _documentRepo,
      customers: data.customers,
      subcontractors: data.subcontractors,
      contracts: data.contracts,
      existing: project,
    );
    if (result == null) return;
    _reload();
  }

  Future<void> _deleteProject(Project project) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Projeyi Sil'),
        content: Text('"${project.name}" projesini silmek istediğinizden emin misiniz? Bu işlem geri alınamaz.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('İptal')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Sil'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await _projectRepo.delete(project.id);
      if (!mounted) return;
      final activeProject = context.read<ActiveProjectState>();
      if (activeProject.activeProjectId == project.id) {
        await activeProject.setActiveProjectId(null);
      }
      _reload();
    } on ApiException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  void _printSummary() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Yazdırma özelliği yakında eklenecek')),
    );
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'Devam Ediyor':
        return const Color(0xFF2563EB);
      case 'Tamamlandı':
        return const Color(0xFF16A34A);
      case 'Askıda':
        return const Color(0xFFDC2626);
      default:
        return const Color(0xFF6B7280);
    }
  }

  @override
  Widget build(BuildContext context) {
    final activeProjectState = context.watch<ActiveProjectState>();
    final isStaff = context.watch<AuthState>().currentUser?.isStaff ?? true;

    return FutureBuilder<_DashboardData>(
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
        Project? activeProject;
        for (final p in data.projects) {
          if (p.id == activeProjectState.activeProjectId) {
            activeProject = p;
            break;
          }
        }

        final activeProjects = data.projects.where((p) => p.status == 'Devam Ediyor').length;
        final completedProjects = data.projects.where((p) => p.status == 'Tamamlandı').length;

        final recentProjects = [...data.projects]
          ..sort((a, b) => (b.createdAt ?? DateTime(0)).compareTo(a.createdAt ?? DateTime(0)));
        final topProjects = recentProjects.take(6).toList();

        final recentTransactions = [...data.transactions]
          ..sort((a, b) => b.date.compareTo(a.date));
        final topTransactions = recentTransactions.take(10).toList();

        return DefaultTabController(
          length: isStaff ? 2 : 1,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Card(
                  color: const Color(0xFF2563EB).withValues(alpha: 0.05),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.apartment_rounded, color: Color(0xFF2563EB), size: 26),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Aktif Proje', style: TextStyle(fontSize: 13, color: Colors.grey[600])),
                                  const SizedBox(height: 2),
                                  Text(
                                    activeProject?.name ?? 'Proje seçilmedi',
                                    style: TextStyle(
                                      fontSize: 17,
                                      fontWeight: activeProject != null ? FontWeight.w600 : FontWeight.w500,
                                      color: activeProject != null ? null : Colors.grey[600],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            SizedBox(
                              width: 260,
                              child: DropdownButtonFormField<String>(
                                initialValue: activeProjectState.activeProjectId,
                                isExpanded: true,
                                hint: const Text('Proje seçin'),
                                decoration: const InputDecoration(isDense: true),
                                items: data.projects
                                    .map((p) => DropdownMenuItem(value: p.id, child: Text('${p.name} (${p.status})', overflow: TextOverflow.ellipsis)))
                                    .toList(),
                                onChanged: (value) => activeProjectState.setActiveProjectId(value),
                              ),
                            ),
                            if (activeProject != null) ...[
                              IconButton(
                                tooltip: 'Proje Yorumları',
                                icon: const Icon(Icons.forum_outlined),
                                onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                                  builder: (_) => ProjectCommentsScreen(
                                    projectId: activeProject!.id,
                                    projectName: activeProject.name,
                                  ),
                                )),
                              ),
                              if (isStaff)
                                IconButton(
                                  tooltip: 'Seçimi temizle',
                                  icon: const Icon(Icons.close_rounded),
                                  onPressed: () => activeProjectState.setActiveProjectId(null),
                                ),
                            ],
                          ],
                        ),
                        if (activeProject != null) ...[
                          const SizedBox(height: 10),
                          Text(
                            isStaff
                                ? 'Tüm modüllerde (Gelir/Gider, Şantiye Defteri, Hakediş) bu proje otomatik olarak seçili olacak.'
                                : 'Sadece size açılan modülleri görüntüleyebilirsiniz. Öneri/açıklama yazmak için Yorumlar simgesini kullanın.',
                            style: TextStyle(fontSize: 12.5, color: Colors.grey[600]),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 16,
                  runSpacing: 12,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('Ana Sayfa', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
                        const SizedBox(height: 4),
                        Text('Proje genel görünümü ve özet bilgiler', style: TextStyle(color: Colors.grey[600])),
                      ],
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        OutlinedButton.icon(
                          onPressed: _printSummary,
                          icon: const Icon(Icons.print_outlined, size: 18),
                          label: const Text('Yazdır'),
                        ),
                        if (isStaff) ...[
                          const SizedBox(width: 10),
                          FilledButton.icon(
                            onPressed: () => _createProject(data),
                            icon: const Icon(Icons.add, size: 18),
                            label: const Text('Yeni Proje'),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: 260,
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: const Color(0xFF2563EB).withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            alignment: Alignment.center,
                            child: const Icon(Icons.folder_copy_rounded, color: Color(0xFF2563EB), size: 22),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text('Toplam Proje', style: TextStyle(color: Colors.grey[600], fontSize: 12.5)),
                                const SizedBox(height: 2),
                                Text('${data.projects.length}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20)),
                                const SizedBox(height: 2),
                                Text(
                                  'Aktif: $activeProjects, Tamamlanan: $completedProjects',
                                  style: TextStyle(color: Colors.grey[500], fontSize: 11.5),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 28),
                TabBar(
                  isScrollable: true,
                  tabAlignment: TabAlignment.start,
                  tabs: [
                    const Tab(text: 'Son Eklenen Projeler'),
                    if (isStaff) const Tab(text: 'Son İşlemler'),
                  ],
                ),
                const SizedBox(height: 16),
                SizedBox(
                  height: 520,
                  child: TabBarView(
                    children: [
                      _RecentProjectsPanel(
                        projects: topProjects,
                        statusColor: _statusColor,
                        onEdit: isStaff ? (project) => _editProject(data, project) : null,
                        onDelete: isStaff ? _deleteProject : null,
                      ),
                      if (isStaff)
                        _RecentTransactionsPanel(
                          transactions: topTransactions,
                          currency: _currency,
                          dateFormat: _dateFormat,
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _RecentProjectsPanel extends StatelessWidget {
  const _RecentProjectsPanel({
    required this.projects,
    required this.statusColor,
    required this.onEdit,
    required this.onDelete,
  });

  final List<Project> projects;
  final Color Function(String) statusColor;
  final void Function(Project)? onEdit;
  final void Function(Project)? onDelete;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Son Eklenen Projeler', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 12),
            Expanded(
              child: projects.isEmpty
                  ? Center(child: Text('Henüz proje eklenmemiş', style: TextStyle(color: Colors.grey[600])))
                  : GridView.builder(
                      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                        maxCrossAxisExtent: 320,
                        mainAxisExtent: 150,
                        crossAxisSpacing: 16,
                        mainAxisSpacing: 16,
                      ),
                      itemCount: projects.length,
                      itemBuilder: (context, index) {
                        final p = projects[index];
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
                                        p.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14.5),
                                      ),
                                    ),
                                    if (onEdit != null)
                                      IconButton(
                                        icon: const Icon(Icons.edit_outlined, size: 18),
                                        visualDensity: VisualDensity.compact,
                                        onPressed: () => onEdit!(p),
                                      ),
                                    if (onDelete != null)
                                      IconButton(
                                        icon: const Icon(Icons.delete_outline_rounded, size: 18),
                                        visualDensity: VisualDensity.compact,
                                        onPressed: () => onDelete!(p),
                                      ),
                                  ],
                                ),
                                Text(p.location ?? '-', style: TextStyle(color: Colors.grey[600], fontSize: 12.5)),
                                const Spacer(),
                                Align(
                                  alignment: Alignment.centerLeft,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: statusColor(p.status).withValues(alpha: 0.1),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      p.status,
                                      style: TextStyle(color: statusColor(p.status), fontSize: 11.5, fontWeight: FontWeight.w600),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RecentTransactionsPanel extends StatelessWidget {
  const _RecentTransactionsPanel({
    required this.transactions,
    required this.currency,
    required this.dateFormat,
  });

  final List<AppTransaction> transactions;
  final NumberFormat currency;
  final DateFormat dateFormat;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Son İşlemler', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 12),
            Expanded(
              child: transactions.isEmpty
                  ? Center(child: Text('Henüz işlem eklenmemiş', style: TextStyle(color: Colors.grey[600])))
                  : ListView.separated(
                      itemCount: transactions.length,
                      separatorBuilder: (_, _) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final t = transactions[index];
                        final isIncome = t.type == 'Gelir';
                        final amount = double.tryParse(t.amount) ?? 0;
                        DateTime? parsedDate;
                        try {
                          parsedDate = DateTime.parse(t.date);
                        } catch (_) {
                          parsedDate = null;
                        }
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: CircleAvatar(
                            backgroundColor: (isIncome ? Colors.green : Colors.red).withValues(alpha: 0.1),
                            child: Icon(
                              isIncome ? Icons.trending_up_rounded : Icons.trending_down_rounded,
                              color: isIncome ? Colors.green[700] : Colors.red[700],
                              size: 20,
                            ),
                          ),
                          title: Text(t.description?.isNotEmpty == true ? t.description! : t.isGrubu),
                          subtitle: Text(parsedDate != null ? dateFormat.format(parsedDate) : t.date),
                          trailing: Text(
                            '${isIncome ? '+' : '-'}${currency.format(amount)}',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: isIncome ? Colors.green[700] : Colors.red[700],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
