import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_client.dart';
import '../../core/models/customer.dart';
import '../../core/widgets/entity_list_screen.dart';
import 'customer_form_dialog.dart';
import 'customer_repository.dart';

class CustomersScreen extends StatelessWidget {
  const CustomersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final repo = CustomerRepository(context.read<ApiClient>());

    return EntityListScreen<Customer>(
      title: 'Müşteriler',
      addLabel: 'Yeni Müşteri',
      emptyMessage: 'Henüz müşteri eklenmedi',
      loader: repo.list,
      onAdd: (context, reload) async {
        final result = await showCustomerFormDialog(context);
        if (result == null) return;
        try {
          await repo.create(result);
          reload();
        } on ApiException catch (e) {
          if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
        }
      },
      itemBuilder: (context, customer, reload) => Card(
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          leading: const CircleAvatar(child: Icon(Icons.business_rounded)),
          title: Text(customer.displayName, style: const TextStyle(fontWeight: FontWeight.w600)),
          subtitle: Text([
            if (customer.contactPerson != null) customer.contactPerson!,
            if (customer.phone != null) customer.phone!,
          ].join(' • ')),
          trailing: IconButton(
            icon: const Icon(Icons.edit_outlined, size: 20),
            onPressed: () async {
              final result = await showCustomerFormDialog(context, existing: customer);
              if (result == null) return;
              try {
                await repo.update(customer.id, result);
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
