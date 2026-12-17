import '../../core/api/api_client.dart';
import '../../core/models/subcontractor.dart';

class SubcontractorRepository {
  SubcontractorRepository(this._api);
  final ApiClient _api;

  Future<List<Subcontractor>> list() async {
    final data = await _api.get('/api/subcontractors') as List;
    return data.map((e) => Subcontractor.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<Subcontractor> create(Subcontractor subcontractor) async {
    final data = await _api.post('/api/subcontractors', data: subcontractor.toJson());
    return Subcontractor.fromJson(data as Map<String, dynamic>);
  }

  Future<Subcontractor> update(String id, Subcontractor subcontractor) async {
    final data = await _api.patch('/api/subcontractors/$id', data: subcontractor.toJson());
    return Subcontractor.fromJson(data as Map<String, dynamic>);
  }

  Future<void> delete(String id) => _api.delete('/api/subcontractors/$id');
}
