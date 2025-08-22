import 'package:graphql_flutter/graphql_flutter.dart';
import 'package:lookcat_flutter/core/constants/endpoints.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:lookcat_flutter/features/feed/models/post.dart';

class GraphQLService {
  // 개발 환경에서는 실제 서버 IP를 사용해야 합니다
  // static final HttpLink httpLink = HttpLink('http://10.0.2.2:1574/hpdf/query'); // Android 에뮬레이터용
  // static final HttpLink httpLink = HttpLink('http://localhost:1574/hpdf/query'); // iOS 시뮬레이터용
  // static final HttpLink httpLink = HttpLink('http://192.168.1.100:1574/hpdf/query'); // 실제 디바이스용
  static final HttpLink httpLink = HttpLink(Endpoints.graphqlUrl);
  static final _secureStorage = const FlutterSecureStorage();

  // 프로필 이미지 캐싱을 위한 정적 맵
  static final Map<String, String?> _profileImageCache = {};

  // userHandle로 프로필 이미지 조회 (캐싱 포함)
  Future<String?> _getProfileImage(String userHandle) async {
    // 캐시에서 먼저 확인
    if (_profileImageCache.containsKey(userHandle)) {
      return _profileImageCache[userHandle];
    }

    try {
      final userProfile = await getUserProfile(userHandle: userHandle);
      final profileImg = userProfile?['profileImg'];

      // 캐시에 저장
      _profileImageCache[userHandle] = profileImg;
      return profileImg;
    } catch (e) {
      print('프로필 이미지 조회 실패 for $userHandle: $e');
      _profileImageCache[userHandle] = '';
      return '';
    }
  }

  // 외부에서 사용할 수 있는 프로필 이미지 URL 조회 API (캐시 적용)
  Future<String?> getProfileImageUrlByHandle(String userHandle) async {
    return _getProfileImage(userHandle);
  }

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

