import '../../core/api/api_client.dart';
import '../../core/models/transaction.dart';

class TransactionRepository {
  TransactionRepository(this._api);
  final ApiClient _api;

  Future<List<AppTransaction>> list() async {
    final data = await _api.get('/api/transactions') as List;
    return data.map((e) => AppTransaction.fromJson(e as Map<String, dynamic>)).toList();
  }
}
