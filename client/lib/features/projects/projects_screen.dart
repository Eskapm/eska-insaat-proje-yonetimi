import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_client.dart';
import '../../core/models/contract.dart';
import '../../core/models/customer.dart';
import '../../core/models/project.dart';
import '../../core/models/subcontractor.dart';
import '../auth/auth_state.dart';
import '../contracts/contract_repository.dart';
import '../customers/customer_repository.dart';
import '../documents/document_repository.dart';
import '../subcontractors/subcontractor_repository.dart';
import 'project_form_dialog.dart';
import 'project_repository.dart';

class _ScreenData {
  _ScreenData(this.projects, this.customers, this.subcontractors, this.contracts);
  final List<Project> projects;
  final List<Customer> customers;
  final List<Subcontractor> subcontractors;
  final List<Contract> contracts;
}

class ProjectsScreen extends StatefulWidget {
  const ProjectsScreen({super.key});

  @override
  State<ProjectsScreen> createState() => _ProjectsScreenState();
}

class _ProjectsScreenState extends State<ProjectsScreen> {
  late final ProjectRepository _repo = ProjectRepository(context.read<ApiClient>());
  late final CustomerRepository _customerRepo = CustomerRepository(context.read<ApiClient>());
  late final SubcontractorRepository _subcontractorRepo = SubcontractorRepository(context.read<ApiClient>());
  late final ContractRepository _contractRepo = ContractRepository(context.read<ApiClient>());
  late final DocumentRepository _documentRepo = DocumentRepository(context.read<ApiClient>());

  late Future<_ScreenData> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<_ScreenData> _load() async {
    final results = await Future.wait([_repo.list(), _customerRepo.list(), _subcontractorRepo.list(), _contractRepo.list()]);
    return _ScreenData(
      results[0] as List<Project>,
      results[1] as List<Customer>,
      results[2] as List<Subcontractor>,
      results[3] as List<Contract>,
    );
  }

  void _reload() => setState(() => _future = _load());

  Future<void> _createProject(_ScreenData data) async {
    final result = await showProjectFormDialog(
      context,
      projectRepo: _repo,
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

  Future<void> _editProject(_ScreenData data, Project project) async {
    final result = await showProjectFormDialog(
      context,
      projectRepo: _repo,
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
    final isStaff = context.watch<AuthState>().currentUser?.isStaff ?? true;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Projeler'),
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
                : 'Projeler yüklenirken hata oluştu';
            return Center(child: Text(message));
          }
          final data = snapshot.data!;
          final projects = data.projects;

          return Stack(
            children: [
              projects.isEmpty
                  ? Center(
                      child: Text('Henüz proje eklenmedi', style: TextStyle(color: Colors.grey[600])),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
                      itemCount: projects.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final p = projects[index];
                        return Card(
                          child: ListTile(
                            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            title: Text(p.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                            subtitle: p.location != null ? Text(p.location!) : null,
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                  decoration: BoxDecoration(
                                    color: _statusColor(p.status).withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    p.status,
                                    style: TextStyle(color: _statusColor(p.status), fontSize: 12, fontWeight: FontWeight.w600),
                                  ),
                                ),
                                if (isStaff)
                                  IconButton(
                                    icon: const Icon(Icons.edit_outlined, size: 20),
                                    onPressed: () => _editProject(data, p),
                                  ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
              if (isStaff)
                Positioned(
                  right: 16,
                  bottom: 16,
                  child: FloatingActionButton.extended(
                    onPressed: () => _createProject(data),
                    icon: const Icon(Icons.add),
                    label: const Text('Yeni Proje'),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
