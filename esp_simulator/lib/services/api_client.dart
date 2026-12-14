import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/app_settings.dart';
import '../models/esp_device.dart';

class SendResult {
  SendResult({this.statusCode, this.body = '', this.error});

  final int? statusCode;
  final String body;
  final String? error;

  bool get ok =>
      error == null &&
      statusCode != null &&
      statusCode! >= 200 &&
      statusCode! < 300;
}

class ApiClient {
  /// Même requête que le firmware : POST JSON avec
  /// `Authorization: Token <API_TOKEN>` (en-tête et préfixe réglables).
  /// - token vide  => aucun en-tête d'authentification
  /// - useBadToken => faux token (test « intrusion »)
  Future<SendResult> post({
    required AppSettings settings,
    required EspDevice device,
    required Object payload,
  }) async {
    final token = device.useBadToken
        ? 'faux-token-${DateTime.now().millisecondsSinceEpoch}'
        : device.token;

    final headers = <String, String>{'Content-Type': 'application/json'};
    if (token.isNotEmpty) {
      headers[settings.tokenHeader] = '${settings.tokenPrefix}$token';
    }

    try {
      final res = await http
          .post(
            Uri.parse(settings.baseUrl),
            headers: headers,
            body: jsonEncode(payload),
          )
          .timeout(Duration(seconds: settings.timeoutSec));
      return SendResult(statusCode: res.statusCode, body: res.body);
    } on TimeoutException {
      return SendResult(error: 'délai dépassé');
    } catch (e) {
      return SendResult(error: e.toString());
    }
  }
}
