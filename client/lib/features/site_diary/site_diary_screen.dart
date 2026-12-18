import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_client.dart';
import '../../core/models/project.dart';
import '../../core/models/site_diary.dart';
import '../auth/auth_state.dart';
import '../projects/project_repository.dart';
import 'site_diary_form_dialog.dart';
import 'site_diary_repository.dart';

class _ScreenData {
  _ScreenData(this.entries, this.projects);
  final List<SiteDiaryEntry> entries;
  final List<Project> projects;
}

class SiteDiaryScreen extends StatefulWidget {
  const SiteDiaryScreen({super.key});

  @override
  State<SiteDiaryScreen> createState() => _SiteDiaryScreenState();
}

class _SiteDiaryScreenState extends State<SiteDiaryScreen> {
  late final SiteDiaryRepository _repo = SiteDiaryRepository(context.read<ApiClient>());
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
    return _ScreenData(results[0] as List<SiteDiaryEntry>, results[1] as List<Project>);
  }

  void _reload() => setState(() => _future = _load());

  Future<void> _create(_ScreenData data) async {
    if (data.projects.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Önce bir proje eklemelisiniz')));
      return;
    }
    final result = await showSiteDiaryFormDialog(context, projects: data.projects, initialProjectId: _projectFilter);
    if (result == null) return;
    try {
      await _repo.create(result);
      _reload();
    } on ApiException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> _edit(_ScreenData data, SiteDiaryEntry entry) async {
    final result = await showSiteDiaryFormDialog(context, projects: data.projects, existing: entry);
    if (result == null) return;
    try {
      await _repo.update(entry.id, result);
      _reload();
    } on ApiException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> _delete(SiteDiaryEntry entry) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Günlüğü Sil'),
        content: const Text('Bu şantiye günlüğü kaydını silmek istediğinize emin misiniz?'),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Vazgeç')),
          FilledButton(onPressed: () => Navigator.of(context).pop(true), child: const Text('Sil')),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await _repo.delete(entry.id);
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
        title: const Text('Şantiye Defteri'),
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
                : 'Şantiye günlüğü kayıtları yüklenirken hata oluştu';
            return Center(child: Text(message));
          }

          final data = snapshot.data!;
          final items =
              _projectFilter == null ? data.entries : data.entries.where((e) => e.projectId == _projectFilter).toList();
          items.sort((a, b) => b.date.compareTo(a.date));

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
                        label: const Text('Yeni Günlük'),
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
                          final e = items[index];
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
                                          '${_projectName(data.projects, e.projectId)}  •  ${e.date}',
                                          style: const TextStyle(fontWeight: FontWeight.w600),
                                        ),
                                      ),
                                      if (isStaff) ...[
                                        IconButton(icon: const Icon(Icons.edit_outlined, size: 20), onPressed: () => _edit(data, e)),
                                        IconButton(icon: const Icon(Icons.delete_outline, size: 20), onPressed: () => _delete(e)),
                                      ],
                                    ],
                                  ),
                                  if (e.weather != null)
                                    Text('Hava: ${e.weather}', style: TextStyle(color: Colors.grey[600], fontSize: 12.5)),
                                  const SizedBox(height: 6),
                                  Text(e.workDone),
                                  if (e.totalWorkers != null) ...[
                                    const SizedBox(height: 4),
                                    Text('${e.totalWorkers} işçi', style: TextStyle(color: Colors.grey[600], fontSize: 12.5)),
                                  ],
                                  if (e.issues != null && e.issues!.isNotEmpty) ...[
                                    const SizedBox(height: 4),
                                    Text('Sorunlar: ${e.issues}', style: const TextStyle(color: Color(0xFFDC2626), fontSize: 12.5)),
                                  ],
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
