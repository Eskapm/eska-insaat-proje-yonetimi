import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_client.dart';
import '../../core/models/project.dart';
import '../../core/models/project_task.dart';
import '../auth/auth_state.dart';
import '../projects/project_repository.dart';
import 'project_task_form_dialog.dart';
import 'project_task_repository.dart';

class _ScreenData {
  _ScreenData(this.tasks, this.projects);
  final List<ProjectTask> tasks;
  final List<Project> projects;
}

class TasksScreen extends StatefulWidget {
  const TasksScreen({super.key});

  @override
  State<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends State<TasksScreen> {
  late final ProjectTaskRepository _repo = ProjectTaskRepository(context.read<ApiClient>());
  late final ProjectRepository _projectRepo = ProjectRepository(context.read<ApiClient>());

  late Future<_ScreenData> _future;
  String? _projectFilter;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<_ScreenData> _load() async {
    final results = await Future.wait([_repo.list(), _projectRepo.list()]);
    return _ScreenData(results[0] as List<ProjectTask>, results[1] as List<Project>);
  }

  void _reload() => setState(() => _future = _load());

  Future<void> _create(_ScreenData data) async {
    final result = await showProjectTaskFormDialog(context, projects: data.projects, initialProjectId: _projectFilter);
    if (result == null) return;
    try {
      await _repo.create(result);
      _reload();
    } on ApiException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> _edit(_ScreenData data, ProjectTask task) async {
    final result = await showProjectTaskFormDialog(context, projects: data.projects, existing: task);
    if (result == null) return;
    try {
      await _repo.update(task.id, result);
      _reload();
    } on ApiException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> _delete(ProjectTask task) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Görevi Sil'),
        content: const Text('Bu görevi silmek istediğinize emin misiniz?'),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Vazgeç')),
          FilledButton(onPressed: () => Navigator.of(context).pop(true), child: const Text('Sil')),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await _repo.delete(task.id);
      _reload();
    } on ApiException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  String? _projectName(List<Project> projects, String? id) =>
      id == null ? null : projects.where((p) => p.id == id).map((p) => p.name).firstOrNull;

  Color _priorityColor(String priority) {
    switch (priority) {
      case 'Acil':
        return const Color(0xFFDC2626);
      case 'Yüksek':
        return const Color(0xFFF59E0B);
      case 'Düşük':
        return const Color(0xFF6B7280);
      default:
        return const Color(0xFF2563EB);
    }
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'Tamamlandı':
        return const Color(0xFF16A34A);
      case 'Devam Ediyor':
        return const Color(0xFF2563EB);
      case 'İptal':
        return const Color(0xFF6B7280);
      default:
        return const Color(0xFFF59E0B);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isStaff = context.watch<AuthState>().currentUser?.isStaff ?? true;
    return Scaffold(
      appBar: AppBar(
        title: const Text('İş Programı'),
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
                : 'Görevler yüklenirken hata oluştu';
            return Center(child: Text(message));
          }

          final data = snapshot.data!;
          final tasks = _projectFilter == null
              ? data.tasks
              : data.tasks.where((t) => t.projectId == _projectFilter).toList();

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
                        label: const Text('Yeni Görev'),
                      ),
                    ],
                  ],
                ),
              ),
              Expanded(
                child: tasks.isEmpty
                    ? Center(child: Text('Kayıt bulunamadı', style: TextStyle(color: Colors.grey[600])))
                    : ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: tasks.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final task = tasks[index];
                          final projectName = _projectName(data.projects, task.projectId);
                          final doneCount = task.checklist.where((c) => c.completed).length;
                          return Card(
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(task.title, style: const TextStyle(fontWeight: FontWeight.w600)),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: _priorityColor(task.priority).withValues(alpha: 0.1),
                                          borderRadius: BorderRadius.circular(20),
                                        ),
                                        child: Text(
                                          task.priority,
                                          style: TextStyle(
                                              color: _priorityColor(task.priority), fontSize: 11.5, fontWeight: FontWeight.w600),
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: _statusColor(task.status).withValues(alpha: 0.1),
                                          borderRadius: BorderRadius.circular(20),
                                        ),
                                        child: Text(
                                          task.status,
                                          style: TextStyle(
                                              color: _statusColor(task.status), fontSize: 11.5, fontWeight: FontWeight.w600),
                                        ),
                                      ),
                                      if (isStaff) ...[
                                        IconButton(
                                            icon: const Icon(Icons.edit_outlined, size: 20), onPressed: () => _edit(data, task)),
                                        IconButton(icon: const Icon(Icons.delete_outline, size: 20), onPressed: () => _delete(task)),
                                      ],
                                    ],
                                  ),
                                  if (projectName != null || task.dueDate != null)
                                    Text(
                                      [
                                        ?projectName,
                                        if (task.dueDate != null) 'Bitiş: ${task.dueDate}',
                                      ].join('  •  '),
                                      style: TextStyle(color: Colors.grey[600], fontSize: 12.5),
                                    ),
                                  const SizedBox(height: 8),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(4),
                                    child: LinearProgressIndicator(
                                      value: (task.progress / 100).clamp(0, 1),
                                      minHeight: 6,
                                      backgroundColor: Colors.grey[200],
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '%${task.progress} tamamlandı'
                                    '${task.checklist.isNotEmpty ? '  •  $doneCount/${task.checklist.length} alt görev' : ''}',
                                    style: TextStyle(color: Colors.grey[600], fontSize: 11.5),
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
