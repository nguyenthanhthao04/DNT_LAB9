import 'dart:convert';

import 'package:http/http.dart' as http;

class ApiException implements Exception {
  ApiException(this.statusCode, this.body);

  final int statusCode;
  final String body;

  @override
  String toString() => 'API error ($statusCode): $body';
}

class NetworkHelper {
  NetworkHelper(this.url, {http.Client? client})
    : _client = client ?? http.Client();

  final Uri url;
  final http.Client _client;

  Future<dynamic> getData() async {
    final response = await _client.get(url);
    if (response.statusCode != 200) {
      throw ApiException(response.statusCode, response.body);
    }
    return jsonDecode(response.body);
  }
}
