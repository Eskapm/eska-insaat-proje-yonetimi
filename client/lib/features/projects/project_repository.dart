import '../../core/api/api_client.dart';
import '../../core/models/project.dart';

class ProjectRepository {
  ProjectRepository(this._api);
  final ApiClient _api;

  Future<List<Project>> list() async {
    final data = await _api.get('/api/projects') as List;
    return data.map((e) => Project.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<Project> create(Project project) async {
    final data = await _api.post('/api/projects', data: project.toJson());
    return Project.fromJson(data as Map<String, dynamic>);
  }

  Future<Project> update(String id, Project project) async {
    final data = await _api.patch('/api/projects/$id', data: project.toJson());
    return Project.fromJson(data as Map<String, dynamic>);
  }

  /// Projenin yalnızca belirtilen alanlarını günceller (ör. yeni oluşturulan
  /// sözleşmeyi projeye geri bağlamak için `{contractId: ...}`).
  Future<Project> patchFields(String id, Map<String, dynamic> fields) async {
    final data = await _api.patch('/api/projects/$id', data: fields);
    return Project.fromJson(data as Map<String, dynamic>);
  }

  Future<void> delete(String id) => _api.delete('/api/projects/$id');
}
