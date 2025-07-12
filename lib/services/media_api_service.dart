import 'dart:io';
import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class MediaApiService {
  //static const String baseUrl = 'http://lookcat.com:1574'; // 개발용 (HTTP + 포트)
  static const String baseUrl = 'https://lookcat.com'; // 프로덕션용

  final Dio _dio = Dio();
  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  MediaApiService() {
    _dio.options.baseUrl = baseUrl;
    _dio.options.connectTimeout = const Duration(seconds: 30);
    _dio.options.receiveTimeout = const Duration(seconds: 30);
    _dio.options.validateStatus = (status) {
      return status != null && status < 500; // 5xx 에러만 예외로 처리
    };
  }

  // JWT 토큰 가져오기
  Future<String?> _getToken() async {
    return await _storage.read(key: 'jwt_token');
  }

  // 파일 타입 확인
  String _getFileType(File file) {
    final extension = file.path.split('.').last.toLowerCase();
    if ([
      'mp4',
      'mov',
      'avi',
      'mkv',
      'wmv',
      'flv',
      'webm',
    ].contains(extension)) {
      return 'video';
    }
    return 'image';
  }

  // 내부 업로드 메서드
  Future<List<String>> uploadMultipleFiles(
    List<File> files,
    String mediaType,
    String usedFor,
  ) async {
    try {
      final token = await _getToken();
      if (token == null) {
        throw Exception('JWT 토큰이 없습니다. 로그인이 필요합니다.');
      }

      final formData = FormData();
      for (final file in files) {
        final fileType = _getFileType(file);
        final fileSize = await file.length();
        final maxSize = fileType == 'video'
            ? 100 * 1024 * 1024
            : 5 * 1024 * 1024;
        if (fileSize > maxSize) {
          throw Exception(
            '파일 크기가 ${fileType == 'video' ? '100MB' : '5MB'}를 초과합니다.',
          );
        }
        formData.files.add(
          MapEntry(
            'files',
            await MultipartFile.fromFile(
              file.path,
              filename: file.path.split('/').last,
            ),
          ),
        );
      }

      final headers = {
        'Authorization': 'Bearer $token',
        'mediaType': mediaType,
        'usedFor': usedFor,
      };

      final response = await _dio.post(
        '/hpdf/media/upload-multiple',
        data: formData,
        options: Options(headers: headers),
      );

      if (response.statusCode == 201) {
        print('Upload response: ${response.data}'); // 디버깅 로그
        final mediaList = List<String>.from(response.data['data']);
        return mediaList;
      } else {
        throw Exception('업로드 실패: ${response.statusMessage}');
      }
    } on DioException catch (e) {
      print('DioException details: ${e.message}');
      print('DioException type: ${e.type}');
      print('DioException response: ${e.response?.data}');
      print('DioException status: ${e.response?.statusCode}');

      if (e.response?.statusCode == 401) {
        throw Exception('인증 실패. 로그인이 필요합니다.');
      } else if (e.response?.statusCode == 413) {
        throw Exception('파일이 너무 큽니다.');
      } else if (e.type == DioExceptionType.connectionError) {
        throw Exception('서버 연결 실패. 서버가 실행 중인지 확인해주세요.');
      } else {
        throw Exception('업로드 오류: ${e.message}');
      }
    } catch (e) {
      print('General exception: $e');
      throw Exception('업로드 중 오류가 발생했습니다: $e');
    }
  }

  Future<String> getSignedUrl(
    String handle,
    String mediaType,
    String usedFor,
  ) async {
    final token = await _getToken();
    final response = await _dio.get(
      '$baseUrl/hpdf/media/juseyong',
      queryParameters: {
        'handle': handle,
        'mediaType': mediaType,
        'usedFor': usedFor,
      },
      options: Options(headers: {'Authorization': 'Bearer $token'}),
    );
    final map = jsonDecode(response.data);
    return map['url'].toString();
  }
}
