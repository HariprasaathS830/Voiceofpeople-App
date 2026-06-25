import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';

class GroqService {
  static const String _baseUrl = 'https://api.groq.com/openai/v1/chat/completions';
  
  /// Verify voter details directly against PDF text using only Voter ID and State
  static Future<Map<String, dynamic>> verifyVoter({
    required String voterId,
    required String state,
    required String pdfText,
  }) async {
    try {
      final apiKey = dotenv.env['GROQ_API_KEY'];
      if (apiKey == null || apiKey.isEmpty) {
        throw Exception('GROQ_API_KEY not found in environment variables');
      }

      // Limit PDF text to avoid token limits (keep first 100000 characters)
      final limitedPdfText = pdfText.length > 100000 
          ? pdfText.substring(0, 100000) 
          : pdfText;

      final prompt = '''
You are a precise voter verification system. You MUST search ONLY in the provided PDF text data below. DO NOT check any database or external source.

SEARCH CRITERIA PROVIDED BY USER:
- Voter ID: $voterId
- State: $state

VOTER LIST PDF TEXT DATA:
$limitedPdfText

YOUR TASK:
1. Search for the EXACT Voter ID "$voterId" in the PDF text above (case-insensitive, ignore spaces and special characters)
2. If found, extract ALL available information for that voter from the PDF text
3. Verify that the voter record is from the state: $state (if state information is available in PDF)

MATCHING RULES:
- Voter ID must match exactly (ignore case, extra spaces, and special characters like hyphens)
- Examples of matching IDs: "ABC1234567" matches "abc1234567", "ABC-123-4567", "ABC 1234567"
- IMPORTANT: Only search in the PDF text provided above
- If the voter ID is NOT found in the PDF text, return verified: false

RESPONSE FORMAT (Return ONLY valid JSON, no markdown, no code blocks):

If voter IS FOUND in PDF text:
{
  "verified": true,
  "voterData": {
    "voterId": "exact voter ID from PDF",
    "name": "full name from PDF",
    "guardianName": "guardian/father/mother name from PDF",
    "relation": "relationship type (Father/Mother/Husband/Other)",
    "age": 25,
    "gender": "Male/Female/Other",
    "houseNumber": "house number from PDF",
    "constituencyNo": "constituency number if available",
    "constituencyName": "constituency name if available",
    "sectionNo": "section number if available",
    "serialNo": "serial number if available"
  },
  "message": "Voter verified successfully in $state voter list PDF."
}

If voter is NOT FOUND in PDF text:
{
  "verified": false,
  "voterData": null,
  "message": "No matching voter found in PDF. Voter ID '$voterId' not found in $state voter list. Please verify your Voter ID."
}

CRITICAL RULES:
- Return ONLY valid JSON
- NO markdown formatting (no ```json or ``` blocks)
- NO additional text or explanations
- Search ONLY in the provided PDF text data
- If voter ID is not in the PDF text, return verified: false
- Be thorough in searching for the voter ID, check all variations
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
              'content': 'You are a precise voter verification system. Search ONLY in the provided PDF text. Return ONLY valid JSON without markdown formatting. Match voter records based on Voter ID from PDF text and extract all available information.'
            },
            {
              'role': 'user',
              'content': prompt,
            }
          ],
          'temperature': 0.1, // Low temperature for precise matching
          'max_tokens': 2048,
          'top_p': 0.9,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final content = data['choices'][0]['message']['content'];
        
        print('Raw API Response: $content');
        
        // Clean up any potential markdown code blocks or extra formatting
        String cleanedContent = content.trim();
        
        // Remove markdown code blocks
        if (cleanedContent.startsWith('```json')) {
          cleanedContent = cleanedContent.substring(7);
        } else if (cleanedContent.startsWith('```')) {
          cleanedContent = cleanedContent.substring(3);
        }
        
        if (cleanedContent.endsWith('```')) {
          cleanedContent = cleanedContent.substring(0, cleanedContent.length - 3);
        }
        
        cleanedContent = cleanedContent.trim();
        
        // Find JSON object in the response
        final jsonStart = cleanedContent.indexOf('{');
        final jsonEnd = cleanedContent.lastIndexOf('}');
        
        if (jsonStart != -1 && jsonEnd != -1 && jsonEnd > jsonStart) {
          cleanedContent = cleanedContent.substring(jsonStart, jsonEnd + 1);
        }
        
        print('Cleaned JSON: $cleanedContent');
        
        final result = jsonDecode(cleanedContent);
        
        // Validate the response structure
        if (!result.containsKey('verified') || !result.containsKey('message')) {
          throw Exception('Invalid response format from AI');
        }
        
        // Ensure voterData has required fields if verified
        if (result['verified'] == true && result['voterData'] != null) {
          final voterData = result['voterData'] as Map<String, dynamic>;
          
          // Ensure essential fields exist
          voterData['voterId'] ??= voterId;
          
          // Ensure name exists (critical field)
          if (voterData['name'] == null || voterData['name'].toString().isEmpty) {
            voterData['name'] = 'Name not found in PDF';
          }
        }
        
        return result;
      } else {
        final errorBody = response.body;
        print('Groq API Error: ${response.statusCode} - $errorBody');
        throw Exception('Groq API Error: ${response.statusCode}');
      }
    } catch (e) {
      print('Error in GroqService.verifyVoter: $e');
      
      // Return a structured error response
      return {
        'verified': false,
        'voterData': null,
        'message': 'Verification failed: ${e.toString()}. Please try again.',
      };
    }
  }

  /// Test connection to Groq API
  static Future<bool> testConnection() async {
    try {
      final apiKey = dotenv.env['GROQ_API_KEY'];
      if (apiKey == null || apiKey.isEmpty) {
        print('GROQ_API_KEY not found');
        return false;
      }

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
              'role': 'user',
              'content': 'Test connection. Respond with: {"status":"ok"}',
            }
          ],
          'max_tokens': 20,
        }),
      ).timeout(const Duration(seconds: 15));

      return response.statusCode == 200;
    } catch (e) {
      print('Groq API connection test failed: $e');
      return false;
    }
  }
  
  /// Extract voter information from a specific section of PDF text
  /// This is a helper method for chunked processing if needed
  static Future<Map<String, dynamic>> extractVoterFromSection({
    required String voterId,
    required String pdfSection,
    String? state,
  }) async {
    try {
      final apiKey = dotenv.env['GROQ_API_KEY'];
      if (apiKey == null || apiKey.isEmpty) {
        throw Exception('GROQ_API_KEY not found');
      }

      final stateInfo = state != null ? ' (State: $state)' : '';
      final prompt = '''
Extract voter information for Voter ID: $voterId$stateInfo from this PDF text section:

$pdfSection

Search for the voter ID in the text (case-insensitive, ignore spaces and special characters) and extract all available information.

Return ONLY JSON format (no markdown):
{
  "found": true,
  "voterId": "ID",
  "name": "full name",
  "guardianName": "guardian name",
  "relation": "relation type",
  "age": number,
  "gender": "gender",
  "houseNumber": "house number",
  "constituencyNo": "const number",
  "constituencyName": "const name",
  "sectionNo": "section",
  "serialNo": "serial"
}

If not found in this section, return: {"found": false}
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
            {'role': 'system', 'content': 'Extract voter data from PDF text. Return ONLY valid JSON.'},
            {'role': 'user', 'content': prompt}
          ],
          'temperature': 0.1,
          'max_tokens': 1024,
        }),
      );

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
        
        return jsonDecode(content);
      }
      
      return {'found': false};
    } catch (e) {
      print('Error extracting voter section: $e');
      return {'found': false};
    }
  }



  /// Alternative: Use regex-based search first, then AI for extraction (FASTEST)
