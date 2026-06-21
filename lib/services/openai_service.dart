import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';

class OpenAIService {
  // IMPORTANT: Ensure this URL points to your deployed Cloud Function
  final String _cloudFunctionBaseUrl = 'https://us-central1-ai-story-generator-project.cloudfunctions.net'; 
  
  // This is used to check if the developer forgot to replace the placeholder URL.
  // It should NOT match your actual _cloudFunctionBaseUrl.
  static const String _placeholderUrlSignature = 'YOUR_CLOUD_FUNCTION_BASE_URL_PLACEHOLDER'; 

  OpenAIService() {
    if (_cloudFunctionBaseUrl.contains(_placeholderUrlSignature) || _cloudFunctionBaseUrl.isEmpty) {
      debugPrint("CRITICAL WARNING: OpenAIService - Cloud Function URL is a placeholder or empty. Please update it with the actual deployed function's base URL!");
    } else {
      debugPrint("OpenAIService initialized. Base URL for functions: $_cloudFunctionBaseUrl");
    }
  }

  // Private helper method to make the HTTP POST call to the Cloud Function
  Future<String> _callStoryFunction(String endpoint, Map<String, dynamic> body) async {
    final String fullUrl = '$_cloudFunctionBaseUrl/$endpoint';
    
    if (fullUrl.contains(_placeholderUrlSignature) || _cloudFunctionBaseUrl.isEmpty) { // Double check
         throw Exception('Story generation service URL is not configured correctly in OpenAIService.');
    }

    debugPrint("Calling Cloud Function: $fullUrl");
    debugPrint("Request Body (first 100 chars): ${jsonEncode(body).substring(0, (jsonEncode(body).length > 100 ? 100 : jsonEncode(body).length))}...");
    
    try {
      final response = await http.post(
        Uri.parse(fullUrl),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(body),
      );

      debugPrint('Cloud Function ($endpoint) Status Code: ${response.statusCode}');
      String responseBodyForLog = response.body;
      if (responseBodyForLog.length > 300) {
          responseBodyForLog = "${responseBodyForLog.substring(0, 300)}...";
      }
      debugPrint('Cloud Function ($endpoint) Response Body: $responseBodyForLog');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['story'] != null && data['story'] is String) {
          return data['story'] as String;
        } else {
          debugPrint("Error: 'story' field missing or not a string in Cloud Function response. Data: $data");
          throw Exception('Failed to get story: Unexpected response format from server.');
        }
      } else {
        debugPrint("Error from Cloud Function (HTTP ${response.statusCode}): ${response.body}");
        String errorMessage = "Failed to generate story. Server error (Code: ${response.statusCode}).";
        try {
            final errorData = jsonDecode(response.body);
            if(errorData['error'] != null && errorData['error'] is String) {
                 errorMessage = errorData['error'];
            } else if (errorData['message'] != null && errorData['message'] is String) {
                 errorMessage = errorData['message'];
            }
        } catch(e) { 
            if (response.body.isNotEmpty) {
                errorMessage += " Details: ${response.body.substring(0, response.body.length > 100 ? 100 : response.body.length)}...";
            }
        }
        throw Exception(errorMessage);
      }
    } catch (e) {
      debugPrint('Error calling Cloud Function ($endpoint): $e');
      if (e is Exception) rethrow; // Re-throw if it's already an Exception
      throw Exception('Could not connect to the story generation service.'); // Wrap other errors
    }
  }

  // Main method to generate a story from images and/or text prompt
  Future<String> generateStory({
    List<String>? imageUrls, // Optional: List of Firebase Storage URLs for images
    String? textPrompt,    // Optional: User-provided text prompt
  }) async {
    // At least one input (images or text) must be provided
    if ((imageUrls == null || imageUrls.isEmpty) && 
        (textPrompt == null || textPrompt.trim().isEmpty)) {
      throw Exception("Please provide images or a text prompt to generate a story.");
    }
    
    Map<String, dynamic> requestBody = {};
    if (imageUrls != null && imageUrls.isNotEmpty) {
      requestBody['image_urls'] = imageUrls;
    }
    if (textPrompt != null && textPrompt.trim().isNotEmpty) {
      requestBody['text_prompt'] = textPrompt.trim();
    }
    
    // The Cloud Function endpoint name is 'generateStoryOpenAI'
    return _callStoryFunction('generateStoryOpenAI', requestBody);
  }
}