import 'package:graphql_flutter/graphql_flutter.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:lookcat_flutter/features/feed/models/post.dart';

class GraphQLService {
  static final HttpLink httpLink = HttpLink('https://lookcat.com/hpdf/query');
  static final _secureStorage = const FlutterSecureStorage();

  static Future<GraphQLClient> getClient() async {
    final token = await _secureStorage.read(key: 'jwt_token');
    print('Token:');
    print('Token: $token');
    final authLink = AuthLink(
      getToken: () async => token != null ? 'Bearer $token' : null,
    );
    final link = authLink.concat(httpLink);
    return GraphQLClient(link: link, cache: GraphQLCache());
  }

  Future<Map<String, dynamic>?> createPost({
    required String content,
    String? imageUrl,
  }) async {
    print('GraphQL mutation: ');
    const String mutation = r'''
        mutation addPost($content: String!) {
        addPost(content: $content) {
          postId
          user
          content
        }
      }
    ''';

    final options = MutationOptions(
      document: gql(mutation),
      variables: {'content': content, 'imageUrl': imageUrl},
    );

    try {
      final client = await getClient();
      final result = await client.mutate(options);

      print('GraphQL result: ' + result.toString());
      print('GraphQL data: ' + result.data.toString());
      print('GraphQL exception: ' + result.exception.toString());
      print('GraphQL context: ' + result.context.toString());

      if (result.hasException) {
        throw Exception(result.exception.toString());
      }
      return result.data?['createPost'];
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

      print('GraphQL result: ' + result.toString());
      print('GraphQL data: ' + result.data.toString());
      print('GraphQL exception: ' + result.exception.toString());
      print('GraphQL context: ' + result.context.toString());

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
}
