import 'dart:convert';
import 'package:http/http.dart' as http;

class ApiService {
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://127.0.0.1:8000',
  );

  Future<String> sendMessage(
    List<Map<String, String>> messages,
  ) async {
    final response = await http
        .post(
          Uri.parse('$baseUrl/chat'),
          headers: {
            'Content-Type': 'application/json',
          },
          body: jsonEncode({
            'messages': messages,
          }),
        )
        .timeout(const Duration(seconds: 130));

    if (response.statusCode != 200) {
      throw Exception('Erreur API : ${response.statusCode}');
    }

    final data = jsonDecode(response.body);
    return data['answer'] as String;
  }

  Stream<String> sendMessageStream(
    List<Map<String, String>> messages,
  ) async* {
    final client = http.Client();
    try {
      final request = http.Request(
        'POST',
        Uri.parse('$baseUrl/chat/stream'),
      )
        ..headers['Content-Type'] = 'application/json'
        ..body = jsonEncode({
          'messages': messages,
        });

      final streamedResponse =
          await client.send(request).timeout(const Duration(seconds: 130));

      if (streamedResponse.statusCode != 200) {
        throw Exception('Erreur API : ${streamedResponse.statusCode}');
      }

      await for (final line in streamedResponse.stream
          .transform(utf8.decoder)
          .transform(const LineSplitter())) {
        if (line.trim().isEmpty) continue;
        final data = jsonDecode(line) as Map<String, dynamic>;
        final chunk = data['chunk'] as String?;
        if (chunk != null && chunk.isNotEmpty) {
          yield chunk;
        }
      }
    } finally {
      client.close();
    }
  }
}
