import 'dart:convert';

import 'package:http/http.dart' as http;

class ApiException implements Exception {
  ApiException(this.message, {this.statusCode});
  final String message;
  final int? statusCode;
  @override
  String toString() => message;
}

class ProRequiredException extends ApiException {
  ProRequiredException() : super('Upgrade to Pro to unlock this content.', statusCode: 403);
}

class ApiClient {
  ApiClient(this.baseUrl, {http.Client? client, this.token}) : client = client ?? http.Client();
  final String baseUrl;
  final http.Client client;
  final String? token;
  Future<dynamic> request(String path, {Map<String, dynamic>? body}) async {
    final uri = Uri.parse('${baseUrl.replaceAll(RegExp(r'/$'), '')}/$path');
    final headers = <String, String>{'Content-Type': 'application/json', if (token != null) 'Authorization': 'Bearer $token'};
    final response = body == null
        ? await client.get(uri, headers: headers)
        : await client.post(uri, headers: headers, body: jsonEncode(body));
    dynamic decoded;
    try {
      decoded = jsonDecode(utf8.decode(response.bodyBytes));
    } catch (_) {
      throw ApiException('Unexpected response from the server.', statusCode: response.statusCode);
    }
    if (response.statusCode == 403 && decoded is Map && decoded['code'] == 'PRO_REQUIRED') throw ProRequiredException();
    if (response.statusCode < 200 || response.statusCode >= 300 || decoded is! Map || decoded['success'] != true) {
      throw ApiException(
        decoded is Map && decoded['message'] is String ? decoded['message'] as String : 'Server error (${response.statusCode}).',
        statusCode: response.statusCode,
      );
    }
    return decoded['data'];
  }
}