static Future<Map<String, dynamic>> verifyVoterHybrid({
  required String voterId,
  required String state,
  required String pdfText,
}) async {
  try {
    final apiKey = dotenv.env['GROQ_API_KEY'];
    if (apiKey == null || apiKey.isEmpty) {
      throw Exception('GROQ_API_KEY not found');
    }

    print('Using hybrid search for Voter ID: $voterId');
    
    // Step 1: Find the voter ID using regex (fast, no API call)
    final normalizedVoterId = voterId.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');
    final pattern = RegExp(
      normalizedVoterId.split('').join(r'[\s\-]*'),
      caseSensitive: false,
    );
    
    final match = pattern.firstMatch(pdfText);
    
    if (match == null) {
      print('Voter ID not found in PDF text');
      return {
        'verified': false,
        'voterData': null,
        'message': 'No matching voter found in PDF. Voter ID \'$voterId\' not found in $state voter list.',
      };
    }
    
    print('Found voter ID at position ${match.start}');
    
    // Step 2: Extract surrounding context (1000 chars before and after)
    final contextStart = (match.start - 1000).clamp(0, pdfText.length);
    final contextEnd = (match.end + 1000).clamp(0, pdfText.length);
    final context = pdfText.substring(contextStart, contextEnd);
    
    print('Extracted context length: ${context.length} characters');
    
    // Step 3: Use AI to extract structured data from context only
    final prompt = '''
Extract voter information from this text snippet containing Voter ID "$voterId":

$context

Return ONLY JSON format (no markdown):
{
  "verified": true,
  "voterData": {
    "voterId": "$voterId",
    "name": "full name",
    "guardianName": "guardian name",
    "relation": "Father/Mother/Husband",
    "age": number,
    "gender": "Male/Female",
    "houseNumber": "house number",
    "constituencyNo": "constituency number",
    "constituencyName": "constituency name",
    "sectionNo": "section",
    "serialNo": "serial"
  }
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
          {'role': 'system', 'content': 'Extract voter data. Return ONLY JSON.'},
          {'role': 'user', 'content': prompt}
        ],
        'temperature': 0.1,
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
      
      print('Cleaned JSON response: $content');
      
      final result = jsonDecode(content);
      
      if (result['voterData'] != null) {
        result['voterData']['voterId'] ??= voterId;
        result['voterData']['name'] ??= 'Name not found';
        result['message'] = 'Voter verified successfully in $state voter list PDF.';
      }
      
      return result;
    }
    
    return {
      'verified': false,
      'voterData': null,
      'message': 'Failed to extract voter details.',
    };
    
  } catch (e) {
    print('Error in hybrid verification: $e');
    return {
      'verified': false,
      'voterData': null,
      'message': 'Verification failed: ${e.toString()}',
    };
  }
}
  /// Batch verify multiple voters (useful for processing multiple records)
  static Future<List<Map<String, dynamic>>> batchVerifyVoters({
    required List<String> voterIds,
    required String state,
    required String pdfText,
  }) async {
    final results = <Map<String, dynamic>>[];
    
    for (final voterId in voterIds) {
      try {
        final result = await verifyVoter(
          voterId: voterId,
          state: state,
          pdfText: pdfText,
        );
        results.add(result);
        
        // Add small delay to avoid rate limiting
        await Future.delayed(const Duration(milliseconds: 500));
      } catch (e) {
        print('Error verifying voter $voterId: $e');
        results.add({
          'verified': false,
          'voterData': null,
          'message': 'Error: ${e.toString()}',
        });
      }
    }
    
    return results;
  }

  /// Search for voter by partial information (fallback method)
  static Future<Map<String, dynamic>> searchVoterByPartialInfo({
    required String searchQuery,
    required String pdfText,
  }) async {
    try {
      final apiKey = dotenv.env['GROQ_API_KEY'];
      if (apiKey == null || apiKey.isEmpty) {
        throw Exception('GROQ_API_KEY not found');
      }

      final limitedPdfText = pdfText.length > 100000 
          ? pdfText.substring(0, 100000) 
          : pdfText;

      final prompt = '''
Search for voter information using this search query: "$searchQuery"

PDF TEXT:
$limitedPdfText

Find the most relevant voter record that matches the search query (could be partial ID, name, etc.)

Return ONLY JSON (no markdown):
{
  "found": true,
  "matches": [
    {
      "voterId": "ID",
      "name": "name",
      "houseNumber": "house",
      "constituencyName": "constituency"
    }
  ],
  "message": "Found matching records"
}

If no match: {"found": false, "message": "No matches found"}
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
            {'role': 'system', 'content': 'Search voter records from PDF. Return ONLY JSON.'},
            {'role': 'user', 'content': prompt}
          ],
          'temperature': 0.2,
          'max_tokens': 2048,
        }),
      );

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
        
        return jsonDecode(content);
      }
      
      return {'found': false, 'message': 'Search failed'};
    } catch (e) {
      print('Error in partial search: $e');
      return {'found': false, 'message': 'Error: ${e.toString()}'};
    }
  }
}