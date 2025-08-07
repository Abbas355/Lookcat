import 'package:graphql_flutter/graphql_flutter.dart';
import 'package:lookcat_flutter/features/community/models/community_post.dart';
import 'package:lookcat_flutter/features/community/models/community_comment.dart';

class CommunityService {
  final GraphQLClient client;

  CommunityService(this.client);

  Future<List<CommunityPost>> getPosts({
    int? categoryId,
    int limit = 20,
    int offset = 0,
    bool forceRefresh = false,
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
      // 캐시 무시하고 강제 새로고침
      fetchPolicy: forceRefresh
          ? FetchPolicy.networkOnly
          : FetchPolicy.cacheAndNetwork,
    );

    print('🚀 [GRAPHQL] Executing query with forceRefresh: $forceRefresh');
    final QueryResult result = await client.query(options);

    print('Community GraphQL Query Result:');
    print('Has Exception: ${result.hasException}');
    if (result.hasException) {
      print('Exception: ${result.exception}');
      throw Exception(result.exception.toString());
    }

    print('Data: ${result.data}');

    if (result.data == null) {
      print('Result data is null');
      return [];
    }

    if (result.data!['communityPosts'] == null) {
      print('communityPosts is null');
      return [];
    }

    final List<dynamic> postsJson = result.data!['communityPosts']['posts'];
    print('Posts JSON length: ${postsJson.length}');
    print('Posts JSON: $postsJson');

    // 각 게시글을 하나씩 파싱해보면서 오류 확인
    List<CommunityPost> posts = [];
    for (int i = 0; i < postsJson.length; i++) {
      try {
        final post = CommunityPost.fromJson(postsJson[i]);
        posts.add(post);
        print('Successfully parsed post $i: ${post.title}');
      } catch (e) {
        print('Error parsing post $i: $e');
        print('Post data: ${postsJson[i]}');
      }
    }

    print('Final posts count: ${posts.length}');
    return posts;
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

  Future<List<CommunityComment>> getComments({
    required int postId,
    int limit = 20,
    int offset = 0,
  }) async {
    final QueryOptions options = QueryOptions(
      document: gql('''
        query GetComments(\$postId: Int!, \$limit: Int, \$offset: Int) {
          communityComments(postId: \$postId, limit: \$limit, offset: \$offset) {
            comments {
              id
              postId
              parentId
              authorHandle
              authorNickname
              content
              isAnonymous
              likeCount
              isAuthor
              status
              createdAt
              updatedAt
              timeAgo
              isLiked
            }
            totalCount
            hasNextPage
          }
        }
      '''),
      variables: {'postId': postId, 'limit': limit, 'offset': offset},
    );

    final QueryResult result = await client.query(options);

    print('Comments GraphQL Query Result:');
    print('Has Exception: ${result.hasException}');
    if (result.hasException) {
      print('Exception: ${result.exception}');
      throw Exception(result.exception.toString());
    }

    print('Data: ${result.data}');

    if (result.data == null) {
      print('Result data is null');
      return [];
    }

    if (result.data!['communityComments'] == null) {
      print('communityComments is null');
      return [];
    }

    final List<dynamic> commentsJson =
        result.data!['communityComments']['comments'];
    print('Comments JSON: $commentsJson');
    return commentsJson.map((json) => CommunityComment.fromJson(json)).toList();
  }

  Future<CommunityComment> createComment({
    required int postId,
    required String content,
    int? parentId,
    bool isAnonymous = true,
  }) async {
    final MutationOptions options = MutationOptions(
      document: gql('''
        mutation CreateComment(\$input: CreateCommentInput!) {
          createCommunityComment(input: \$input) {
            id
            postId
            parentId
            authorHandle
            authorNickname
            content
            isAnonymous
            likeCount
            isAuthor
            status
            createdAt
            updatedAt
            timeAgo
            isLiked
          }
        }
      '''),
      variables: {
        'input': {
          'postId': postId,
          'parentId': parentId,
          'content': content,
          'isAnonymous': isAnonymous,
        },
      },
    );

    final QueryResult result = await client.mutate(options);

    print('Create Comment GraphQL Mutation Result:');
    print('Has Exception: ${result.hasException}');
    if (result.hasException) {
      print('Exception: ${result.exception}');
      throw Exception(result.exception.toString());
    }

    print('Data: ${result.data}');

    if (result.data == null || result.data!['createCommunityComment'] == null) {
      throw Exception('Failed to create comment');
    }

    return CommunityComment.fromJson(result.data!['createCommunityComment']);
  }
}
