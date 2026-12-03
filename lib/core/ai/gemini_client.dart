import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'package:fitme/core/ai/ai_key_service.dart';

/// Thrown with a message that is safe to show the user.
class GeminiException implements Exception {
  final String message;
  const GeminiException(this.message);
  @override
  String toString() => message;
}

/// Calls Gemini with the user's own key and returns the model's JSON reply.
///
/// Same routing as the diet services: try gemini-2.5-flash, then
/// gemini-1.5-flash, with two short retries each.
abstract final class GeminiClient {
  static const _models = ['gemini-2.5-flash', 'gemini-1.5-flash'];
  static const _retryDelays = [1, 2];

  static Future<Map<String, dynamic>> generateJson({
    required String prompt,
    required Map<String, dynamic> schema,
    double temperature = 0.3,
    String tag = 'AI',
  }) async {
    if (!AiKeyService.hasKey) {
      throw const GeminiException('Add your AI key in Settings to use this.');
    }
    final body = jsonEncode({
      'contents': [
        {
          'role': 'user',
          'parts': [
            {'text': prompt},
          ],
        },
      ],
      'generationConfig': {
        'temperature': temperature,
        'responseMimeType': 'application/json',
        'responseSchema': schema,
      },
    });

    final raw = await _postWithFallback(body, tag);
    try {
      final data = jsonDecode(raw) as Map<String, dynamic>;
      final text = data['candidates'][0]['content']['parts'][0]['text'];
      final decoded = jsonDecode(text as String);
      if (decoded is Map<String, dynamic>) return decoded;
    } catch (e) {
      debugPrint('[$tag] Could not read Gemini reply: $e');
    }
    throw const GeminiException(
      "The AI's reply couldn't be read. Please try again.",
    );
  }

  static Future<String> _postWithFallback(String body, String tag) async {
    Object? lastError;
    for (final model in _models) {
      final url = Uri.parse(
        'https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent',
      );
      for (var attempt = 0; attempt <= _retryDelays.length; attempt++) {
        try {
          final res = await http
              .post(url, headers: AiKeyService.headers(), body: body)
              .timeout(const Duration(seconds: 40));
          if (res.statusCode == 200) return res.body;

          debugPrint('[$tag] $model attempt ${attempt + 1}: ${res.statusCode}');
          if (res.statusCode == 400 || res.statusCode == 403) {
            throw const GeminiException(
              'Your AI key was rejected. Check it in Settings.',
            );
          }
          if (res.statusCode == 429 && res.body.contains('limit: 0')) {
            throw const GeminiException(
              'AI quota used up for this key. Try again later or use another key.',
            );
          }
          lastError = 'HTTP ${res.statusCode}';
          if (res.statusCode == 404) break; // model unavailable: next model
        } on GeminiException {
          rethrow;
        } catch (e) {
          debugPrint('[$tag] $model network error: $e');
          lastError = e;
        }
        if (attempt < _retryDelays.length) {
          await Future.delayed(Duration(seconds: _retryDelays[attempt]));
        }
      }
    }
    debugPrint('[$tag] all models failed: $lastError');
    throw const GeminiException(
      "Couldn't reach the AI. Check your connection and try again.",
    );
  }
}
