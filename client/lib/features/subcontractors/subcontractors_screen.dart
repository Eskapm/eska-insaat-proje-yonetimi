import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_client.dart';
import '../../core/models/subcontractor.dart';
import '../../core/widgets/entity_list_screen.dart';
import 'subcontractor_form_dialog.dart';
import 'subcontractor_repository.dart';

class SubcontractorsScreen extends StatelessWidget {
  const SubcontractorsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final repo = SubcontractorRepository(context.read<ApiClient>());

    return EntityListScreen<Subcontractor>(
      title: 'Taşeronlar',
      addLabel: 'Yeni Taşeron',
      emptyMessage: 'Henüz taşeron eklenmedi',
      loader: repo.list,
      onAdd: (context, reload) async {
        final result = await showSubcontractorFormDialog(context);
        if (result == null) return;
        try {
          await repo.create(result);
          reload();
        } on ApiException catch (e) {
          if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
        }
      },
      itemBuilder: (context, subcontractor, reload) => Card(
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          leading: const CircleAvatar(child: Icon(Icons.engineering_outlined)),
          title: Text(subcontractor.name, style: const TextStyle(fontWeight: FontWeight.w600)),
          subtitle: Text([
            if (subcontractor.specialty != null) subcontractor.specialty!,
            if (subcontractor.phone != null) subcontractor.phone!,
          ].join(' • ')),
          trailing: IconButton(
            icon: const Icon(Icons.edit_outlined, size: 20),
            onPressed: () async {
              final result = await showSubcontractorFormDialog(context, existing: subcontractor);
              if (result == null) return;
              try {
                await repo.update(subcontractor.id, result);
                reload();
              } on ApiException catch (e) {
                if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
              }
            },
          ),
        ),
      ),
    );
  }
}
