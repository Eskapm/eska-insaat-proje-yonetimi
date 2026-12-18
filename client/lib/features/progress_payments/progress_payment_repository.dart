import '../../core/api/api_client.dart';
import '../../core/models/progress_payment.dart';

class ProgressPaymentRepository {
  ProgressPaymentRepository(this._api);
  final ApiClient _api;

  Future<List<ProgressPayment>> list() async {
    final data = await _api.get('/api/progress-payments') as List;
    return data.map((e) => ProgressPayment.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<ProgressPayment> create(ProgressPayment payment) async {
    final data = await _api.post('/api/progress-payments', data: payment.toRequestJson());
    return ProgressPayment.fromJson(data as Map<String, dynamic>);
  }

  Future<ProgressPayment> update(String id, ProgressPayment payment) async {
    final data = await _api.patch('/api/progress-payments/$id', data: payment.toRequestJson());
    return ProgressPayment.fromJson(data as Map<String, dynamic>);
  }

  Future<void> delete(String id) => _api.delete('/api/progress-payments/$id');

  Future<ProgressPayment> approve(String id) async {
    final data = await _api.post('/api/progress-payments/$id/approve') as Map<String, dynamic>;
    return ProgressPayment.fromJson(data['payment'] as Map<String, dynamic>);
  }
}
