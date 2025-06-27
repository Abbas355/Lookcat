import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:lookcat_flutter/features/feed/models/post.dart';

class FeedApiService {
  Future<List<Post>> fetchPosts() async {
    final url = Uri.parse('https://lookcat.com/hpdf/feed');
    final response = await http.get(url);

    if (response.statusCode == 200) {
      final List<dynamic> data = jsonDecode(response.body);
      return data.map((json) => Post.fromJson(json)).toList();
    } else {
      throw Exception('Failed to load posts');
    }
  }
} 