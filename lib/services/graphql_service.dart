import 'package:graphql_flutter/graphql_flutter.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:lookcat_flutter/features/feed/models/post.dart';

class GraphQLService {
  // 개발 환경에서는 실제 서버 IP를 사용해야 합니다
  // static final HttpLink httpLink = HttpLink('http://10.0.2.2:1574/hpdf/query'); // Android 에뮬레이터용
  // static final HttpLink httpLink = HttpLink('http://localhost:1574/hpdf/query'); // iOS 시뮬레이터용
  // static final HttpLink httpLink = HttpLink('http://192.168.1.100:1574/hpdf/query'); // 실제 디바이스용
  static final HttpLink httpLink = HttpLink(
    'https://lookcat.com/hpdf/query',
  ); // 프로덕션용
  static final _secureStorage = const FlutterSecureStorage();

  static Future<GraphQLClient> getClient() async {
    final token = await _secureStorage.read(key: 'jwt_token');
    // print('Token:');
    // print('Token: $token');
    final authLink = AuthLink(
      getToken: () async => token != null ? 'Bearer $token' : null,
    );
    final link = authLink.concat(httpLink);
    return GraphQLClient(link: link, cache: GraphQLCache());
  }

  // 미디어 데이터를 GraphQL PostMediaInput 형식으로 변환
  List<Map<String, dynamic>> _convertMediaToGraphQL(
    List<Map<String, dynamic>> mediaList,
  ) {
    return mediaList
        .map(
          (media) => {
            'id': media['id'],
            'url': media['url'] ?? '', // URL이 없을 경우 빈 문자열
            'type': media['type'] ?? 'image',
            'thumbnailUrl': media['thumbnailUrl'],
            'duration': media['duration'],
          },
        )
        .toList();
  }

  Future<Map<String, dynamic>?> createPost({
    required String content,
    List<Map<String, dynamic>>? media,
  }) async {
    print('GraphQL mutation: ');

    // 미디어 데이터를 GraphQL 형식으로 변환
    List<Map<String, dynamic>> graphqlMedia = [];
    if (media != null && media.isNotEmpty) {
      graphqlMedia = _convertMediaToGraphQL(media);
    }

    const String mutation = r'''
        mutation addPost($content: String!, $media: [PostMediaInput!]) {
        addPost(content: $content, media: $media) {
          postId
          user
          content
          media {
            id
            url
            type
            thumbnailUrl
            duration
          }
        }
      }
    ''';

    final options = MutationOptions(
      document: gql(mutation),
      variables: {'content': content, 'media': graphqlMedia},
    );

    try {
      final client = await getClient();
      final result = await client.mutate(options);

      if (result.hasException) {
        print('GraphQL exception: ${result.exception}');
        throw Exception(result.exception.toString());
      }

      if (result.data == null) {
        throw Exception('No data returned from GraphQL mutation');
      }

      return result.data?['addPost'];
    } catch (e, stack) {
      print('GraphQL ERROR: $e');
      print('STACK: $stack');
      rethrow;
    }
  }

  Future<List<Post>> fetchPosts({int? count}) async {
    const String query = r'''
    query getPosts($count: Int) {
      getPost(count: $count) {
        postId
        user
        content
        media {
          id
          url
          type
          thumbnailUrl
          duration
        }
      }
    }
  ''';

    final options = QueryOptions(
      document: gql(query),
      variables: count != null ? {'count': count} : {},
    );

    try {
      final client = await getClient();
      final result = await client.query(options);

      if (result.hasException) {
        throw Exception(result.exception.toString());
      }
      final List<dynamic> data = result.data?['getPost'] ?? [];
      return data.map((json) => Post.fromJson(json)).toList();
    } catch (e, stack) {
      print('GraphQL ERROR: $e');
      print('STACK: $stack');
      rethrow;
    }
  }

  Future<List<Post>> fetchMyPosts({int? count}) async {
    const String query = r'''
    query getMyPosts($count: Int) {
      getMyPosts(count: $count) {
        postId
        user
        content
        media {
          id
          url
          type
          thumbnailUrl
          duration
        }
      }
    }
  ''';

    final options = QueryOptions(
      document: gql(query),
      variables: count != null ? {'count': count} : {},
    );

    try {
      final client = await getClient();
      final result = await client.query(options);

      if (result.hasException) {
        throw Exception(result.exception.toString());
      }
      final List<dynamic> data = result.data?['getMyPosts'] ?? [];
      return data.map((json) => Post.fromJson(json)).toList();
    } catch (e, stack) {
      print('GraphQL ERROR: $e');
      print('STACK: $stack');
      rethrow;
    }
  }
}
