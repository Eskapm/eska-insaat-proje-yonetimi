import '../../core/api/api_client.dart';
import '../../core/models/project_comment.dart';

class ProjectCommentRepository {
  ProjectCommentRepository(this._api);
  final ApiClient _api;

  Future<List<ProjectComment>> list(String projectId) async {
    final data = await _api.get('/api/projects/$projectId/comments') as List;
    return data.map((e) => ProjectComment.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<ProjectComment> create(String projectId, String body) async {
    final data = await _api.post('/api/projects/$projectId/comments', data: {'body': body});
    return ProjectComment.fromJson(data as Map<String, dynamic>);
  }
}
