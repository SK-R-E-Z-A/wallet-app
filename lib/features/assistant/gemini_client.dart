import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

typedef Json = Map<String, Object?>;

/// A problem worth showing to the user, in plain words.
class GeminiException implements Exception {
  final String message;
  const GeminiException(this.message);

  @override
  String toString() => message;
}

/// Calls the Gemini Interactions API.
/// https://ai.google.dev/api/interactions-api
class GeminiClient {
  static const model = 'gemini-helium';
  static final _url = Uri.https('generativelanguage.googleapis.com', '/v1beta/interactions');

  final String apiKey;
  final http.Client httpClient;
  final Duration timeout;

  GeminiClient({
    required this.apiKey,
    required this.httpClient,
    this.timeout = const Duration(seconds: 60),
  });

  /// Sends the whole conversation and returns the steps the model produced.
  Future<List<Json>> create({
    required String systemInstruction,
    required List<Json> input,
    required List<Json> tools,
  }) async {
    final http.Response response;
    try {
      response = await httpClient
          .post(
            _url,
            headers: {'x-goog-api-key': apiKey, 'Content-Type': 'application/json'},
            body: jsonEncode({
              'model': model,
              'store': false, // do not keep the conversation on Google's servers
              'system_instruction': systemInstruction,
              'input': input,
              'tools': tools,
              'generation_config': {'thinking_level': 'low'},
            }),
          )
          .timeout(timeout);
    } on TimeoutException {
      throw const GeminiException('Gemini took too long to answer. Try again.');
    } on Exception {
      throw const GeminiException('Could not reach Gemini. Check your internet connection.');
    }

    Object? body;
    try {
      body = jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      body = null;
    }
    if (response.statusCode != 200) throw _errorFor(response.statusCode, body);
    if (body is! Map || body['steps'] is! List || body['status'] == 'failed') {
      throw const GeminiException('Gemini sent an answer this app could not read. Try again.');
    }
    return [for (final step in body['steps'] as List) Json.from(step as Map)];
  }

  GeminiException _errorFor(int status, Object? body) {
    final error = body is Map ? body['error'] : null;
    final detail = error is Map ? '${error['message'] ?? ''}' : '';
    if (status == 401 || status == 403 || (status == 400 && detail.toLowerCase().contains('api key'))) {
      return const GeminiException('Google did not accept your API key. Check it in Settings.');
    }
    if (status == 429) {
      return const GeminiException('You have reached your Gemini limit for now. Try again later.');
    }
    if (status >= 500) {
      return const GeminiException('Gemini is having problems right now. Try again in a minute.');
    }
    return GeminiException('Gemini could not handle that request (error $status).');
  }
}
