import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app/config.dart';
import 'api.dart';
import 'auth.dart';

String _str(dynamic v) => v is String ? v : '';
Map<String, dynamic> _map(dynamic v) => v is Map ? Map<String, dynamic>.from(v) : {};

class BillingPlan {
  BillingPlan.fromJson(Map<String, dynamic> j)
    : code = _str(j['code']),
      name = _str(j['name']),
      amountBdt = (j['priceBdt'] ?? j['amountBdt']) is num ? ((j['priceBdt'] ?? j['amountBdt']) as num).toInt() : 0;
  final String code, name;
  final int amountBdt;
}

class BillingPlansResponse {
  BillingPlansResponse.fromJson(Map<String, dynamic> j)
    : plans = (j['plans'] is List ? j['plans'] as List : []).whereType<Map>().map((e) => BillingPlan.fromJson(_map(e))).toList(),
      bkash = _map(j['bkash']);
  final List<BillingPlan> plans;
  final Map<String, dynamic> bkash;
}

class PaymentRequestItem {
  PaymentRequestItem.fromJson(Map<String, dynamic> j)
    : id = _str(j['id']),
      planCode = _str(j['planCode']),
      amountBdt = j['amountBdt'] is num ? (j['amountBdt'] as num).toInt() : 0,
      paymentMethod = _str(j['paymentMethod']),
      bkashNumberUsed = _str(j['bkashNumberUsed']),
      senderPhone = _str(j['senderPhone']),
      transactionId = _str(j['transactionId']),
      status = _str(j['status']),
      adminNote = _str(j['adminNote']),
      reviewedAt = _str(j['reviewedAt']),
      createdAt = _str(j['createdAt']);
  final String id, planCode, paymentMethod, bkashNumberUsed, senderPhone, transactionId, status, adminNote, reviewedAt, createdAt;
  final int amountBdt;
}

class MyPaymentsResponse {
  MyPaymentsResponse.fromJson(Map<String, dynamic> j)
    : membership = _map(j['membership']),
      payments = (j['payments'] is List ? j['payments'] as List : [])
          .whereType<Map>()
          .map((e) => PaymentRequestItem.fromJson(_map(e)))
          .toList();
  final Map<String, dynamic> membership;
  final List<PaymentRequestItem> payments;
}

final billingPlansProvider = FutureProvider<BillingPlansResponse>(
  (ref) async => BillingPlansResponse.fromJson(_map(await ApiClient(AppConfig.apiUrl, token: ref.watch(authProvider).value?.token).request('billing/plans'))),
);
final paymentsProvider = FutureProvider<MyPaymentsResponse>((ref) async {
  final token = ref.watch(authProvider).value?.token;
  if (token == null) return MyPaymentsResponse.fromJson({});
  return MyPaymentsResponse.fromJson(_map(await ApiClient(AppConfig.apiUrl, token: token).request('billing/my-payments')));
});
