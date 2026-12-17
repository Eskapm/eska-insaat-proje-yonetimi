import '../../core/api/api_client.dart';
import '../../core/models/project_task.dart';

class ProjectTaskRepository {
  ProjectTaskRepository(this._api);
  final ApiClient _api;

  Future<List<ProjectTask>> list() async {
    final data = await _api.get('/api/tasks') as List;
    return data.map((e) => ProjectTask.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<ProjectTask> create(ProjectTask task) async {
    final data = await _api.post('/api/tasks', data: task.toJson());
    return ProjectTask.fromJson(data as Map<String, dynamic>);
  }

  Future<ProjectTask> update(String id, ProjectTask task) async {
    final data = await _api.patch('/api/tasks/$id', data: task.toJson());
    return ProjectTask.fromJson(data as Map<String, dynamic>);
  }

  Future<void> delete(String id) => _api.delete('/api/tasks/$id');
}
