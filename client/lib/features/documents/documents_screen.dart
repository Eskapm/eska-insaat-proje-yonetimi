import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/api/api_client.dart';
import '../../core/models/document_file.dart';
import '../../core/models/project.dart';
import '../auth/auth_state.dart';
import '../projects/project_repository.dart';
import 'document_form_dialog.dart';
import 'document_repository.dart';

class _ScreenData {
  _ScreenData(this.documents, this.projects);
  final List<DocumentFile> documents;
  final List<Project> projects;
}

class DocumentsScreen extends StatefulWidget {
  const DocumentsScreen({super.key});

  @override
  State<DocumentsScreen> createState() => _DocumentsScreenState();
}

class _DocumentsScreenState extends State<DocumentsScreen> {
  late final DocumentRepository _repo = DocumentRepository(context.read<ApiClient>());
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
    return _ScreenData(results[0] as List<DocumentFile>, results[1] as List<Project>);
  }

  void _reload() => setState(() => _future = _load());

  Future<void> _create(_ScreenData data) async {
    if (data.projects.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Önce bir proje eklemelisiniz')));
      return;
    }
    final projectId = _projectFilter ?? data.projects.first.id;
    final result = await showDocumentFormDialog(context, projects: data.projects, initialProjectId: projectId);
    if (result == null) return;
    try {
      final upload = await _repo.uploadFile(filePath: result.pickedFilePath!, fileName: result.pickedFileName!);
      await _repo.create(DocumentFile(
        id: '',
        projectId: projectId,
        name: result.name,
        category: result.category,
        fileUrl: upload['fileUrl'] as String,
        fileType: upload['fileType'] as String?,
        fileSize: upload['fileSize'] != null ? (upload['fileSize'] as num).toInt() : null,
        description: result.description,
      ));
      _reload();
    } on ApiException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> _edit(_ScreenData data, DocumentFile doc) async {
    final result = await showDocumentFormDialog(context, projects: data.projects, existing: doc);
    if (result == null) return;
    try {
      await _repo.update(doc.id, DocumentFile(
        id: doc.id,
        projectId: doc.projectId,
        name: result.name,
        category: result.category,
        fileUrl: doc.fileUrl,
        fileType: doc.fileType,
        fileSize: doc.fileSize,
        description: result.description,
      ));
      _reload();
    } on ApiException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> _delete(DocumentFile doc) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Dökümanı Sil'),
        content: const Text('Bu dökümanı silmek istediğinize emin misiniz?'),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Vazgeç')),
          FilledButton(onPressed: () => Navigator.of(context).pop(true), child: const Text('Sil')),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await _repo.delete(doc.id);
      _reload();
    } on ApiException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> _open(DocumentFile doc) async {
    final uri = Uri.parse('$defaultApiBaseUrl${doc.fileUrl}');
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Dosya açılamadı')));
    }
  }

  String _projectName(List<Project> projects, String id) =>
      projects.where((p) => p.id == id).map((p) => p.name).firstOrNull ?? '—';

  String _formatSize(int? bytes) {
    if (bytes == null) return '';
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  @override
  Widget build(BuildContext context) {
    final isStaff = context.watch<AuthState>().currentUser?.isStaff ?? true;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Dökümanlar'),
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
                : 'Dökümanlar yüklenirken hata oluştu';
            return Center(child: Text(message));
          }

          final data = snapshot.data!;
          final items = _projectFilter == null ? data.documents : data.documents.where((d) => d.projectId == _projectFilter).toList();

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
                        icon: const Icon(Icons.upload_file),
                        label: const Text('Yeni Döküman'),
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
                          final doc = items[index];
                          return Card(
                            child: ListTile(
                              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                              leading: const CircleAvatar(child: Icon(Icons.insert_drive_file_outlined)),
                              title: Text(doc.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                              subtitle: Text(
                                '${_projectName(data.projects, doc.projectId)} • ${doc.category}'
                                '${doc.fileSize != null ? ' • ${_formatSize(doc.fileSize)}' : ''}',
                              ),
                              onTap: () => _open(doc),
                              trailing: isStaff
                                  ? Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        IconButton(icon: const Icon(Icons.download_outlined, size: 20), onPressed: () => _open(doc)),
                                        IconButton(icon: const Icon(Icons.edit_outlined, size: 20), onPressed: () => _edit(data, doc)),
                                        IconButton(icon: const Icon(Icons.delete_outline, size: 20), onPressed: () => _delete(doc)),
                                      ],
                                    )
                                  : IconButton(icon: const Icon(Icons.download_outlined, size: 20), onPressed: () => _open(doc)),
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
