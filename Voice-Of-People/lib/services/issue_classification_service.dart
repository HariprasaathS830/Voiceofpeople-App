import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import '../models/issue_model.dart';

class IssueClassificationService {
  static const String _baseUrl = 'https://api.groq.com/openai/v1/chat/completions';

  /// Classify an issue as actionable, conditionally actionable, or non-actionable
  static Future<Map<String, dynamic>> classifyIssue({
    required String title,
    required IssueCategory category,
    required String description,
    required String location,
  }) async {
    try {
      final apiKey = dotenv.env['GROQ_API_KEY'];
      if (apiKey == null || apiKey.isEmpty) {
        throw Exception('GROQ_API_KEY not found in environment variables');
      }

      final categoryName = IssueModel.getCategoryDisplayName(category);

      final prompt = '''
You are an AI system for classifying civic issues reported by citizens. Your task is to determine if an issue is:
1. ACTIONABLE - Can be verified and addressed through field inspection by volunteers
2. CONDITIONALLY_ACTIONABLE - Requires specific conditions or further information to verify
3. NON_ACTIONABLE - Cannot be verified through field inspection (opinions, requests, political matters)

ISSUE DETAILS:
Title: $title
Category: $categoryName
Description: $description
Location: $location

CLASSIFICATION RULES:
- ACTIONABLE: Physical infrastructure problems, visible conditions (potholes, broken lights, water leaks, garbage, damaged roads, etc.)
- CONDITIONALLY_ACTIONABLE: Issues that depend on time/conditions (intermittent power cuts, periodic flooding, water supply timing issues)
- NON_ACTIONABLE: Opinions about governance, political demands, personal requests, complaints about policies, non-verifiable claims

Return ONLY valid JSON (no markdown):
{
  "actionability": "ACTIONABLE" | "CONDITIONALLY_ACTIONABLE" | "NON_ACTIONABLE",
  "reason": "brief explanation why this classification was chosen",
  "suggestions": "helpful suggestions for the citizen (if non-actionable, suggest related actionable alternatives)",
  "confidence": 0.0 to 1.0
}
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
              'content': 'You are a civic issue classifier. Classify issues as ACTIONABLE, CONDITIONALLY_ACTIONABLE, or NON_ACTIONABLE. Return ONLY valid JSON.',
            },
            {
              'role': 'user',
              'content': prompt,
            }
          ],
          'temperature': 0.2,
          'max_tokens': 1024,
        }),
      ).timeout(const Duration(seconds: 20));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        String content = data['choices'][0]['message']['content'].trim();

        // Clean JSON
        content = content.replaceAll('```json', '').replaceAll('```', '').trim();
        final jsonStart = content.indexOf('{');
        final jsonEnd = content.lastIndexOf('}');

        if (jsonStart != -1 && jsonEnd != -1) {
          content = content.substring(jsonStart, jsonEnd + 1);
        }

        final result = jsonDecode(content);

        // Validate response
        if (!result.containsKey('actionability')) {
          throw Exception('Invalid response format');
        }

        // Convert actionability to enum
        IssueActionability actionability;
        switch (result['actionability'].toString().toUpperCase()) {
          case 'ACTIONABLE':
            actionability = IssueActionability.actionable;
            break;
          case 'CONDITIONALLY_ACTIONABLE':
            actionability = IssueActionability.conditionallyActionable;
            break;
          case 'NON_ACTIONABLE':
            actionability = IssueActionability.nonActionable;
            break;
          default:
            actionability = IssueActionability.actionable; // Default to actionable
        }

        return {
          'actionability': actionability,
          'reason': result['reason'] ?? 'Classification completed',
          'suggestions': result['suggestions'] ?? '',
          'confidence': (result['confidence'] ?? 0.8).toDouble(),
        };
      } else {
        print('Classification API Error: ${response.statusCode}');
        throw Exception('Classification failed with status ${response.statusCode}');
      }
    } catch (e) {
      print('Error in classifyIssue: $e');

      // Default to actionable in case of error (accept all complaints)
      return {
        'actionability': IssueActionability.actionable,
        'reason': 'Classification unavailable, defaulting to actionable',
        'suggestions': '',
        'confidence': 0.5,
      };
    }
  }

  /// Generate AI response for non-actionable issues
  static Future<String> generateNonActionableResponse({
    required String title,
    required IssueCategory category,
    required String description,
    String? suggestions,
  }) async {
    try {
      final apiKey = dotenv.env['GROQ_API_KEY'];
      if (apiKey == null || apiKey.isEmpty) {
        throw Exception('GROQ_API_KEY not found');
      }

      final categoryName = IssueModel.getCategoryDisplayName(category);

      final prompt = '''
You are a helpful AI assistant for a civic issue reporting platform. A citizen has reported an issue that cannot be directly verified through field inspection.

ISSUE:
Title: $title
Category: $categoryName
Description: $description

YOUR TASK:
1. Acknowledge the citizen's concern with respect and empathy
2. Explain why direct field verification is not applicable
3. Suggest related actionable alternatives they could report instead
4. Use neutral, respectful language

${suggestions != null ? 'SUGGESTIONS TO INCLUDE: $suggestions' : ''}

Write a helpful response in 2-3 paragraphs. Be concise, respectful, and solution-oriented.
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
              'content': 'You are a helpful civic assistant. Provide respectful, empathetic responses to citizens. Suggest actionable alternatives.',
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
        return data['choices'][0]['message']['content'].trim();
      } else {
        throw Exception('Failed to generate response');
      }
    } catch (e) {
      print('Error in generateNonActionableResponse: $e');
      return 'Thank you for sharing your concern. While we are unable to verify this through field inspection, we encourage you to report any specific, observable issues in your area that can be addressed by our volunteers.';
    }
  }
}
