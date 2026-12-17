import '../../core/api/api_client.dart';
import '../../core/models/invoice.dart';

class InvoiceRepository {
  InvoiceRepository(this._api);
  final ApiClient _api;

  Future<List<Invoice>> list() async {
    final data = await _api.get('/api/invoices') as List;
    return data.map((e) => Invoice.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<Invoice> create(Invoice invoice) async {
    final data = await _api.post('/api/invoices', data: invoice.toJson());
    return Invoice.fromJson(data as Map<String, dynamic>);
  }

  Future<Invoice> update(String id, Invoice invoice) async {
    final data = await _api.patch('/api/invoices/$id', data: invoice.toJson());
    return Invoice.fromJson(data as Map<String, dynamic>);
  }

  Future<void> delete(String id) => _api.delete('/api/invoices/$id');
}
