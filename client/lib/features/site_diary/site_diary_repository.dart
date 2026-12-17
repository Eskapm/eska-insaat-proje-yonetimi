import '../../core/api/api_client.dart';
import '../../core/models/site_diary.dart';

class SiteDiaryRepository {
  SiteDiaryRepository(this._api);
  final ApiClient _api;

  Future<List<SiteDiaryEntry>> list() async {
    final data = await _api.get('/api/site-diary') as List;
    return data.map((e) => SiteDiaryEntry.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<SiteDiaryEntry> create(SiteDiaryEntry entry) async {
    final data = await _api.post('/api/site-diary', data: entry.toJson());
    return SiteDiaryEntry.fromJson(data as Map<String, dynamic>);
  }

  Future<SiteDiaryEntry> update(String id, SiteDiaryEntry entry) async {
    final data = await _api.patch('/api/site-diary/$id', data: entry.toJson());
    return SiteDiaryEntry.fromJson(data as Map<String, dynamic>);
  }

  Future<void> delete(String id) => _api.delete('/api/site-diary/$id');
}
