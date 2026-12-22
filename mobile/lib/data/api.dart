import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'json.dart';

class RequestFailed implements Exception {
  final int status;
  final String message;
  RequestFailed(this.status, this.message);
  @override
  String toString() => message;
}

Uri serverOrigin(String address, {bool allowLan = false}) {
  final u = Uri.parse(address.trim());
  final ip = InternetAddress.tryParse(u.host);
  final local =
      ip != null &&
      ip.type == InternetAddressType.IPv4 &&
      ip.address == u.host &&
      RegExp(
        r'^(10\.|192\.168\.|172\.(1[6-9]|2\d|3[01])\.|127\.)',
      ).hasMatch(u.host);
  if ((u.scheme != 'https' && !(allowLan && u.scheme == 'http' && local)) ||
      u.host.isEmpty ||
      u.userInfo.isNotEmpty ||
      u.hasQuery ||
      u.hasFragment ||
      (u.path.isNotEmpty && u.path != '/') ||
      u.port < 1 ||
      u.port > 65535) {
    throw const FormatException(
      'Use HTTPS or enable HTTP for a private IPv4 address',
    );
  }
  return u;
}

Future<http.Response> sendRequest(
  String path, {
  required String url,
  required String token,
  Json? payload,
}) async {
  final origin = serverOrigin(url, allowLan: true);
  final req =
      http.Request(
          payload == null ? 'GET' : 'POST',
          Uri.parse('${origin.origin}/api/v1/$path'),
        )
        ..followRedirects = false
        ..headers.addAll({
          'X-Kalendae': 'android',
          'Content-Type': 'application/json',
          if (path != 'login' && token.isNotEmpty)
            'Authorization': 'Bearer $token',
        });
  if (payload != null) req.bodyBytes = utf8.encode(jsonEncode(payload));
  final response = await req
      .send()
      .then(http.Response.fromStream)
      .timeout(const Duration(seconds: 12));
  if (response.statusCode != 200) {
    throw RequestFailed(
      response.statusCode,
      'HTTP ${response.statusCode} · $path',
    );
  }
  return response;
}