  Future<Map<String, dynamic>?> createPost({
    required String content,
    List<String>? media,
    String? parentID, // 댓글인 경우 부모 포스트 ID
    String? userType,
    String? authorHandle, // cat 포스트 등 작성 주체 핸들을 명시적으로 전달
  }) async {
    print('GraphQL mutation: ');

    // 미디어 데이터를 GraphQL 형식으로 변환
    List<String> graphqlMedia = [];
    if (media != null && media.isNotEmpty) {
      graphqlMedia = media;
    }

    const String mutation = r'''
        mutation addPost($input: PostInput!) {
        addPost(input: $input) {
          postID
          parentID
          userHandle
          type
          content
          media {
            hash
            url
            type
            thumbnailUrl
            duration
          }
        }
      }
    ''';

    final Map<String, dynamic> inputData = {
      'content': content,
      'mediaHash': graphqlMedia,
      'userType': userType,
    };

    // 댓글인 경우 parentID 추가
    if (parentID != null) {
      inputData['parentID'] = parentID;
    }

    if (userType != null) {
      inputData['userType'] = userType;
    }
    if (authorHandle != null && authorHandle.isNotEmpty) {
      inputData['user'] = authorHandle;
    }

    final options = MutationOptions(
      document: gql(mutation),
      variables: {'input': inputData},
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
        postID
        parentID
        userHandle
        userType
        nickname
        profileImg
        content
        type
        media {
          hash
          url
          type
          thumbnailUrl
          duration
        }
        likes
        comments
        shares
        views
        timestamp
        isLiked
        isRetweeted
      }
    }
  ''';

    final options = QueryOptions(
      document: gql(query),
      variables: count != null ? {'count': count} : {},
      fetchPolicy: FetchPolicy.networkOnly,
      errorPolicy: ErrorPolicy.all,
    );

    try {
      final client = await getClient();
      print('[GraphQLService] fetchPosts start (count: ${count ?? 'null'})');
      final future = client.query(options);
      final result = await future.timeout(
        const Duration(seconds: 10),
        onTimeout: () => QueryResult(
          options: options,
          source: QueryResultSource.network,
          exception: OperationException(graphqlErrors: []),
        ),
      );

      if (result.hasException) {
        print('[GraphQLService] fetchPosts error: ${result.exception}');
        throw Exception(result.exception.toString());
      }
      final List<dynamic> data = result.data?['getPost'] ?? [];

      // 이제 GraphQL에서 직접 profileImg를 받아오므로 후처리 불필요
      List<Post> posts = data.map((json) => Post.fromJson(json)).toList();

      print('[GraphQLService] fetchPosts ok: ${posts.length} items');
      return posts;
    } catch (e, stack) {
      print('GraphQL ERROR: $e');
      print('STACK: $stack');
      rethrow;
    }
  }

  Future<Post?> fetchPost({required String postID}) async {
    const String query = r'''
    query getPostById($postID: String!) {
      getPostById(postID: $postID) {
        postID
        parentID
        userHandle
        userType
        nickname
        profileImg
        content
        type
        media {
          hash
          url
          type
          thumbnailUrl
          duration
        }
        likes
        comments
        shares
        views
        timestamp
        isLiked
        isRetweeted
      }
    }
  ''';

    final options = QueryOptions(
      document: gql(query),
      variables: {'postID': postID},
    );

    try {
      final client = await getClient();
      final result = await client.query(options);

      if (result.hasException) {
        throw Exception(result.exception.toString());
      }

      final data = result.data?['getPostById'];
      if (data == null) return null;

      // 이제 GraphQL에서 직접 profileImg를 받아오므로 후처리 불필요
      return Post.fromJson(data);
    } catch (e, stack) {
      print('GraphQL ERROR: $e');
      print('STACK: $stack');
      rethrow;
    }
  }

  Future<List<Post>> fetchUserPostsByUserId({
    required String userHandle,
    int? count,
  }) async {
    const String query = r'''
    query getUserPosts($userHandle: String!, $count: Int) {
      getUserPosts(userHandle: $userHandle, count: $count) {
        postID
        parentID  
        userHandle
        userType
        nickname
        profileImg
        type
        content
        media {
          hash
          url
          type
          thumbnailUrl
          duration
        }
        likes
        comments
        shares
        views
        timestamp
        isLiked
        isRetweeted
      }
    }
  ''';

    final options = QueryOptions(
      document: gql(query),
      variables: {'userHandle': userHandle, if (count != null) 'count': count},
    );

    try {
      final client = await getClient();
      final result = await client.query(options);

      if (result.hasException) {
        throw Exception(result.exception.toString());
      }
      final List<dynamic> data = result.data?['getUserPosts'] ?? [];

      // 이제 GraphQL에서 직접 profileImg를 받아오므로 후처리 불필요
      List<Post> posts = data.map((json) => Post.fromJson(json)).toList();

      return posts;
    } catch (e, stack) {
      print('GraphQL ERROR: $e');
      print('STACK: $stack');
      rethrow;
    }
  }

  Future<List<Post>> fetchCatPostsByCatHandle({
    required String catHandle,
    int? count,
  }) async {
    const String query = r'''
    query getCatPosts($catHandle: String!, $count: Int) {
      getCatPosts(catHandle: $catHandle, count: $count) {
        postID
        parentID
        hash
        userHandle
        userType
        nickname
        profileImg
        content
        type
        media {
          hash
          url
          type
          thumbnailUrl
          duration
        }
        likes
        comments
        shares
        views
        timestamp
        isLiked
        isRetweeted
      }
    }
  ''';

    final options = QueryOptions(
      document: gql(query),
      variables: {'catHandle': catHandle, if (count != null) 'count': count},
    );

    try {
      final client = await getClient();
      final result = await client.query(options);

      if (result.hasException) {
        throw Exception(result.exception.toString());
      }
      final List<dynamic> data = result.data?['getCatPosts'] ?? [];
      return data.map((json) => Post.fromJson(json)).toList();
    } catch (e, stack) {
      print('GraphQL ERROR: $e');
      print('STACK: $stack');
      rethrow;
    }
  }

  // 댓글 조회 메서드 추가
  Future<List<Post>> fetchComments({
    required String parentID,
    int? count,
  }) async {
    const String query = r'''
    query getComments($parentID: String!, $count: Int) {
      getComments(parentID: $parentID, count: $count) {
        postID
        parentID
        userHandle
        userType
        nickname
        profileImg
        type
        content
        media {
          hash
          url
          type
          thumbnailUrl
          duration
        }
        likes
        comments
        shares
        views
        timestamp
        isLiked
        isRetweeted
      }
    }
  ''';

    final options = QueryOptions(
      document: gql(query),
      variables: {'parentID': parentID, if (count != null) 'count': count},
    );

    try {
      final client = await getClient();
      final result = await client.query(options);

      if (result.hasException) {
        print('GraphQL ERROR in fetchComments: ${result.exception}');
        throw Exception(result.exception.toString());
      }

      final List<dynamic> data = result.data?['getComments'] ?? [];
      print('Fetched ${data.length} comments for parentID: $parentID');

      // 이제 GraphQL에서 직접 profileImg를 받아오므로 후처리 불필요
      List<Post> posts = data.map((json) => Post.fromJson(json)).toList();

      return posts;
    } catch (e, stack) {
      print('GraphQL ERROR in fetchComments: $e');
      print('STACK: $stack');
      rethrow;
    }
  }

  // 보안 강화된 현재 사용자 정보 가져오기 (서버에서 토큰 기반으로 검증)
  Future<Map<String, dynamic>?> getCurrentUserInfo() async {
    const String query = r'''
    query getCurrentUser {
      viewer {
        handle
        nickname
        profileImg
        headerImg
      }
    }
  ''';

    final options = QueryOptions(document: gql(query));

    try {
      final client = await getClient();
      final result = await client.query(options);

      if (result.hasException) {
        throw Exception(result.exception.toString());
      }

      final viewer = result.data?['viewer'];
      if (viewer != null) {
        // 서버에서 받은 정보를 그대로 반환 (클라이언트 저장소 신뢰하지 않음)
        return viewer as Map<String, dynamic>;
      }
      return null;
    } catch (e, stack) {
      print('GraphQL ERROR: $e');
      print('STACK: $stack');
      return null;
    }
  }

  // 현재 사용자 프로필 이미지 URL만 간편 조회
  Future<String?> getCurrentUserProfileImgUrl() async {
    try {
      final viewer = await getCurrentUserInfo();
      if (viewer == null) return null;
      final url = viewer['profileImg'] as String?;
      return url;
    } catch (_) {
      return null;
    }
  }

  // 사용자 프로필 정보 가져오기
  Future<Map<String, dynamic>?> getUserProfile({
    required String userHandle,
  }) async {
    const String query = r'''
    query getUserProfile($userHandle: String!) {
      user(handle: $userHandle) {
        handle
        headerImg
        profileImg
        headerImgHandle
        profileImgHandle
        nickname
        userId  
        bio
        catLevel
        catFrends
        followers
      }
    }
  ''';

    final options = QueryOptions(
      document: gql(query),
      variables: {'userHandle': userHandle},
    );

    try {
      final client = await getClient();
      final result = await client.query(options);

      if (result.hasException) {
        throw Exception(result.exception.toString());
      }

      final userProfile = result.data?['user'];
      print('userProfile: $userProfile');
      if (userProfile != null) {
        return userProfile as Map<String, dynamic>;
      }
      return null;
    } catch (e, stack) {
      print('GraphQL ERROR: $e');
      print('STACK: $stack');
      return null;
    }
  }

  Future<void> updateProfile({
    String? headerImgHandle,
    String? profileImgHandle,
    String? nickname,
    String? userId,
    String? bio,
  }) async {
    const String mutation = r'''
      mutation updateProfile(
        $input: UpdateProfileInput!
      ) {
        updateProfile(input: $input)
      }
    ''';
    final variables = {
      'input': {
        if (headerImgHandle != null) 'headerImgHandle': headerImgHandle,
        if (profileImgHandle != null) 'profileImgHandle': profileImgHandle,
        if (nickname != null) 'nickname': nickname,
        if (userId != null) 'userId': userId,
        if (bio != null) 'bio': bio,
      },
    };
    final client = await getClient();
    final result = await client.mutate(
      MutationOptions(document: gql(mutation), variables: variables),
    );
    if (result.hasException) {
      throw Exception(result.exception.toString());
    }
  }

  // 고양이 프로필 등록/수정
  Future<String> updateCatProfile({
    required String userHandle,
    String? catHandle,
    required String catName,
    required String hometown,
    required String birthday,
    String? profileImg,
    String? bio,
    String? catId,
  }) async {
    const String mutation = r'''
      mutation UpdateCatProfile( $input: UpdateCatProfileInput!) {
        updateCatProfile(input:  $input)
      }
    ''';

    final input = {
      "user_handle": userHandle,
      "cat_handle": catHandle,
      "cat_name": catName,
      "hometown": hometown,
      "birthday": birthday,
      "profile_img": profileImg,
      "bio": bio ?? "",
      "cat_id": catId ?? "",
    };

    final options = MutationOptions(
      document: gql(mutation),
      variables: {"input": input},
    );

    try {
      final client = await getClient();
      final result = await client.mutate(options);

      if (result.hasException) {
        throw Exception(result.exception.toString());
      }

      return result.data?['updateCatProfile'] as String;
    } catch (e, stack) {
      print('GraphQL ERROR: $e');
      print('STACK: $stack');
      rethrow;
    }
  }

  // 고양이 목록 조회
  Future<List<Map<String, dynamic>>> getCatUsersByUserHandle({
    required String userHandle,
  }) async {
    const String query = r'''
      query GetCatUsersByUserHandle($userHandle: String!) {
        catUserByUserHandle(user_handle: $userHandle) {
          cat_handle
          cat_name
          cat_id
          bio
          hometown
          birthday
          user_handle
          profile_img
        }
      }
    ''';

    final options = QueryOptions(
      document: gql(query),
      variables: {'userHandle': userHandle},
    );

    try {
      final client = await getClient();
      final result = await client.query(options);

      if (result.hasException) {
        throw Exception(result.exception.toString());
      }

      final List<dynamic> data = result.data?['catUserByUserHandle'] ?? [];
      //print('data: $data');
      return data.map((json) => json as Map<String, dynamic>).toList();
    } catch (e, stack) {
      print('GraphQL ERROR: $e');
      print('STACK: $stack');
      rethrow;
    }
  }

  // 단일 고양이 정보 조회
  Future<Map<String, dynamic>?> getCatUser({required String catHandle}) async {
    const String query = r'''
      query GetCatUser($catHandle: String!) {
        catUser(cat_handle: $catHandle) {
          cat_handle
          header_img
          profile_img
          cat_name
          cat_id
          bio
          hometown
          birthday
          user_handle
          activity {
            date
            value
          }
          is_following
          is_pending_request
        }
      }
    ''';

    final options = QueryOptions(
      document: gql(query),
      variables: {'catHandle': catHandle},
    );

    try {
      final client = await getClient();
      final result = await client.query(options);

      if (result.hasException) {
        throw Exception(result.exception.toString());
      }

      final data = result.data?['catUser'];
      return data as Map<String, dynamic>?;
    } catch (e, stack) {
      print('GraphQL ERROR: $e');
      print('STACK: $stack');
      rethrow;
    }
  }

  // ========== 인터랙션 관련 Mutations ==========

  // 포스트 좋아요
  Future<bool> likePost({required String postID}) async {
    const String mutation = r'''
      mutation LikePost($postID: String!) {
        likePost(postID: $postID)
      }
    ''';

    final options = MutationOptions(
      document: gql(mutation),
      variables: {'postID': postID},
    );

    try {
      final client = await getClient();
      final result = await client.mutate(options);

      if (result.hasException) {
        print('좋아요 실패: ${result.exception}');
        throw Exception(result.exception.toString());
      }

      return result.data?['likePost'] as bool? ?? false;
    } catch (e, stack) {
      print('GraphQL ERROR in likePost: $e');
      print('STACK: $stack');
      rethrow;
    }
  }

  // 포스트 좋아요 취소
  Future<bool> unlikePost({required String postID}) async {
    const String mutation = r'''
      mutation UnlikePost($postID: String!) {
        unlikePost(postID: $postID)
      }
    ''';

    final options = MutationOptions(
      document: gql(mutation),
      variables: {'postID': postID},
    );

    try {
      final client = await getClient();
      final result = await client.mutate(options);

      if (result.hasException) {
        print('좋아요 취소 실패: ${result.exception}');
        throw Exception(result.exception.toString());
      }

      return result.data?['unlikePost'] as bool? ?? false;
    } catch (e, stack) {
      print('GraphQL ERROR in unlikePost: $e');
      print('STACK: $stack');
      rethrow;
    }
  }

  // 포스트 리트윗
  Future<bool> repostPost({required String postID}) async {
    const String mutation = r'''
      mutation RepostPost($postID: String!) {
        repostPost(postID: $postID)
      }
    ''';

    final options = MutationOptions(
      document: gql(mutation),
      variables: {'postID': postID},
    );

    try {
      final client = await getClient();
      final result = await client.mutate(options);

      if (result.hasException) {
        print('리트윗 실패: ${result.exception}');
        throw Exception(result.exception.toString());
      }

      return result.data?['repostPost'] as bool? ?? false;
    } catch (e, stack) {
      print('GraphQL ERROR in repostPost: $e');
      print('STACK: $stack');
      rethrow;
    }
  }

  // 포스트 리트윗 취소
  Future<bool> unrepostPost({required String postID}) async {
    const String mutation = r'''
      mutation UnrepostPost($postID: String!) {
        unrepostPost(postID: $postID)
      }
    ''';

    final options = MutationOptions(
      document: gql(mutation),
      variables: {'postID': postID},
    );

    try {
      final client = await getClient();
      final result = await client.mutate(options);

      if (result.hasException) {
        print('리트윗 취소 실패: ${result.exception}');
        throw Exception(result.exception.toString());
      }

      return result.data?['unrepostPost'] as bool? ?? false;
    } catch (e, stack) {
      print('GraphQL ERROR in unrepostPost: $e');
      print('STACK: $stack');
      rethrow;
    }
  }

  // ===== Donation & Care =====

  Future<Map<String, dynamic>> getCatAccount({
    required String catHandle,
  }) async {
    const query = r'''
      query GetCatAccount($catHandle: String!) {
        getCatAccount(catHandle: $catHandle) {
          catHandle
          pointBalance
          adRevenueTotal
          monthEarned
          updatedAt
        }
      }
    ''';
    final client = await getClient();
    final res = await client.query(
      QueryOptions(document: gql(query), variables: {"catHandle": catHandle}),
    );
    if (res.hasException) {
      throw Exception(res.exception.toString());
    }
    return Map<String, dynamic>.from(res.data!["getCatAccount"] as Map);
  }

  Future<Map<String, dynamic>> donatePoints({
    required String catHandle,
    required double amount,
  }) async {
    const mutation = r'''
      mutation DonatePoints($input: DonatePointsInput!) {
        donatePoints(input: $input) {
          catHandle
          pointBalance
          adRevenueTotal
          monthEarned
          updatedAt
        }
      }
    ''';
    final client = await getClient();
    final res = await client.mutate(
      MutationOptions(
        document: gql(mutation),
        variables: {
          "input": {"catHandle": catHandle, "amount": amount},
        },
      ),
    );
    if (res.hasException) {
      throw Exception(res.exception.toString());
    }
    return Map<String, dynamic>.from(res.data!["donatePoints"] as Map);
  }

  Future<Map<String, dynamic>> submitCare({
    required String catHandle,
    required List<String> mediaUrls,
    String? description,
  }) async {
    const mutation = r'''
      mutation SubmitCare($input: SubmitCareInput!) {
        submitCare(input: $input) {
          id
          catHandle
          ownerHandle
          mediaUrls
          description
          status
          aiScore
          qualityScore
          diversityScore
          fraudScore
          createdAt
        }
      }
    ''';
    final client = await getClient();
    final res = await client.mutate(
      MutationOptions(
        document: gql(mutation),
        variables: {
          "input": {
            "catHandle": catHandle,
            "mediaUrls": mediaUrls,
            if (description != null) "description": description,
          },
        },
      ),
    );
    if (res.hasException) {
      throw Exception(res.exception.toString());
    }
    return Map<String, dynamic>.from(res.data!["submitCare"] as Map);
  }

  Future<List<Map<String, dynamic>>> listCareVerifications({
    required String catHandle,
    String? status, // "PENDING" | "APPROVED" | "REJECTED"
    int limit = 20,
    int offset = 0,
  }) async {
    const query = r'''
      query ListCareVerifications($catHandle: String!, $status: CareStatus, $limit: Int, $offset: Int) {
        listCareVerifications(catHandle: $catHandle, status: $status, limit: $limit, offset: $offset) {
          id
          catHandle
          ownerHandle
          mediaUrls
          description
          status
          aiScore
          qualityScore
          diversityScore
          fraudScore
          createdAt
        }
      }
    ''';
    final vars = {
      "catHandle": catHandle,
      "limit": limit,
      "offset": offset,
      if (status != null) "status": status,
    };
    final client = await getClient();
    final res = await client.query(
      QueryOptions(document: gql(query), variables: vars),
    );
    if (res.hasException) {
      throw Exception(res.exception.toString());
    }
    final List<dynamic> items = res.data?["listCareVerifications"] ?? [];
    return items.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  // 통합 기부 API
  Future<Map<String, dynamic>> processDonation({
    required String donorHandle,
    required String recipientHandle,
    required String targetType,
    required String donationType,
    required double amount,
    required String currency,
    String? itemHandle,
    double? itemAmount,
  }) async {
    const mutation = r'''
      mutation ProcessDonation($input: DonationInput!) {
        processDonation(input: $input) {
          transactionId
          donorHandle
          recipientHandle
          targetType
          donationType
          amount
          currency
          status
          createdAt
        }
      }
    ''';

    try {
      final client = await getClient();
      final res = await client.mutate(
        MutationOptions(
          document: gql(mutation),
          variables: {
            "input": {
              "donorHandle": donorHandle,
              "recipientHandle": recipientHandle,
              "targetType": targetType,
              "donationType": donationType,
              "amount": amount,
              "currency": currency,
              if (itemHandle != null) "itemHandle": itemHandle,
              if (itemAmount != null) "itemAmount": itemAmount,
            },
          },
        ),
      );

      if (res.hasException) {
        throw Exception(res.exception.toString());
      }

      return Map<String, dynamic>.from(res.data?["processDonation"] ?? {});
    } catch (e) {
      print('통합 기부 API 호출 실패: $e');
      rethrow;
    }
  }

  // 기부자 랭킹 조회 API
  Future<List<Map<String, dynamic>>> getDonationRanking({
    required String catHandle,
    int limit = 10,
  }) async {
    const query = r'''
      query GetDonationRanking($catHandle: String!, $limit: Int!) {
        getDonationRanking(catHandle: $catHandle, limit: $limit) {
          donorHandle
          donorNickname
          totalAmount
          currency
          rank
        }
      }
    ''';

    try {
      final client = await getClient();
      final res = await client.query(
        QueryOptions(
          document: gql(query),
          variables: {"catHandle": catHandle, "limit": limit},
        ),
      );

      if (res.hasException) {
        throw Exception(res.exception.toString());
      }

      final List<dynamic> rankings = res.data?["getDonationRanking"] ?? [];
      return rankings.map((e) => Map<String, dynamic>.from(e as Map)).toList();
    } catch (e) {
      print('기부자 랭킹 조회 API 호출 실패: $e');
      rethrow;
    }
  }

  // 기부 기록 조회 API
  Future<List<Map<String, dynamic>>> getDonationRecords({
    required String catHandle,
    int limit = 20,
    int offset = 0,
  }) async {
    const query = r'''
      query GetDonationRecords($catHandle: String!, $limit: Int!, $offset: Int!) {
        getDonationRecords(catHandle: $catHandle, limit: $limit, offset: $offset) {
          transactionId
          donorHandle
          donorNickname
          amount
          currency
          createdAt
        }
      }
    ''';

    try {
      final client = await getClient();
      final res = await client.query(
        QueryOptions(
          document: gql(query),
          variables: {"catHandle": catHandle, "limit": limit, "offset": offset},
        ),
      );

      if (res.hasException) {
        throw Exception(res.exception.toString());
      }

      final List<dynamic> records = res.data?["getDonationRecords"] ?? [];
      return records.map((e) => Map<String, dynamic>.from(e as Map)).toList();
    } catch (e) {
      print('기부 기록 조회 API 호출 실패: $e');
      rethrow;
    }
  }

  // 사용자 모금 요청 목록 조회 API
  Future<List<Map<String, dynamic>>> getUserDonationRequests({
    required String userHandle,
    int limit = 50,
    int offset = 0,
  }) async {
    const query = r'''
      query GetUserDonationRequests($userHandle: String!, $limit: Int!, $offset: Int!) {
        getUserDonationRequests(userHandle: $userHandle, limit: $limit, offset: $offset) {
          reqHandle
          userHandle
          catHandle
          title
          description
          goodsHandle
          goodsName
          targetAmount
          donatedAmount
          status
          createdAt
        }
      }
    ''';

    try {
      final client = await getClient();
      final res = await client.query(
        QueryOptions(
          document: gql(query),
          variables: {
            "userHandle": userHandle,
            "limit": limit,
            "offset": offset,
          },
        ),
      );

      if (res.hasException) {
        throw Exception(res.exception.toString());
      }

      final List<dynamic> requests = res.data?["getUserDonationRequests"] ?? [];
      return requests.map((e) => Map<String, dynamic>.from(e as Map)).toList();
    } catch (e) {
      print('사용자 모금 요청 목록 조회 API 호출 실패: $e');
      rethrow;
    }
  }

  // 상품 검색 API
  Future<List<Map<String, dynamic>>> searchProducts({
    required String query,
    int limit = 20,
  }) async {
    const queryGraphQL = r'''
      query SearchProducts($query: String!, $limit: Int!) {
        searchProducts(query: $query, limit: $limit) {
          id
          name
          company
          price
          category
          weight
          imageUrl
        }
      }
    ''';

    try {
      final client = await getClient();
      final res = await client.query(
        QueryOptions(
          document: gql(queryGraphQL),
          variables: {"query": query, "limit": limit},
        ),
      );

      if (res.hasException) {
        throw Exception(res.exception.toString());
      }

      final List<dynamic> products = res.data?["searchProducts"] ?? [];
      return products.map((e) => Map<String, dynamic>.from(e as Map)).toList();
    } catch (e) {
      print('상품 검색 API 호출 실패: $e');
      rethrow;
    }
  }

  // 모금 요청 생성 API
  Future<Map<String, dynamic>> createDonationRequest({
    required String userHandle,
    required String catHandle,
    required String title,
    required String description,
    required String goodsHandle,
    required double targetAmount,
  }) async {
    const mutation = r'''
      mutation CreateDonationRequest($input: DonationRequestInput!) {
        createDonationRequest(input: $input) {
          reqHandle
          userHandle
          catHandle
          title
          description
          goodsHandle
          targetAmount
          status
          createdAt
        }
      }
    ''';

    try {
      final client = await getClient();
      final res = await client.mutate(
        MutationOptions(
          document: gql(mutation),
          variables: {
            "input": {
              "userHandle": userHandle,
              "catHandle": catHandle,
              "title": title,
              "description": description,
              "goodsHandle": goodsHandle,
              "targetAmount": targetAmount,
            },
          },
        ),
      );

      if (res.hasException) {
        throw Exception(res.exception.toString());
      }

      return Map<String, dynamic>.from(
        res.data?["createDonationRequest"] ?? {},
      );
    } catch (e) {
      print('모금 요청 생성 API 호출 실패: $e');
      rethrow;
    }
  }

  // 사용자 잔고 조회 API
  Future<double> getUserBalance({required String userHandle}) async {
    const query = r'''
      query GetUserBalance($userHandle: String!) {
        getUserBalance(userHandle: $userHandle)
      }
    ''';

    try {
      final client = await getClient();
      final res = await client.query(
        QueryOptions(
          document: gql(query),
          variables: {"userHandle": userHandle},
        ),
      );

      if (res.hasException) {
        throw Exception(res.exception.toString());
      }

      final balance = res.data?["getUserBalance"] ?? 0.0;
      return (balance is int) ? balance.toDouble() : balance;
    } catch (e) {
      print('사용자 잔고 조회 API 호출 실패: $e');
      rethrow;
    }
  }
}
