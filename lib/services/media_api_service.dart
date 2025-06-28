import 'dart:io';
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

  // 다중 파일 업로드 (1개여도 리스트로 넘기면 됨)
  Future<List<Map<String, dynamic>>> uploadMultipleFiles(
    List<File> files,
  ) async {
    return await _uploadFilesInternal(files);
  }

  // uploadFiles 별칭 (호환성을 위해)
  Future<List<Map<String, dynamic>>> uploadFiles(List<File> files) async {
    return await _uploadFilesInternal(files);
  }

  // 내부 업로드 메서드
  Future<List<Map<String, dynamic>>> _uploadFilesInternal(
    List<File> files,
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

      final headers = {'Authorization': 'Bearer $token'};

      final response = await _dio.post(
        '/hpdf/media/upload-multiple',
        data: formData,
        options: Options(headers: headers),
      );

      if (response.statusCode == 201) {
        print('Upload response: ${response.data}'); // 디버깅 로그

        final mediaList = List<Map<String, dynamic>>.from(
          response.data['data'],
        );

        // 서버에서 이미 URL을 반환하므로 별도 요청 불필요
        // 각 미디어에 URL이 이미 포함되어 있는지 확인
        for (int i = 0; i < mediaList.length; i++) {
          if (mediaList[i]['url'] == null ||
              mediaList[i]['url'].toString().isEmpty) {
            print('Media ${mediaList[i]['id']} has no URL, generating...');
            try {
              final mediaId = mediaList[i]['id'];
              final url = await getMediaUrl(mediaId);
              mediaList[i]['url'] = url;
            } catch (e) {
              print('Failed to get URL for media ${mediaList[i]['id']}: $e');
              mediaList[i]['url'] = ''; // URL 생성 실패 시 빈 문자열
            }
          } else {
            print(
              'Media ${mediaList[i]['id']} already has URL: ${mediaList[i]['url']}',
            );
          }
        }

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

  // 미디어 URL 생성
  Future<String> getMediaUrl(String mediaId) async {
    try {
      final token = await _getToken();
      if (token == null) {
        throw Exception('JWT 토큰이 없습니다.');
      }

      final response = await _dio.get(
        '/hpdf/media/url',
        queryParameters: {'id': mediaId},
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );

      if (response.statusCode == 200) {
        return response.data['url'];
      } else {
        throw Exception('URL 생성 실패: ${response.statusMessage}');
      }
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) {
        throw Exception('미디어를 찾을 수 없습니다.');
      } else {
        throw Exception('URL 생성 오류: ${e.message}');
      }
    } catch (e) {
      throw Exception('URL 생성 중 오류가 발생했습니다: $e');
    }
  }

  // 미디어 삭제
  Future<void> deleteMedia(String mediaId) async {
    try {
      final token = await _getToken();
      if (token == null) {
        throw Exception('JWT 토큰이 없습니다.');
      }

      final response = await _dio.delete(
        '/hpdf/media/delete',
        queryParameters: {'id': mediaId},
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );

      if (response.statusCode != 200) {
        throw Exception('삭제 실패: ${response.statusMessage}');
      }
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) {
        throw Exception('미디어를 찾을 수 없습니다.');
      } else if (e.response?.statusCode == 403) {
        throw Exception('삭제 권한이 없습니다.');
      } else {
        throw Exception('삭제 오류: ${e.message}');
      }
    } catch (e) {
      throw Exception('삭제 중 오류가 발생했습니다: $e');
    }
  }

  // 헬스 체크
  Future<bool> healthCheck() async {
    try {
      final response = await _dio.get('/hpdf/media/health');
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }
}
