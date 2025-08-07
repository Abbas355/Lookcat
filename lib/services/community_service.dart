import 'package:graphql_flutter/graphql_flutter.dart';
import 'package:lookcat_flutter/features/community/models/community_post.dart';

class CommunityService {
  final GraphQLClient client;

  CommunityService(this.client);

  Future<List<CommunityPost>> getPosts({
    int? categoryId,
    int limit = 20,
    int offset = 0,
  }) async {
    final QueryOptions options = QueryOptions(
      document: gql('''
        query GetPosts(\$filter: PostFilter, \$limit: Int, \$offset: Int) {
          communityPosts(filter: \$filter, limit: \$limit, offset: \$offset) {
            posts {
              id
              categoryId
              categoryTitle
              authorHandle
              authorNickname
              title
              content
              isAnonymous
              viewCount
              sympathyCount
              commentCount
              unknownCount
              isNotice
              isPinned
              status
              createdAt
              updatedAt
              timeAgo
              isBookmarked
              userReactions
            }
            totalCount
            hasNextPage
          }
        }
      '''),
      variables: {
        'filter': {'categoryId': categoryId},
        'limit': limit,
        'offset': offset,
      },
    );

    final QueryResult result = await client.query(options);

    if (result.hasException) {
      throw Exception(result.exception.toString());
    }

    final List<dynamic> postsJson = result.data!['communityPosts']['posts'];
    return postsJson.map((json) => CommunityPost.fromJson(json)).toList();
  }

  Future<void> createPost(CommunityPost post) async {
    final MutationOptions options = MutationOptions(
      document: gql('''
        mutation CreatePost(\$input: CreatePostInput!) {
          createCommunityPost(input: \$input) {
            id
            title
            content
            authorNickname
            createdAt
          }
        }
      '''),
      variables: {
        'input': {
          'categoryId': post.categoryId,
          'title': post.title,
          'content': post.content,
          'isAnonymous': post.isAnonymous,
        },
      },
    );

    final QueryResult result = await client.mutate(options);

    if (result.hasException) {
      throw Exception(result.exception.toString());
    }
  }
}
