import '../../core/api/api_client.dart';
import '../../core/models/team_member.dart';

class TeamRepository {
  TeamRepository(this._api);
  final ApiClient _api;

  Future<List<TeamMember>> list() async {
    final data = await _api.get('/api/team') as List;
    return data.map((e) => TeamMember.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<TeamMember> create(TeamMemberInput input) async {
    final data = await _api.post('/api/team', data: input.toJson());
    return TeamMember.fromJson(data as Map<String, dynamic>);
  }

  Future<TeamMember> update(String id, TeamMemberInput input) async {
    final data = await _api.patch('/api/team/$id', data: input.toJson());
    return TeamMember.fromJson(data as Map<String, dynamic>);
  }

  Future<void> delete(String id) => _api.delete('/api/team/$id');
}
