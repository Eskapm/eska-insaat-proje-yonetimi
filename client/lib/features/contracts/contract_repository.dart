import '../../core/api/api_client.dart';
import '../../core/models/contract.dart';

class ContractRepository {
  ContractRepository(this._api);
  final ApiClient _api;

  Future<List<Contract>> list({String? projectId}) async {
    final data = await _api.get('/api/contracts', query: projectId != null ? {'projectId': projectId} : null) as List;
    return data.map((e) => Contract.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<Contract> create(Contract contract) async {
    final data = await _api.post('/api/contracts', data: contract.toJson());
    return Contract.fromJson(data as Map<String, dynamic>);
  }

  Future<Contract> update(String id, Contract contract) async {
    final data = await _api.patch('/api/contracts/$id', data: contract.toJson());
    return Contract.fromJson(data as Map<String, dynamic>);
  }

  Future<void> delete(String id) => _api.delete('/api/contracts/$id');

  Future<List<ContractLineItem>> listLineItems(String contractId) async {
    final data = await _api.get('/api/contracts/$contractId/line-items') as List;
    return data.map((e) => ContractLineItem.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<ContractLineItem> createLineItem(String contractId, ContractLineItem item) async {
    final data = await _api.post('/api/contracts/$contractId/line-items', data: item.toJson());
    return ContractLineItem.fromJson(data as Map<String, dynamic>);
  }

  Future<ContractLineItem> updateLineItem(String id, ContractLineItem item) async {
    final data = await _api.patch('/api/contract-line-items/$id', data: item.toJson());
    return ContractLineItem.fromJson(data as Map<String, dynamic>);
  }

  Future<void> deleteLineItem(String id) => _api.delete('/api/contract-line-items/$id');

  Future<void> deleteLineItemsByContract(String contractId) => _api.delete('/api/contracts/$contractId/line-items');
}
