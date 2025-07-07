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
        final userHandle = data['userHandle'];
        if (token != null) {
          print('Token Save Success: $token');
          await _secureStorage.write(key: 'jwt_token', value: token);
          await _secureStorage.write(key: 'userHandle', value: userHandle);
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

  Future<String> login({
    required String email,
    required String password,
  }) async {
    final url = Uri.parse('https://lookcat.com/hpdf/auth/login');
    print('Login URL: $url');
    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'email': email,
          'password': password,
          'provider': 'email',
        }),
      );
      print('Status: ${response.statusCode}');
      print('Headers: ${response.headers}');
      print('Body:   ${response.body}');

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);
        final token = data['appToken'];
        final userHandle = data['userHandle'];

        if (token != null) {
          print('Token Save Success: $token');
          await _secureStorage.write(key: 'jwt_token', value: token);
        } else {
          print('Token Save Failed: $token');
        }

        if (userHandle != null) {
          print('UserHandle Save Success: $userHandle');
          await _secureStorage.write(key: 'userHandle', value: userHandle);
        } else {
          print('UserHandle Save Failed: $userHandle');
        }

        return token;
      } else {
        print('Login Failed: ${response.statusCode}');
        return '';
      }
    } catch (e) {
      return '';
    }
  }
}
