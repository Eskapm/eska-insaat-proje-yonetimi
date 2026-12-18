import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../core/models/document_file.dart';
import '../../core/models/project.dart';

class DocumentFormResult {
  DocumentFormResult({required this.name, required this.category, this.description, this.pickedFilePath, this.pickedFileName});
  final String name;
  final String category;
  final String? description;
  final String? pickedFilePath;
  final String? pickedFileName;
}

Future<DocumentFormResult?> showDocumentFormDialog(
  BuildContext context, {
  required List<Project> projects,
  DocumentFile? existing,
  String? initialProjectId,
}) {
  return showDialog<DocumentFormResult>(
    context: context,
    builder: (context) => _DocumentFormDialog(projects: projects, existing: existing, initialProjectId: initialProjectId),
  );
}

class _DocumentFormDialog extends StatefulWidget {
  const _DocumentFormDialog({required this.projects, this.existing, this.initialProjectId});
  final List<Project> projects;
  final DocumentFile? existing;
  final String? initialProjectId;

  @override
  State<_DocumentFormDialog> createState() => _DocumentFormDialogState();
}

class _DocumentFormDialogState extends State<_DocumentFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late String _category;
  late final TextEditingController _description;
  String? _pickedFilePath;
  String? _pickedFileName;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _name = TextEditingController(text: e?.name ?? '');
    _category = e?.category ?? documentCategories.first;
    _description = TextEditingController(text: e?.description ?? '');
  }

  @override
  void dispose() {
    for (final c in [_name, _description]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png', 'doc', 'docx', 'xls', 'xlsx'],
    );
    if (result == null || result.files.isEmpty) return;
    final file = result.files.single;
    if (file.path == null) return;
    setState(() {
      _pickedFilePath = file.path;
      _pickedFileName = file.name;
      if (_name.text.trim().isEmpty) {
        _name.text = file.name;
      }
    });
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    if (widget.existing == null && _pickedFilePath == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Lütfen bir dosya seçin')));
      return;
    }
    Navigator.of(context).pop(DocumentFormResult(
      name: _name.text.trim(),
      category: _category,
      description: _description.text.trim().isEmpty ? null : _description.text.trim(),
      pickedFilePath: _pickedFilePath,
      pickedFileName: _pickedFileName,
    ));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.existing == null ? 'Yeni Döküman' : 'Dökümanı Düzenle'),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (widget.existing == null) ...[
                  OutlinedButton.icon(
                    onPressed: _pickFile,
                    icon: const Icon(Icons.attach_file),
                    label: Text(_pickedFileName ?? 'Dosya Seç (PDF, Tarama vb.)'),
                  ),
                  const SizedBox(height: 12),
                ],
                TextFormField(
                  controller: _name,
                  decoration: const InputDecoration(labelText: 'Döküman Adı'),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Zorunlu alan' : null,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _category,
                  decoration: const InputDecoration(labelText: 'Kategori'),
                  items: documentCategories.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                  onChanged: (v) => setState(() => _category = v ?? _category),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _description,
                  decoration: const InputDecoration(labelText: 'Açıklama'),
                  maxLines: 2,
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Vazgeç')),
        FilledButton(onPressed: _submit, child: const Text('Kaydet')),
      ],
    );
  }
}
