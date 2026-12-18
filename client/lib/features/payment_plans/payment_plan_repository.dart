import '../../core/api/api_client.dart';
import '../../core/models/payment_plan.dart';

class PaymentPlanRepository {
  PaymentPlanRepository(this._api);
  final ApiClient _api;

  Future<List<PaymentPlan>> list({String? projectId}) async {
    final data = await _api.get('/api/payment-plans', query: projectId != null ? {'projectId': projectId} : null) as List;
    return data.map((e) => PaymentPlan.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<PaymentPlan> create(PaymentPlan plan) async {
    final data = await _api.post('/api/payment-plans', data: plan.toJson());
    return PaymentPlan.fromJson(data as Map<String, dynamic>);
  }

  Future<PaymentPlan> update(String id, PaymentPlan plan) async {
    final data = await _api.patch('/api/payment-plans/$id', data: plan.toJson());
    return PaymentPlan.fromJson(data as Map<String, dynamic>);
  }

  Future<void> delete(String id) => _api.delete('/api/payment-plans/$id');
}
