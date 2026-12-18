import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_client.dart';
import '../../core/models/project_comment.dart';
import 'project_comment_repository.dart';

/// Bir projeye ait öneri/açıklama akışı. Müşteri hesapları da dahil olmak
/// üzere herkes yorum ekleyebilir; hiçbir düzenleme/silme işlemi yoktur —
/// bu ekran kasıtlı olarak salt-okunur bir geçmiş + yeni yorum ekleme sunar.
class ProjectCommentsScreen extends StatefulWidget {
  const ProjectCommentsScreen({super.key, required this.projectId, required this.projectName});
  final String projectId;
  final String projectName;

  @override
  State<ProjectCommentsScreen> createState() => _ProjectCommentsScreenState();
}

class _ProjectCommentsScreenState extends State<ProjectCommentsScreen> {
  late final ProjectCommentRepository _repo = ProjectCommentRepository(context.read<ApiClient>());
  late Future<List<ProjectComment>> _future;
  final _bodyController = TextEditingController();
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _future = _repo.list(widget.projectId);
  }

  @override
  void dispose() {
    _bodyController.dispose();
    super.dispose();
  }

  void _reload() => setState(() => _future = _repo.list(widget.projectId));

  Future<void> _send() async {
    final text = _bodyController.text.trim();
    if (text.isEmpty) return;
    setState(() => _sending = true);
    try {
      await _repo.create(widget.projectId, text);
      _bodyController.clear();
      _reload();
    } on ApiException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Yorumlar — ${widget.projectName}'),
        actions: [
          IconButton(onPressed: _reload, icon: const Icon(Icons.refresh)),
          const SizedBox(width: 8),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: FutureBuilder<List<ProjectComment>>(
              future: _future,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  final message = snapshot.error is ApiException
                      ? (snapshot.error as ApiException).message
                      : 'Yorumlar yüklenirken hata oluştu';
                  return Center(child: Text(message));
                }
                final comments = [...snapshot.data ?? []]
                  ..sort((a, b) => (b.createdAt ?? DateTime(0)).compareTo(a.createdAt ?? DateTime(0)));
                if (comments.isEmpty) {
                  return Center(child: Text('Henüz yorum yok', style: TextStyle(color: Colors.grey[600])));
                }
                return ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: comments.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final c = comments[index];
                    final isCustomer = c.authorRole == 'customer';
                    return Card(
                      child: ListTile(
                        leading: CircleAvatar(
                          child: Icon(isCustomer ? Icons.person_pin_outlined : Icons.badge_outlined),
                        ),
                        title: Text(c.authorName, style: const TextStyle(fontWeight: FontWeight.w600)),
                        subtitle: Text(c.body),
                        trailing: c.createdAt == null
                            ? null
                            : Text(
                                '${c.createdAt!.day.toString().padLeft(2, '0')}.${c.createdAt!.month.toString().padLeft(2, '0')}.${c.createdAt!.year}',
                                style: TextStyle(color: Colors.grey[600], fontSize: 12),
                              ),
                        isThreeLine: true,
                      ),
                    );
                  },
                );
              },
            ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: TextField(
                    controller: _bodyController,
                    minLines: 1,
                    maxLines: 4,
                    decoration: const InputDecoration(
                      hintText: 'Öneri veya açıklama yazın...',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  onPressed: _sending ? null : _send,
                  icon: const Icon(Icons.send_rounded),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
