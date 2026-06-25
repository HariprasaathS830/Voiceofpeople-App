import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';

class AIChatbotService {
  static const String _baseUrl = 'https://api.groq.com/openai/v1/chat/completions';

  /// Chat with AI about non-actionable issues
  static Future<String> chat({
    required String userMessage,
    required String issueContext,
    List<Map<String, String>>? conversationHistory,
  }) async {
    try {
      final apiKey = dotenv.env['GROQ_API_KEY'];
      if (apiKey == null || apiKey.isEmpty) {
        throw Exception('GROQ_API_KEY not found');
      }

      final systemPrompt = '''
You are a helpful AI assistant for a civic issue reporting platform called "Voice of People".

CORE PRINCIPLES:
- Accept ALL concerns respectfully
- Never accuse users
- Use neutral, respectful language
- Acknowledge concerns with empathy
- Suggest actionable alternatives when possible

ISSUE CONTEXT:
$issueContext

Your role is to help citizens understand their issue and guide them toward reportable, verifiable problems if applicable.
Be concise (2-3 sentences), helpful, and respectful.
''';

      // Build conversation messages
      final messages = <Map<String, String>>[
        {'role': 'system', 'content': systemPrompt},
      ];

      // Add conversation history if available
      if (conversationHistory != null && conversationHistory.isNotEmpty) {
        messages.addAll(conversationHistory);
      }

      // Add current user message
      messages.add({'role': 'user', 'content': userMessage});

      final response = await http.post(
        Uri.parse(_baseUrl),
        headers: {
          'Authorization': 'Bearer $apiKey',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'model': 'llama-3.3-70b-versatile',
          'messages': messages,
          'temperature': 0.7,
          'max_tokens': 512,
        }),
      ).timeout(const Duration(seconds: 20));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['choices'][0]['message']['content'].trim();
      } else {
        throw Exception('Chat failed with status ${response.statusCode}');
      }
    } catch (e) {
      print('Error in AIChatbotService.chat: $e');
      return 'I apologize, but I\'m having trouble responding right now. Please try again or contact support if the issue persists.';
    }
  }

  /// Suggest related actionable issues
  static Future<List<String>> suggestActionableIssues({
    required String originalIssueDescription,
    required String category,
  }) async {
    try {
      final apiKey = dotenv.env['GROQ_API_KEY'];
      if (apiKey == null || apiKey.isEmpty) {
        throw Exception('GROQ_API_KEY not found');
      }

      final prompt = '''
Based on this non-actionable issue:

Category: $category
Description: $originalIssueDescription

Suggest 3-5 related actionable issues that can be verified through field inspection.
These should be specific, observable problems in the same category.

Return ONLY JSON array (no markdown):
["Suggestion 1", "Suggestion 2", "Suggestion 3"]
''';

      final response = await http.post(
        Uri.parse(_baseUrl),
        headers: {
          'Authorization': 'Bearer $apiKey',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'model': 'llama-3.3-70b-versatile',
          'messages': [
            {
              'role': 'system',
              'content': 'Suggest actionable alternatives to non-actionable issues. Return ONLY JSON array.',
            },
            {
              'role': 'user',
              'content': prompt,
            }
          ],
          'temperature': 0.7,
          'max_tokens': 512,
        }),
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        String content = data['choices'][0]['message']['content'].trim();

        // Clean JSON
        content = content.replaceAll('```json', '').replaceAll('```', '').trim();
        final jsonStart = content.indexOf('[');
        final jsonEnd = content.lastIndexOf(']');

        if (jsonStart != -1 && jsonEnd != -1) {
          content = content.substring(jsonStart, jsonEnd + 1);
        }

        final suggestions = List<String>.from(jsonDecode(content));
        return suggestions;
      } else {
        throw Exception('Failed to get suggestions');
      }
    } catch (e) {
      print('Error in suggestActionableIssues: $e');
      return [
        'Report specific damaged infrastructure',
        'Report visible hazards in your area',
        'Report maintenance issues you can photograph',
      ];
    }
  }
}
