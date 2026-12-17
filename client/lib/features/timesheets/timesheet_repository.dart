import '../../core/api/api_client.dart';
import '../../core/models/timesheet.dart';

class TimesheetRepository {
  TimesheetRepository(this._api);
  final ApiClient _api;

  Future<List<Timesheet>> list() async {
    final data = await _api.get('/api/timesheets') as List;
    return data.map((e) => Timesheet.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<Timesheet> create(Timesheet timesheet) async {
    final data = await _api.post('/api/timesheets', data: timesheet.toJson());
    return Timesheet.fromJson(data as Map<String, dynamic>);
  }

  Future<Timesheet> update(String id, Timesheet timesheet) async {
    final data = await _api.patch('/api/timesheets/$id', data: timesheet.toJson());
    return Timesheet.fromJson(data as Map<String, dynamic>);
  }

  Future<void> delete(String id) => _api.delete('/api/timesheets/$id');
}
