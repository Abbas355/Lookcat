import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../feed/models/post.dart';
import '../../feed/widgets/post_card.dart';
import 'package:lookcat_flutter/services/graphql_service.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:lookcat_flutter/services/media_api_service.dart';
import 'cat_profile_edit_page.dart';
import 'create_cat_post_page.dart';
import '../../care/view/care_submit_page.dart';

class CatProfilePage extends StatefulWidget {
  final bool isEmbedded; // 다른 페이지에 임베드될 때 사용
  final String? catHandle; // 고양이 핸들
  final String? userHandle; // 유저 핸들
  final Function(double)? onScroll; // 스크롤 콜백 추가

  const CatProfilePage({
    super.key,
    this.isEmbedded = false,
    this.catHandle,
    this.userHandle,
    this.onScroll,
  });

  @override
  State<CatProfilePage> createState() => _CatProfilePageState();
}

class _CatProfilePageState extends State<CatProfilePage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final List<Post> _posts = [];
  double _lastScrollOffset = 0.0;
  bool _isScrolling = false;
  final ScrollController _scrollController = ScrollController();
  final GraphQLService _graphQLService = GraphQLService();
  bool _isLoading = false;
  bool _isOwnCat = false;
  bool _isProfileCheckComplete = false;

  // 고양이 프로필 정보
  Map<String, dynamic>? _catProfile;
  bool _isProfileLoading = false;

  // 팔로우 관련 상태
  bool _isFollowing = false;
  bool _isPendingRequest = false;
  int _followerCount = 0;
  bool _canFollow = false;
  bool _isFollowLoading = false;

  @override
  void initState() {
    super.initState();
    print('catHandle@@@@ ${widget.catHandle}');
    print('userHandle@@@: ${widget.userHandle}');
    _tabController = TabController(length: 3, vsync: this);
    _initializeProfile();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _initializeProfile() async {
    // 먼저 소유자 확인을 완료한 후 프로필을 로드
    await _checkIfOwnCat();
    await Future.wait([_loadCatPosts(), _loadCatProfile()]);
  }

  Future<void> _loadCatProfile() async {
    if (widget.catHandle == null || widget.catHandle!.isEmpty) {
      return;
    }

    setState(() {
      _isProfileLoading = true;
    });

    try {
      final catProfile = await _graphQLService.getCatUser(
        catHandle: widget.catHandle!,
      );

      print('catProfile: $catProfile');
      String? profileImgUrl;
      final mediaService = MediaApiService();

      if (catProfile?['profile_img'] != null &&
          catProfile!['profile_img'].toString().isNotEmpty) {
        try {
          // 핸들을 URL로 변환
          profileImgUrl = await mediaService.getSignedUrl(
            catProfile['profile_img'].toString(),
            "profile",
            "cat_profile",
          );
          print('변환된 프로필 이미지 URL: $profileImgUrl');
        } catch (e) {
          print('프로필 이미지 URL 변환 오류: $e');
          profileImgUrl = null; // 실패 시 null로 설정
        }
      }

      if (mounted) {
        setState(() {
          _catProfile = {...?catProfile, 'profile_img': profileImgUrl};

          // 팔로우 정보 업데이트
          _isFollowing = false;
          _isPendingRequest = false;
          _followerCount = 5;
          _canFollow = !_isOwnCat; // 자신의 고양이가 아닐 때만 팔로우 가능

          _isProfileLoading = false;
        });
      }
    } catch (e) {
      print('고양이 프로필 정보 로드 오류: $e');
      if (mounted) {
        setState(() {
          _isProfileLoading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('고양이 프로필 정보를 불러오는데 실패했습니다: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _loadCatPosts() async {
    if (_isLoading) return;

    setState(() {
      _isLoading = true;
    });

    try {
      List<Post> posts = [];

      if (widget.catHandle != null && widget.catHandle!.isNotEmpty) {
        // 고양이 핸들로 게시물 로드 (User와 동일한 방식 사용)
        print('Loading posts for cat: ${widget.catHandle}');
        posts = await _graphQLService.fetchUserPostsByUserId(
          userHandle: widget.catHandle!,
          count: 20,
        );
        print('Loaded ${posts.length} posts for cat ${widget.catHandle}');
      } else {
        // catHandle이 없는 경우 빈 리스트
        print('No catHandle provided');
        posts = [];
      }

      if (mounted) {
        setState(() {
          _posts.clear();
          _posts.addAll(posts);
          _isLoading = false;
        });
      }
    } catch (e) {
      print('고양이 게시물 로드 오류: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('고양이 게시물을 불러오는데 실패했습니다: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _checkIfOwnCat() async {
    try {
      final currentUserHandle = await const FlutterSecureStorage().read(
        key: 'userHandle',
      );
      if (currentUserHandle == null) {
        throw Exception('유저 정보를 불러올 수 없습니다. 다시 로그인해주세요.');
      }
      if (widget.userHandle == currentUserHandle) {
        if (mounted) {
          setState(() {
            _isOwnCat = true;
            _isProfileCheckComplete = true;
          });
        }
      } else {
        print('@#@#currentUserHandle: $currentUserHandle');
        print('@#@#widget.userHandle: ${widget.userHandle}');
        if (mounted) {
          setState(() {
            _isOwnCat = false;
            _isProfileCheckComplete = true;
          });
        }
      }
    } catch (e) {
      print('고양이 소유자 확인 오류: $e');
      if (mounted) {
        setState(() {
          _isOwnCat = false;
          _isProfileCheckComplete = true;
        });
      }
    }
  }

  Future<void> _followCat() async {
    if (_isFollowLoading || widget.catHandle == null) return;

    setState(() {
      _isFollowLoading = true;
    });

    try {
      // TODO: GraphQL Mutation 호출
      await Future.delayed(const Duration(seconds: 1));

      if (mounted) {
        setState(() {
          _isPendingRequest = true;
          _isFollowLoading = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('집사 신청이 완료되었습니다!'),
            backgroundColor: Color(0xFF87E419),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isFollowLoading = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('집사 신청에 실패했습니다: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _cancelFollowRequest() async {
    if (_isFollowLoading || widget.catHandle == null) return;

    setState(() {
      _isFollowLoading = true;
    });

    try {
      // TODO: GraphQL Mutation 호출
      await Future.delayed(const Duration(seconds: 1));

      if (mounted) {
        setState(() {
          _isPendingRequest = false;
          _isFollowLoading = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('집사 신청이 취소되었습니다'),
            backgroundColor: Colors.orange,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isFollowLoading = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('신청 취소에 실패했습니다: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _unfollowCat() async {
    if (_isFollowLoading || widget.catHandle == null) return;

    setState(() {
      _isFollowLoading = true;
    });

    try {
      // TODO: GraphQL Mutation 호출
      await Future.delayed(const Duration(seconds: 1));

      if (mounted) {
        setState(() {
          _isFollowing = false;
          _isPendingRequest = false;
          _followerCount = _followerCount > 0 ? _followerCount - 1 : 0;
          _isFollowLoading = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('언팔로우 되었습니다'),
            backgroundColor: Colors.orange,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isFollowLoading = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('언팔로우에 실패했습니다: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _onScroll(double offset) {
    if (!_isScrolling) {
      _isScrolling = true;
      Future.delayed(const Duration(milliseconds: 100), () {
        _isScrolling = false;
      });
    } else {
      return;
    }

    if (widget.onScroll != null) {
      widget.onScroll!(offset);
    }
  }

  Future<void> _navigateToCreatePost() async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (context) => CreateCatPostPage(
          catHandle: widget.catHandle,
          catName: _catProfile?['cat_name'] ?? '고양이',
        ),
      ),
    );

    // 게시물이 성공적으로 작성된 경우 새로고침
    if (result == true) {
      _loadCatPosts();
    }
  }

  @override
  Widget build(BuildContext context) {
    final body = NotificationListener<ScrollNotification>(
      onNotification: (ScrollNotification scrollInfo) {
        _onScroll(scrollInfo.metrics.pixels);
        return false;
      },
      child: NestedScrollView(
        controller: _scrollController,
        headerSliverBuilder: (context, innerBoxIsScrolled) {
          return [
            SliverAppBar(
              backgroundColor: Colors.white,
              expandedHeight: 140.0,
              floating: false,
              pinned: true,
              elevation: 0,
              automaticallyImplyLeading: !widget.isEmbedded,
              leading: widget.isEmbedded
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.arrow_back, color: Colors.black),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
              actions: [
                if (_isProfileCheckComplete)
                  PopupMenuButton<String>(
                    icon: const Icon(Icons.more_horiz, color: Colors.black),
                    padding: EdgeInsets.zero,
                    splashRadius: 24,
                    onSelected: (String value) {
                      if (value == 'edit_profile') {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => CatProfileEditPage(
                              catHandle: widget.catHandle,
                              catProfile: _catProfile,
                            ),
                          ),
                        );
                      } else if (value == 'follow') {
                        _followCat();
                      } else if (value == 'cancel_request') {
                        _cancelFollowRequest();
                      } else if (value == 'unfollow') {
                        _unfollowCat();
                      }
                    },
                    itemBuilder: (BuildContext context) => [
                      if (_isOwnCat)
                        const PopupMenuItem<String>(
                          value: 'edit_profile',
                          child: Row(
                            children: [
                              Icon(Icons.edit, size: 20, color: Colors.black54),
                              SizedBox(width: 8),
                              Text(
                                '프로필 수정',
                                style: TextStyle(fontFamily: 'Roboto Mono'),
                              ),
                            ],
                          ),
                        ),
                      if (!_isOwnCat &&
                          _canFollow &&
                          !_isFollowing &&
                          !_isPendingRequest)
                        PopupMenuItem<String>(
                          value: 'follow',
                          child: Row(
                            children: [
                              const Icon(
                                Icons.favorite_border,
                                size: 20,
                                color: Colors.black54,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                _isFollowLoading ? '신청 중...' : '집사 신청',
                                style: const TextStyle(
                                  fontFamily: 'Roboto Mono',
                                ),
                              ),
                            ],
                          ),
                        ),
                      if (!_isOwnCat && _isPendingRequest)
                        PopupMenuItem<String>(
                          value: 'cancel_request',
                          child: Row(
                            children: [
                              const Icon(
                                Icons.pending,
                                size: 20,
                                color: Colors.orange,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                '신청 취소',
                                style: const TextStyle(
                                  fontFamily: 'Roboto Mono',
                                ),
                              ),
                            ],
                          ),
                        ),
                      if (!_isOwnCat && _isFollowing)
                        const PopupMenuItem<String>(
                          value: 'unfollow',
                          child: Row(
                            children: [
                              Icon(Icons.favorite, size: 20, color: Colors.red),
                              SizedBox(width: 8),
                              Text(
                                '언팔로우',
                                style: TextStyle(fontFamily: 'Roboto Mono'),
                              ),
                            ],
                          ),
                        ),
                    ].where((item) => item != null).toList(),
                  ),
              ],
              flexibleSpace: FlexibleSpaceBar(
                background: Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0xFFFFE0B2), Color(0xFFFFCC80)],
                    ),
                  ),
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.1),
                    ),
                  ),
                ),
              ),
            ),
            SliverToBoxAdapter(child: _buildCatProfileHeader()),
            SliverPersistentHeader(
              delegate: _SliverTabBarDelegate(
                TabBar(
                  controller: _tabController,
                  labelColor: const Color(0xFF87E419),
                  unselectedLabelColor: Colors.grey[600],
                  indicatorColor: const Color(0xFF87E419),
                  labelStyle: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontFamily: 'Roboto Mono',
                  ),
                  unselectedLabelStyle: const TextStyle(
                    fontFamily: 'Roboto Mono',
                  ),
                  tabs: const [
                    Tab(text: 'Posts'),
                    Tab(text: 'Photos'),
                    Tab(text: 'Friends'),
                  ],
                ),
              ),
              pinned: true,
            ),
          ];
        },
        body: TabBarView(
          controller: _tabController,
          children: [
            _buildCatPosts(),
            _buildCatPhotos(),
            _buildEmptyTab('Cat friends will be shown here'),
          ],
        ),
      ),
    );

    if (widget.isEmbedded) {
      return body;
    } else {
      return Scaffold(
        backgroundColor: Colors.white,
        body: body,
        floatingActionButton: _isProfileCheckComplete && _isOwnCat
            ? FloatingActionButton(
                onPressed: () async {
                  final catHandle =
                      widget.catHandle ?? _catProfile?['cat_handle'] ?? '';
                  if (catHandle.isEmpty) return;
                  await showModalBottomSheet(
                    context: context,
                    shape: const RoundedRectangleBorder(
                      borderRadius: BorderRadius.vertical(
                        top: Radius.circular(16),
                      ),
                    ),
                    builder: (ctx) {
                      return SafeArea(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            ListTile(
                              leading: const Icon(Icons.post_add),
                              title: const Text('게시글 작성'),
                              onTap: () async {
                                Navigator.pop(ctx);
                                await _navigateToCreatePost();
                              },
                            ),
                            ListTile(
                              leading: const Icon(Icons.verified_user),
                              title: const Text('케어 인증 업로드'),
                              onTap: () async {
                                Navigator.pop(ctx);
                                await Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => CreateCatPostPage(
                                      catHandle: catHandle,
                                      catName:
                                          _catProfile?['cat_name'] ?? '고양이',
                                    ),
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
                backgroundColor: Colors.orange.shade400,
                child: const Icon(Icons.add, color: Colors.white),
                tooltip: '작성',
              )
            : null,
        floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
      );
    }
  }

  Widget _buildCatProfileHeader() {
    if (_isProfileLoading) {
      return Transform.translate(
        offset: const Offset(0, 0),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Container(
                    width: 88,
                    height: 88,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.grey[300],
                    ),
                  ),
                  Container(
                    width: 80,
                    height: 32,
                    decoration: BoxDecoration(
                      color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                width: 120,
                height: 24,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(height: 8),
              Container(
                width: 80,
                height: 16,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(height: 16),
              _buildCatStatsAndInfo(),
              const SizedBox(height: 24),
            ],
          ),
        ),
      );
    }

    return Transform.translate(
      offset: const Offset(0, 0),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                CircleAvatar(
                  radius: 44,
                  backgroundColor: Colors.white,
                  child: ClipOval(
                    child: _catProfile?['profile_img'] != null
                        ? CachedNetworkImage(
                            imageUrl: _catProfile!['profile_img'],
                            width: 80,
                            height: 80,
                            fit: BoxFit.cover,
                            placeholder: (context, url) => Container(
                              width: 80,
                              height: 80,
                              color: Colors.grey[300],
                              child: const Center(
                                child: CircularProgressIndicator(
                                  color: Color(0xFF87E419),
                                  strokeWidth: 2,
                                ),
                              ),
                            ),
                            errorWidget: (context, url, error) => Container(
                              width: 80,
                              height: 80,
                              color: Colors.grey[300],
                              child: const Icon(
                                Icons.pets,
                                color: Colors.grey,
                                size: 40,
                              ),
                            ),
                          )
                        : Container(
                            width: 80,
                            height: 80,
                            color: Colors.grey[300],
                            child: const Icon(
                              Icons.pets,
                              color: Colors.grey,
                              size: 40,
                            ),
                          ),
                  ),
                ),
                Row(
                  children: [
                    if (_isProfileCheckComplete &&
                        !_isOwnCat &&
                        _canFollow) ...[
                      if (!_isFollowing && !_isPendingRequest)
                        _buildChipButton(
                          context,
                          label: _isFollowLoading ? '신청 중...' : '집사 신청',
                          color: const Color(0xFF87E419),
                          onTap: _isFollowLoading ? null : _followCat,
                        )
                      else if (_isPendingRequest)
                        _buildChipButton(
                          context,
                          label: '신청 대기 중',
                          color: Colors.orange,
                          onTap: null,
                        )
                      else if (_isFollowing)
                        _buildChipButton(
                          context,
                          label: '집사 $_followerCount명',
                          color: const Color(0xFF87E419),
                          onTap: null,
                        ),
                    ],
                    if (_isProfileCheckComplete && _isOwnCat) ...[
                      const SizedBox(width: 8),
                      _buildChipButton(
                        context,
                        label: '케어 인증',
                        color: const Color(0xFF87E419),
                        onTap: () async {
                          final catHandle =
                              widget.catHandle ??
                              _catProfile?['cat_handle'] ??
                              '';
                          if (catHandle.isEmpty) return;
                          final result = await Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) =>
                                  CareSubmitPage(catHandle: catHandle),
                            ),
                          );
                          if (result == true) {
                            // 필요 시 새로고침 훅
                          }
                        },
                      ),
                    ],
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              _catProfile?['cat_name'] ?? '고양이',
              style: const TextStyle(
                color: Colors.black,
                fontSize: 24,
                fontWeight: FontWeight.bold,
                fontFamily: 'Roboto Mono',
              ),
            ),
            const SizedBox(height: 4),
            if (_catProfile?['cat_handle'] != null) ...[
              Text(
                '@${_catProfile!['cat_handle']}',
                style: TextStyle(
                  color: Colors.grey[600],
                  fontSize: 16,
                  fontFamily: 'Roboto Mono',
                ),
              ),
              const SizedBox(height: 8),
            ],
            Text(
              _catProfile?['bio'] ?? '귀여운 고양이입니다 🐱\n매일 새로운 모험을 떠나요!',
              style: TextStyle(
                color: Colors.grey[600],
                fontSize: 14,
                fontFamily: 'Roboto Mono',
                height: 1.4,
              ),
            ),
            const SizedBox(height: 16),
            _buildCatStatsAndInfo(),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildChipButton(
    BuildContext context, {
    required String label,
    required Color color,
    VoidCallback? onTap,
  }) {
    return ActionChip(
      label: Text(label),
      onPressed: onTap,
      backgroundColor: color,
      labelStyle: const TextStyle(
        color: Colors.black,
        fontWeight: FontWeight.bold,
        fontFamily: 'Roboto Mono',
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    );
  }

  Widget _buildCatStatsAndInfo() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 4,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.start,
            children: [
              _buildStatRow('출생지', _catProfile?['hometown'] ?? '캣닢언덕'),
              const SizedBox(height: 8),
              _buildStatRow('나이', _calculateAge(_catProfile?['birthday'])),
              const SizedBox(height: 8),
              _buildStatRow('집사', _catProfile?['user_handle'] ?? '미상'),
              const SizedBox(height: 16),
              _buildActivityChart(),
            ],
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          flex: 5,
          child: AspectRatio(
            aspectRatio: 1.0,
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                color: Colors.orange[100],
              ),
              child: const Center(
                child: Icon(Icons.home, size: 40, color: Colors.orange),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildActivityChart() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '활동',
          style: TextStyle(
            color: Colors.grey[600],
            fontSize: 12,
            fontFamily: 'Roboto Mono',
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        _buildGrassChart(),
      ],
    );
  }

  Widget _buildGrassChart() {
    const int weeks = 12;
    const int daysPerWeek = 7;

    List<List<int>> weeklyData = [];

    for (int week = 0; week < weeks; week++) {
      List<int> weekData = [];
      for (int day = 0; day < daysPerWeek; day++) {
        int activity = (day == 5 || day == 6)
            ? (DateTime.now().millisecond % 3)
            : (DateTime.now().millisecond + week + day) % 5;
        weekData.add(activity);
      }
      weeklyData.add(weekData);
    }

    return Container(
      height: 60,
      child: Column(
        children: List.generate(daysPerWeek, (dayIndex) {
          return Expanded(
            child: Row(
              children: List.generate(weeks, (weekIndex) {
                final activity = weeklyData[weekIndex][dayIndex];
                return Expanded(
                  child: Container(
                    margin: const EdgeInsets.all(0.5),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(1),
                      color: _getActivityColor(activity),
                    ),
                  ),
                );
              }),
            ),
          );
        }),
      ),
    );
  }

  Color _getActivityColor(int level) {
    switch (level) {
      case 0:
        return Colors.grey[200]!;
      case 1:
        return const Color(0xFF87E419).withOpacity(0.3);
      case 2:
        return const Color(0xFF87E419).withOpacity(0.5);
      case 3:
        return const Color(0xFF87E419).withOpacity(0.7);
      case 4:
        return const Color(0xFF87E419);
      default:
        return Colors.grey[200]!;
    }
  }

  String _calculateAge(String? birthday) {
    if (birthday == null || birthday.isEmpty) return '미상';

    try {
      final birthDate = DateTime.parse(birthday);
      final now = DateTime.now();
      final age = now.difference(birthDate).inDays ~/ 365;
      return '${age}살';
    } catch (e) {
      return '미상';
    }
  }

  Widget _buildStatRow(String label, String value) {
    return Row(
      children: [
        SizedBox(
          width: 50,
          child: Text(
            label,
            style: TextStyle(
              color: Colors.grey[600],
              fontSize: 14,
              fontFamily: 'Roboto Mono',
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              color: Colors.black,
              fontSize: 14,
              fontWeight: FontWeight.bold,
              fontFamily: 'Roboto Mono',
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCatPhotos() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFF87E419)),
      );
    }

    // 사진이 있는 게시물들만 필터링
    final postsWithPhotos = _posts
        .where((post) => post.media != null && post.media!.isNotEmpty)
        .toList();

    if (postsWithPhotos.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.photo_camera, size: 64, color: Colors.grey[400]),
            const SizedBox(height: 16),
            Text(
              '사진이 없습니다',
              style: TextStyle(
                color: Colors.grey[600],
                fontSize: 16,
                fontFamily: 'Roboto Mono',
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _isOwnCat ? '첫 번째 사진을 업로드해보세요!' : '이 고양이의 사진이 아직 없습니다',
              style: TextStyle(
                color: Colors.grey[500],
                fontSize: 14,
                fontFamily: 'Roboto Mono',
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadCatPosts,
      color: const Color(0xFF87E419),
      child: GridView.builder(
        padding: const EdgeInsets.all(8),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          crossAxisSpacing: 8,
          mainAxisSpacing: 8,
          childAspectRatio: 1.0,
        ),
        itemCount: postsWithPhotos.length,
        itemBuilder: (context, index) {
          final post = postsWithPhotos[index];
          final firstMedia = post.media!.first;

          return ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(8),
              ),
              child: firstMedia.url.isNotEmpty
                  ? CachedNetworkImage(
                      imageUrl: firstMedia.url,
                      fit: BoxFit.cover,
                      placeholder: (context, url) => Container(
                        color: Colors.grey[300],
                        child: const Center(
                          child: CircularProgressIndicator(
                            color: Color(0xFF87E419),
                            strokeWidth: 2,
                          ),
                        ),
                      ),
                      errorWidget: (context, url, error) => Container(
                        color: Colors.grey[300],
                        child: const Icon(
                          Icons.broken_image,
                          color: Colors.grey,
                        ),
                      ),
                    )
                  : Container(
                      color: Colors.grey[300],
                      child: const Icon(
                        Icons.image,
                        color: Colors.grey,
                        size: 40,
                      ),
                    ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildCatPosts() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFF87E419)),
      );
    }

    if (_posts.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.pets, size: 64, color: Colors.grey[400]),
            const SizedBox(height: 16),
            Text(
              '게시물이 없습니다',
              style: TextStyle(
                color: Colors.grey[600],
                fontSize: 16,
                fontFamily: 'Roboto Mono',
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _isOwnCat ? '첫 번째 게시물을 작성해보세요!' : '이 고양이의 게시물이 아직 없습니다',
              style: TextStyle(
                color: Colors.grey[500],
                fontSize: 14,
                fontFamily: 'Roboto Mono',
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadCatPosts,
      color: const Color(0xFF87E419),
      child: ListView.builder(
        itemCount: _posts.length,
        padding: EdgeInsets.zero,
        itemBuilder: (context, index) {
          return PostCard(
            post: _posts[index],
            backgroundColor: Colors.white,
            onLike: (id) {},
            onComment: (id) {},
            onRetweet: (id) {},
            onShare: (id) {},
            onProfileTap: () {
              _refreshProfile();
            },
          );
        },
      ),
    );
  }

  void _refreshProfile() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOut,
      );
    }

    _loadCatPosts();
    _loadCatProfile();
  }

  Widget _buildEmptyTab(String message) {
    return Center(
      child: Text(
        message,
        style: TextStyle(color: Colors.grey[600], fontFamily: 'Roboto Mono'),
      ),
    );
  }
}

class _SliverTabBarDelegate extends SliverPersistentHeaderDelegate {
  _SliverTabBarDelegate(this._tabBar);

  final TabBar _tabBar;

  @override
  double get minExtent => _tabBar.preferredSize.height;
  @override
  double get maxExtent => _tabBar.preferredSize.height;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return Container(color: Colors.white, child: _tabBar);
  }

  @override
  bool shouldRebuild(_SliverTabBarDelegate oldDelegate) {
    return false;
  }
}
