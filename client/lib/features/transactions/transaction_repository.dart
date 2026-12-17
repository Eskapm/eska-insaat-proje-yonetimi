import '../../core/api/api_client.dart';
import '../../core/models/transaction.dart';

class TransactionRepository {
  TransactionRepository(this._api);
  final ApiClient _api;

  Future<List<AppTransaction>> list() async {
    final data = await _api.get('/api/transactions') as List;
    return data.map((e) => AppTransaction.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<AppTransaction> create(AppTransaction transaction) async {
    final data = await _api.post('/api/transactions', data: transaction.toJson());
    return AppTransaction.fromJson(data as Map<String, dynamic>);
  }

  Future<AppTransaction> update(String id, AppTransaction transaction) async {
    final data = await _api.patch('/api/transactions/$id', data: transaction.toJson());
    return AppTransaction.fromJson(data as Map<String, dynamic>);
  }

  Future<void> delete(String id) => _api.delete('/api/transactions/$id');
}
