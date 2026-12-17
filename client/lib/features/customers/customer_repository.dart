import '../../core/api/api_client.dart';
import '../../core/models/customer.dart';

class CustomerRepository {
  CustomerRepository(this._api);
  final ApiClient _api;

  Future<List<Customer>> list() async {
    final data = await _api.get('/api/customers') as List;
    return data.map((e) => Customer.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<Customer> create(Customer customer) async {
    final data = await _api.post('/api/customers', data: customer.toJson());
    return Customer.fromJson(data as Map<String, dynamic>);
  }

  Future<Customer> update(String id, Customer customer) async {
    final data = await _api.patch('/api/customers/$id', data: customer.toJson());
    return Customer.fromJson(data as Map<String, dynamic>);
  }

  Future<void> delete(String id) => _api.delete('/api/customers/$id');
}
