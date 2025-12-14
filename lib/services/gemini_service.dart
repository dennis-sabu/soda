import 'dart:convert';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:google_generative_ai/google_generative_ai.dart';

class GeminiService {
  GenerativeModel? _model;
  final Map<String, Map<String, dynamic>> _cache = {}; // Simple cache
  int _currentKeyIndex = 0; // Track which API key we're using
  final List<String> _apiKeys = [];

  GeminiService() {
    // Load all available API keys
    final key1 = dotenv.env['GOOGLE_API_KEY'];
    final key2 = dotenv.env['GOOGLE_API_KEY2'];
    final key3 = dotenv.env['GOOGLE_API_KEY3'];
    
    // Add keys in priority order (newest first)
    if (key3 != null && key3.isNotEmpty) _apiKeys.add(key3); // KEY3 (newest)
    if (key2 != null && key2.isNotEmpty) _apiKeys.add(key2); // KEY2
    if (key1 != null && key1.isNotEmpty) _apiKeys.add(key1); // KEY1 (original)
    
    if (_apiKeys.isEmpty) {
      print('⚠️ No API keys found in .env file!');
    } else {
      print('🔑 Loaded ${_apiKeys.length} API key(s)');
      _initializeModel();
    }
  }

  void _initializeModel() {
    if (_apiKeys.isEmpty) return;
    
    _model = GenerativeModel(
      model: 'gemini-2.0-flash-exp', // Latest Gemini 2.0 Flash model
      apiKey: _apiKeys[_currentKeyIndex],
      generationConfig: GenerationConfig(
        temperature: 0.3, // Low temperature for consistent, factual data
        responseMimeType: 'application/json', // Force JSON response format
      )
    );
    print('🔧 Using API Key #${_currentKeyIndex + 1}');
  }

  void _switchToNextKey() {
    if (_apiKeys.length <= 1) {
      print('⚠️ No alternate API key available');
      return;
    }
    
    _currentKeyIndex = (_currentKeyIndex + 1) % _apiKeys.length;
    _initializeModel();
    print('🔄 Switched to API Key #${_currentKeyIndex + 1}');
  }

  bool _isRateLimitError(dynamic error) {
    final errorString = error.toString().toLowerCase();
    return errorString.contains('rate') || 
           errorString.contains('quota') || 
           errorString.contains('429') ||
           errorString.contains('resource_exhausted');
  }

  Future<Map<String, dynamic>> getCountryDetails(String countryName) async {
    // Check cache first
    final cacheKey = countryName.toLowerCase();
    if (_cache.containsKey(cacheKey)) {
      print("📦 Returning cached data for $countryName");
      return _cache[cacheKey]!;
    }

    if (_model == null) {
      return _getErrorResponse(countryName, "No API key configured");
    }

    final prompt = '''
Please provide real, factual statistics for $countryName in the following JSON format.
Use accurate, current data. Do not use placeholders or approximations.

Return ONLY this JSON structure (no markdown, no explanation):
{
  "name": "$countryName",
  "description": "Two factual sentences about $countryName's geography, culture, or significance",
  "capital": "Actual capital city name",
  "currency": "Actual currency code (e.g., USD, EUR, JPY)",
  "language": "Primary official language",
  "population": "Current population in millions with M suffix (e.g., 125M)",
  "safetyScore": (a realistic number between 1.0 and 10.0 based on actual safety data),
  "crimeTrend": [five numbers between 0.1 and 1.0 representing last 5 years of crime trend],
  "populationGrowth": [ten numbers between 0.5 and 1.2 showing population growth trend]
}

Example for Japan:
{
  "name": "Japan",
  "description": "Japan is an island nation in East Asia known for its blend of ancient traditions and cutting-edge technology. It has the world's third-largest economy and is famous for its rich culture, cuisine, and natural beauty.",
  "capital": "Tokyo",
  "currency": "JPY",
  "language": "Japanese",
  "population": "125M",
  "safetyScore": 9.2,
  "crimeTrend": [0.3, 0.28, 0.25, 0.23, 0.2],
  "populationGrowth": [0.95, 0.94, 0.93, 0.92, 0.91, 0.90, 0.89, 0.88, 0.87, 0.86]
}

Now provide the same for $countryName:
    ''';

    // Retry logic with API key switching
    int maxRetries = _apiKeys.length; // Try all available keys
    int attempt = 0;
    
    while (attempt < maxRetries) {
      try {
        final content = [Content.text(prompt)];
        final response = await _model!.generateContent(content);
        var text = response.text;
        
        print("=== GEMINI RESPONSE (API Key #${_currentKeyIndex + 1}) ===");
        print(text);
        print("=== END ===");

        if (text == null || text.isEmpty) {
          throw Exception("Empty response from Gemini");
        }
        
        // Clean markdown
        text = text.replaceAll('```json', '').replaceAll('```', '').trim();
        
        // Find JSON object
        final startIndex = text.indexOf('{');
        final endIndex = text.lastIndexOf('}');
        
        if (startIndex != -1 && endIndex != -1) {
          text = text.substring(startIndex, endIndex + 1);
        }
        
        final parsed = jsonDecode(text);
        print("✅ Parsed successfully: ${parsed['name']}");
        
        // Cache the result
        _cache[cacheKey] = parsed;
        
        return parsed;
       
      } catch (e) {
        print("!!! GEMINI ERROR (Attempt ${attempt + 1}/$maxRetries): $e");
        
        // If it's a rate limit error and we have more keys to try
        if (_isRateLimitError(e) && attempt < maxRetries - 1) {
          print("🔄 Rate limit detected. Switching to next API key...");
          _switchToNextKey();
          attempt++;
          await Future.delayed(Duration(milliseconds: 500)); // Brief delay before retry
          continue; // Try with the next key
        }
        
        // If it's the last attempt or not a rate limit error, return error response
        final errorString = e.toString();
        
        if (_isRateLimitError(e)) {
          return {
            "name": countryName,
            "description": "⏳ All API keys have reached their rate limit. Please wait 60 seconds and try again.",
            "capital": "Rate Limited",
            "currency": "WAIT",
            "language": "Please Retry",
            "population": "...",
            "safetyScore": 5.0,
            "crimeTrend": [0.5, 0.5, 0.5, 0.5, 0.5],
            "populationGrowth": [0.5, 0.5, 0.5, 0.5, 0.5, 0.5, 0.5, 0.5, 0.5, 0.5],
          };
        }
        
        // Other errors
        return _getErrorResponse(countryName, errorString);
      }
    }
    
    // Fallback (shouldn't reach here)
    return _getErrorResponse(countryName, "Max retries exceeded");
  }

