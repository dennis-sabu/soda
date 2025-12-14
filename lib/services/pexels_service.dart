import 'dart:convert';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import '../models/photo.dart';

class PexelsService {
  static const String _baseUrl = 'https://api.pexels.com/v1';
  final String _apiKey;
  
  // Cache for reducing API calls
  final Map<String, List<Photo>> _cache = {};
  
  PexelsService() : _apiKey = dotenv.env['PIXELS_API_KEY'] ?? '';

  /// Get curated photos (for home/default feed)
  Future<List<Photo>> getCuratedPhotos({int page = 1, int perPage = 30}) async {
    final cacheKey = 'curated_$page\_$perPage';
    
    if (_cache.containsKey(cacheKey)) {
      print('📦 Returning cached curated photos');
      return _cache[cacheKey]!;
    }

    final url = Uri.parse('$_baseUrl/curated?per_page=$perPage&page=$page');

    try {
      final response = await http.get(
        url,
        headers: {'Authorization': _apiKey},
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        
        if (data['photos'] != null) {
          final photos = (data['photos'] as List)
              .map((json) => Photo.fromJson(json))
              .toList();
          
          _cache[cacheKey] = photos;
          return photos;
        }
      } else {
        throw Exception('Failed to load curated photos: ${response.statusCode}');
      }
    } catch (e) {
      rethrow;
    }
    return [];
  }

  /// Search photos with pagination support
  Future<List<Photo>> searchPhotos(String query, {int page = 1, int perPage = 30}) async {
    if (query.isEmpty) {
      print('🔀 Empty query, using curated photos');
      return getCuratedPhotos(page: page, perPage: perPage);
    }

    final cacheKey = '${query.toLowerCase()}_$page\_$perPage';
    
    if (_cache.containsKey(cacheKey)) {
      print('📦 Returning cached search results for: $query');
      return _cache[cacheKey]!;
    }

    final url = Uri.parse('$_baseUrl/search?query=$query&per_page=$perPage&page=$page');

    try {
      final response = await http.get(
        url,
        headers: {'Authorization': _apiKey},
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['photos'] != null) {
          final photos = (data['photos'] as List)
              .map((json) => Photo.fromJson(json))
              .toList();
          
          _cache[cacheKey] = photos;
          return photos;
        }
      } else if (response.statusCode == 429) {
        throw Exception('Rate limit exceeded. Please try again later.');
      } else {
        throw Exception('Failed to search photos: ${response.statusCode}');
      }
    } catch (e) {
      rethrow;
    }
    return [];
  }

  /// Load more photos for infinite scroll
  Future<List<Photo>> loadMorePhotos({
    required String query,
    required int page,
    int perPage = 30,
  }) async {
    return searchPhotos(query, page: page, perPage: perPage);
  }

  /// Clear cache (useful for refresh)
  void clearCache() {
    _cache.clear();
  }
}
