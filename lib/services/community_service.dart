import 'package:graphql_flutter/graphql_flutter.dart';
import 'package:lookcat_flutter/features/community/models/community_post.dart';
import 'package:lookcat_flutter/features/community/models/community_comment.dart';

class CommunityService {
  final GraphQLClient client;

  CommunityService(this.client);

  // 페이징 결과용 경량 DTO
  Future<PostListResult> getPostsPaged({
    int? categoryId,
    int limit = 20,
    int offset = 0,
    bool forceRefresh = false,
    String? sortBy,
    String? timeRange,
    String? search,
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
        'filter': {
          'categoryId': categoryId,
          if (sortBy != null) 'sortBy': sortBy,
          if (timeRange != null) 'timeRange': timeRange,
          if (search != null && search.isNotEmpty) 'search': search,
        },
        'limit': limit,
        'offset': offset,
      },
      fetchPolicy: forceRefresh
          ? FetchPolicy.networkOnly
          : FetchPolicy.cacheAndNetwork,
    );

    final QueryResult result = await client.query(options);
    if (result.hasException) {
      throw Exception(result.exception.toString());
    }

    final data = result.data?['communityPosts'];
    if (data == null) {
      return PostListResult(posts: const [], hasNextPage: false);
    }
    final List<dynamic> postsJson = data['posts'] ?? [];
    final posts = postsJson
        .map<CommunityPost>((e) => CommunityPost.fromJson(e))
        .toList(growable: false);
    final bool hasNextPage = data['hasNextPage'] == true;
    return PostListResult(posts: posts, hasNextPage: hasNextPage);
  }

  Future<PostListResult> getMyPosts({int limit = 20, int offset = 0}) async {
    final QueryOptions options = QueryOptions(
      document: gql('''
        query MyPosts(\$limit: Int, \$offset: Int) {
          myCommunityPosts(limit: \$limit, offset: \$offset) {
            posts { id categoryId categoryTitle authorHandle authorNickname title content isAnonymous viewCount sympathyCount commentCount unknownCount isNotice isPinned status createdAt updatedAt timeAgo isBookmarked userReactions }
            totalCount
            hasNextPage
          }
        }
      '''),
      variables: {'limit': limit, 'offset': offset},
      fetchPolicy: FetchPolicy.networkOnly,
    );
    final res = await client.query(options);
    if (res.hasException) {
      throw Exception(res.exception.toString());
    }
    final data = res.data?['myCommunityPosts'];
    if (data == null)
      return const PostListResult(posts: [], hasNextPage: false);
    final posts = (data['posts'] as List)
        .map((e) => CommunityPost.fromJson(e))
        .toList();
    return PostListResult(
      posts: posts,
      hasNextPage: data['hasNextPage'] == true,
    );
  }

  Future<PostListResult> getBookmarkedPosts({
    int limit = 20,
    int offset = 0,
  }) async {
    final QueryOptions options = QueryOptions(
      document: gql('''
        query BookmarkedPosts(\$limit: Int, \$offset: Int) {
          bookmarkedCommunityPosts(limit: \$limit, offset: \$offset) {
            posts { id categoryId categoryTitle authorHandle authorNickname title content isAnonymous viewCount sympathyCount commentCount unknownCount isNotice isPinned status createdAt updatedAt timeAgo isBookmarked userReactions }
            totalCount
            hasNextPage
          }
        }
      '''),
      variables: {'limit': limit, 'offset': offset},
      fetchPolicy: FetchPolicy.networkOnly,
    );
    final res = await client.query(options);
    if (res.hasException) {
      throw Exception(res.exception.toString());
    }
    final data = res.data?['bookmarkedCommunityPosts'];
    if (data == null)
      return const PostListResult(posts: [], hasNextPage: false);
    final posts = (data['posts'] as List)
        .map((e) => CommunityPost.fromJson(e))
        .toList();
    return PostListResult(
      posts: posts,
      hasNextPage: data['hasNextPage'] == true,
    );
  }

  Future<List<CommunityPost>> getPosts({
    int? categoryId,
    int limit = 20,
    int offset = 0,
    bool forceRefresh = false,
    String? sortBy, // latest, popular, sympathy, comment
    String? timeRange, // realtime, daily, weekly, monthly
    String? search,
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
        'filter': {
          'categoryId': categoryId,
          if (sortBy != null) 'sortBy': sortBy,
          if (timeRange != null) 'timeRange': timeRange,
          if (search != null && search.isNotEmpty) 'search': search,
        },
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

  Future<CommunityPost?> getPostById({required int id}) async {
    final QueryOptions options = QueryOptions(
      document: gql('''
        query GetPost(\$id: ID!) {
          communityPost(id: \$id) {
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
        }
      '''),
      variables: {'id': id.toString()},
      fetchPolicy: FetchPolicy.networkOnly,
    );

    final result = await client.query(options);
    if (result.hasException) {
      throw Exception(result.exception.toString());
    }
    final data = result.data?['communityPost'];
    if (data == null) return null;
    return CommunityPost.fromJson(data);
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

  Future<bool> updatePost({
    required String id,
    String? title,
    String? content,
    bool? isAnonymous,
  }) async {
    final MutationOptions options = MutationOptions(
      document: gql('''
        mutation UpdatePost(\$id: ID!, \$input: UpdatePostInput!) {
          updateCommunityPost(id: \$id, input: \$input)
        }
      '''),
      variables: {
        'id': id,
        'input': {
          if (title != null) 'title': title,
          if (content != null) 'content': content,
          if (isAnonymous != null) 'isAnonymous': isAnonymous,
        },
      },
    );

    final result = await client.mutate(options);
    if (result.hasException) {
      throw Exception(result.exception.toString());
    }
    return result.data?['updateCommunityPost'] == true;
  }

  Future<bool> deletePost({required String id}) async {
    final MutationOptions options = MutationOptions(
      document: gql('''
        mutation DeletePost(\$id: ID!) {
          deleteCommunityPost(id: \$id)
        }
      '''),
      variables: {'id': id},
    );

    final result = await client.mutate(options);
    if (result.hasException) {
      throw Exception(result.exception.toString());
    }
    return result.data?['deleteCommunityPost'] == true;
  }

  Future<bool> bookmarkPost({required int postId}) async {
    final MutationOptions options = MutationOptions(
      document: gql('''
        mutation Bookmark(\$input: PostBookmarkInput!) {
          bookmarkPost(input: \$input)
        }
      '''),
      variables: {
        'input': {'postId': postId},
      },
    );
    final result = await client.mutate(options);
    if (result.hasException) {
      throw Exception(result.exception.toString());
    }
    return result.data?['bookmarkPost'] == true;
  }

  Future<bool> unbookmarkPost({required int postId}) async {
    final MutationOptions options = MutationOptions(
      document: gql('''
        mutation Unbookmark(\$input: PostBookmarkInput!) {
          unbookmarkPost(input: \$input)
        }
      '''),
      variables: {
        'input': {'postId': postId},
      },
    );
    final result = await client.mutate(options);
    if (result.hasException) {
      throw Exception(result.exception.toString());
    }
    return result.data?['unbookmarkPost'] == true;
  }

  Future<CommentListResult> getComments({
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
      // 댓글은 작성 직후 바로 반영되도록 캐시를 우회한다
      fetchPolicy: FetchPolicy.networkOnly,
    );

    final QueryResult result = await client.query(options);

    print('Comments GraphQL Query Result:');
    print('Has Exception: ${result.hasException}');
    if (result.hasException) {
      print('Exception: ${result.exception}');
      throw Exception(result.exception.toString());
    }

    print('Data: ${result.data}');

    if (result.data == null || result.data!['communityComments'] == null) {
      return CommentListResult(comments: const [], totalCount: 0);
    }

    final conn = result.data!['communityComments'];
    final List<dynamic> commentsJson = conn['comments'] ?? [];
    final int totalCount = (conn['totalCount'] ?? 0) as int;
    final comments = commentsJson
        .map((json) => CommunityComment.fromJson(json))
        .toList();
    return CommentListResult(comments: comments, totalCount: totalCount);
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

  Future<bool> addPostReaction({
    required int postId,
    required String reactionType,
  }) async {
    final MutationOptions options = MutationOptions(
      document: gql('''
        mutation AddPostReaction(\$input: PostReactionInput!) {
          addPostReaction(input: \$input)
        }
      '''),
      variables: {
        'input': {'postId': postId, 'reactionType': reactionType},
      },
    );

    final result = await client.mutate(options);
    if (result.hasException) {
      throw Exception(result.exception.toString());
    }
    return result.data?['addPostReaction'] == true;
  }

  Future<bool> removePostReaction({
    required int postId,
    required String reactionType,
  }) async {
    final MutationOptions options = MutationOptions(
      document: gql('''
        mutation RemovePostReaction(\$input: PostReactionInput!) {
          removePostReaction(input: \$input)
        }
      '''),
      variables: {
        'input': {'postId': postId, 'reactionType': reactionType},
      },
    );

    final result = await client.mutate(options);
    if (result.hasException) {
      throw Exception(result.exception.toString());
    }
    return result.data?['removePostReaction'] == true;
  }
}

class PostListResult {
  final List<CommunityPost> posts;
  final bool hasNextPage;
  const PostListResult({required this.posts, required this.hasNextPage});
}

class CommentListResult {
  final List<CommunityComment> comments;
  final int totalCount;
  const CommentListResult({required this.comments, required this.totalCount});
}
