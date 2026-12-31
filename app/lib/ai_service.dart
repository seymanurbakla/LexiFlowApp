import 'dart:convert';

import 'package:http/http.dart' as http;

/// Writes example sentences with Gemini. The key comes from `--dart-define-from-file`, never from the code.
abstract final class AiService {
  static const _key = String.fromEnvironment('GEMINI_KEY');

  static bool get isAvailable => _key.isNotEmpty;

  static Future<String> exampleSentence(String word) async {
    final response = await http
        .post(
          Uri.https(
            'generativelanguage.googleapis.com',
            '/v1beta/models/gemini-flash-latest:generateContent',
          ),
          headers: {'Content-Type': 'application/json', 'x-goog-api-key': _key},
          body: jsonEncode({
            'contents': [
              {
                'parts': [
                  {'text': _prompt(word)},
                ],
              },
            ],
          }),
        )
        .timeout(const Duration(seconds: 30));
    if (response.statusCode != 200) throw Exception('HTTP ${response.statusCode}');
    final json = jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    return (json['candidates'][0]['content']['parts'][0]['text'] as String).trim();
  }

  static String _prompt(String word) =>
      '''
Generate an English example sentence for the word "$word".
Rules:
1. Use its most common meaning in YDS-style academic contexts.
2. Keep it short, clear, and suitable for B1-B2 learners.
3. Avoid rare meanings or heavy idioms.
4. Below the English sentence, provide the Turkish translation in parentheses.
Example format:
The committee will discuss the new proposal. (Komite yeni teklifi tartışacak.)

Respond ONLY with the formatted text, no extra markdown, quotes, or explanations.''';
}
