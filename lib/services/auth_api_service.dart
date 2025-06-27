import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class AuthApiService {
  final _secureStorage = const FlutterSecureStorage();

  Future<bool> signUp({
    required String email,
    required String password,
    required String nickname,
  }) async {
    final url = Uri.parse('https://lookcat.com/hpdf/auth/signup');
    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'email': email,
          'password': password,
          'nickname': nickname,
        }),
      );
      if (response.statusCode == 200 || response.statusCode == 201) {
        // JWT 토큰 추출 (예: {"token": "JWT값"})
        final data = jsonDecode(response.body);
        final token = data['token'];
        if (token != null) {
          print('Token Save Success: $token');
          await _secureStorage.write(key: 'jwt_token', value: token);
        } else {
          print('Token Save Failed: $token');
        }
        return true;
      } else {
        print('Signup Failed: ${response.statusCode}');
        return false;
      }
    } catch (e) {
      return false;
    }
  }
}