  /// Generates a creative description for an image based on keywords/context
  Future<String> generateImageDescription(String query, String context) async {
    final cacheKey = "desc_$query$context".toLowerCase();
    if (_cache.containsKey(cacheKey)) {
      return _cache[cacheKey]!['description'];
    }

    if (_model == null) return "AI not configured.";

    final prompt = '''
Write a short, creative, and engaging caption for a photograph of "$query".
Context: $context.
The description should be artistic and suitable for an image gallery. Max 2 sentences.
    ''';

    // Retry logic
    int maxRetries = _apiKeys.length;
    int attempt = 0;
    
    while (attempt < maxRetries) {
      try {
        final content = [Content.text(prompt)];
        final response = await _model!.generateContent(content);
        final text = response.text;
        
        if (text != null && text.isNotEmpty) {
           _cache[cacheKey] = {'description': text};
           return text;
        }
      } catch (e) {
        if (_isRateLimitError(e) && attempt < maxRetries - 1) {
          _switchToNextKey();
          attempt++;
          await Future.delayed(Duration(milliseconds: 500));
          continue;
        }
      }
      attempt++;
    }

    return "A beautiful shot of $query by $context.";
  }

  /// Analyzes image details including mood, composition, and thematic elements
  Future<Map<String, dynamic>> analyzeImageDetails({
    required String query,
    required String photographer,
    required String alt,
    required String avgColor,
  }) async {
    final cacheKey = "analysis_$query$photographer$alt".toLowerCase();
    if (_cache.containsKey(cacheKey)) {
      return _cache[cacheKey]!;
    }

    if (_model == null) {
      return {
        'description': 'AI not configured.',
        'mood': 'Unknown',
        'composition': 'Unable to analyze',
        'tags': <String>[],
      };
    }

    final prompt = '''
Analyze this photograph with the following details:
- Search Query: "$query"
- Photographer: "$photographer"
- Description: "$alt"
- Dominant Color: "$avgColor"

Provide a detailed analysis in JSON format:
{
  "description": "A vivid, artistic description (2-3 sentences) of what makes this image special",
  "mood": "The emotional mood/atmosphere (e.g., serene, energetic, melancholic, joyful)",
  "composition": "Brief analysis of the visual composition and technique",
  "tags": ["5-7 relevant keywords that describe this image"]
}

Be creative and insightful. Make the description engaging and gallery-worthy.
    ''';

    // Retry logic
    int maxRetries = _apiKeys.length;
    int attempt = 0;
    
    while (attempt < maxRetries) {
      try {
        final content = [Content.text(prompt)];
        final response = await _model!.generateContent(content);
        var text = response.text;
        
        if (text != null && text.isNotEmpty) {
          // Clean markdown
          text = text.replaceAll('```json', '').replaceAll('```', '').trim();
          
          // Find JSON object
          final startIndex = text.indexOf('{');
          final endIndex = text.lastIndexOf('}');
          
          if (startIndex != -1 && endIndex != -1) {
            text = text.substring(startIndex, endIndex + 1);
          }
          
          final parsed = jsonDecode(text) as Map<String, dynamic>;
          _cache[cacheKey] = parsed;
          return parsed;
        }
      } catch (e) {
        if (_isRateLimitError(e) && attempt < maxRetries - 1) {
          _switchToNextKey();
          attempt++;
          await Future.delayed(Duration(milliseconds: 500));
          continue;
        }
      }
      attempt++;
    }

    // Fallback response
    return {
      'description': 'A captivating photograph of $query captured by $photographer. $alt',
      'mood': 'Inspiring',
      'composition': 'Professional composition with balanced elements',
      'tags': query.split(' ').take(5).toList(),
    };
  }

  Map<String, dynamic> _getErrorResponse(String countryName, String error) {
    return {
      "name": countryName,
      "description": "❌ API Error: ${error.length > 100 ? error.substring(0, 100) : error}",
      "capital": "Error",
      "currency": "ERR",
      "language": "Check Console",
      "population": "0",
      "safetyScore": 5.0,
      "crimeTrend": [0.5, 0.5, 0.5, 0.5, 0.5],
      "populationGrowth": [0.5, 0.5, 0.5, 0.5, 0.5, 0.5, 0.5, 0.5, 0.5, 0.5],
    };
  }
}
