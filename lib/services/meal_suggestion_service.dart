import 'dart:convert';
import 'package:fitsense/services/secrets.dart';
import 'package:http/http.dart' as http;

class MealSuggestionService {
  static final MealSuggestionService _instance = MealSuggestionService._internal();

  factory MealSuggestionService() => _instance;

  MealSuggestionService._internal();

  Future<Map<String, dynamic>> getMealInfoFromGemini(String mealDescription) async {
    const String url = 'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent?key=$geminiApiKey';
    final headers = {'Content-Type': 'application/json'};
    final prompt = '''
    Analyze the following meal description and provide an estimated calorie count and a simple meal name.
    Description: "$mealDescription"
    Provide the response as a JSON object with two keys: "mealName" (a string) and "estimatedCalories" (a number).
    For example: {"mealName": "Chicken Salad", "estimatedCalories": 350}
    Only return a valid JSON object, without any markdown, backticks, or other formatting.
    ''';
    final body = jsonEncode({'contents':[{'parts':[{'text': prompt}]}], 'generationConfig': {'responseMimeType': 'application/json'}});

    try {
      final response = await http.post(Uri.parse(url), headers: headers, body: body);

      print('Gemini API Status Code: ${response.statusCode}');
      print('Gemini API Response Body: ${response.body}');

      if (response.statusCode == 200) {
        final jsonResponse = jsonDecode(response.body);

        if (jsonResponse['candidates'] == null || jsonResponse['candidates'].isEmpty) {
           print('No candidates in Gemini response.');
           return {'success': false, 'error': 'Invalid response from analysis service.'};
        }

        final text = jsonResponse['candidates'][0]['content']['parts'][0]['text'];
        print('Extracted text from Gemini: $text');

        try {
          final mealInfo = jsonDecode(text);
          print('Parsed meal info: $mealInfo');
          return {
            'success': true,
            'mealName': mealInfo['mealName'],
            'estimatedCalories': mealInfo['estimatedCalories']
          };
        } catch(e) {
          print('Error decoding JSON from Gemini: $e');
          return {'success': false, 'error': 'Could not parse analysis result.'};
        }
      } else {
        print('Gemini API Error: ${response.body}');
        return {'success': false, 'error': 'Failed to get data from Gemini. Error: ${response.reasonPhrase}'};
      }
    } catch (e) {
      print('Error calling Gemini API: $e');
      return {'success': false, 'error': 'An error occurred while contacting the analysis service.'};
    }
  }
}
