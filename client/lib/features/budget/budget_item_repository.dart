import '../../core/api/api_client.dart';
import '../../core/models/budget_item.dart';

class BudgetItemRepository {
  BudgetItemRepository(this._api);
  final ApiClient _api;

  Future<List<BudgetItem>> list() async {
    final data = await _api.get('/api/budget-items') as List;
    return data.map((e) => BudgetItem.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<BudgetItem> create(BudgetItem item) async {
    final data = await _api.post('/api/budget-items', data: item.toJson());
    return BudgetItem.fromJson(data as Map<String, dynamic>);
  }

  Future<BudgetItem> update(String id, BudgetItem item) async {
    final data = await _api.patch('/api/budget-items/$id', data: item.toJson());
    return BudgetItem.fromJson(data as Map<String, dynamic>);
  }

  Future<void> delete(String id) => _api.delete('/api/budget-items/$id');
}
