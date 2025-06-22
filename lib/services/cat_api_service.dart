import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/cat_image.dart';

class CatApiService {
  static const String baseUrl = 'https://api.thecatapi.com/v1';
  
  // 고양이 이미지 목록을 가져오는 메서드
  static Future<List<CatImage>> getCatImages({int limit = 10}) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/images/search?limit=$limit&size=full'),
        headers: {
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final List<dynamic> jsonData = json.decode(response.body);
        return jsonData.map((json) => CatImage.fromJson(json)).toList();
      } else {
        throw Exception('Failed to load cat images: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Failed to load cat images: $e');
    }
  }

  // 단일 고양이 이미지를 가져오는 메서드
  static Future<CatImage> getRandomCatImage() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/images/search?size=full'),
        headers: {
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final List<dynamic> jsonData = json.decode(response.body);
        if (jsonData.isNotEmpty) {
          return CatImage.fromJson(jsonData.first);
        } else {
          throw Exception('No cat images found');
        }
      } else {
        throw Exception('Failed to load cat image: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Failed to load cat image: $e');
    }
  }
} 