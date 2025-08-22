import 'package:flutter/material.dart';
import '../../feed/models/post.dart';
import 'package:lookcat_flutter/services/graphql_service.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:lookcat_flutter/services/media_api_service.dart';
import 'package:lookcat_flutter/core/widgets/sliver_tabbar_delegate.dart';
import 'package:lookcat_flutter/features/my_cat/widgets/cat_profile_appbar.dart';
import 'package:lookcat_flutter/features/my_cat/widgets/cat_profile_header.dart';
import 'package:lookcat_flutter/features/my_cat/widgets/cat_posts_list.dart';
import 'package:lookcat_flutter/features/my_cat/widgets/cat_photos_grid.dart';
import 'cat_profile_edit_page.dart';
import 'create_cat_post_page.dart';
import 'donation_settings_page.dart';
import 'donation_status_page.dart';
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
  // double _lastScrollOffset = 0.0;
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
    // 프로필을 먼저 로드해서 user_handle 확보 후 소유자 확인
    await _loadCatProfile();
    await _loadCatPosts();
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

        // 프로필 로드 후 소유자 확인 다시 실행
        await _checkIfOwnCat();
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

      // 현재 백엔드 스키마는 user_handle 기준으로 feed를 구성하므로,
      // 고양이 게시물도 소유자 user_handle로 조회해야 함
      //final ownerHandle = widget.userHandle ?? _catProfile?['user_handle'];
      if (widget.catHandle != null && widget.catHandle!.isNotEmpty) {
        print('Loading posts for owner(user_handle): ${widget.catHandle}');
        posts = await _graphQLService.fetchUserPostsByUserId(
          userHandle: widget.catHandle!,
          count: 20,
        );
        print('Loaded ${posts.length} posts for owner ${widget.catHandle}');
      } else {
        print('No owner user_handle available to load posts');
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

      // 고양이 프로필이 로드되었는지 확인
      if (_catProfile != null && _catProfile!['user_handle'] != null) {
        final catOwnerHandle = _catProfile!['user_handle'];
        print('@#@#currentUserHandle: $currentUserHandle');
        print('@#@#catOwnerHandle: $catOwnerHandle');

        if (mounted) {
          setState(() {
            _isOwnCat = (currentUserHandle == catOwnerHandle);
            _isProfileCheckComplete = true;
          });
        }
      } else {
        // 프로필이 아직 로드되지 않았으면 임시로 false로 설정
        // 프로필 로드 후 다시 확인됨
        if (mounted) {
          setState(() {
            _isOwnCat = false;
            _isProfileCheckComplete = false;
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
            CatProfileAppBar(
              isEmbedded: widget.isEmbedded,
              isProfileCheckComplete: _isProfileCheckComplete,
              isOwnCat: _isOwnCat,
              canFollow: _canFollow,
              isFollowing: _isFollowing,
              isPendingRequest: _isPendingRequest,
              isFollowLoading: _isFollowLoading,
              onBack: () => Navigator.of(context).pop(),
              onEditProfile: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => CatProfileEditPage(
                      catHandle: widget.catHandle,
                      catProfile: _catProfile,
                    ),
                  ),
                );
              },
              onCareCertification: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) =>
                        CareSubmitPage(catHandle: widget.catHandle!),
                  ),
                );
              },
              onDonationSettings: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => DonationStatusPage(
                      catHandle: widget.catHandle,
                      catName: _catProfile?['cat_name'],
                    ),
                  ),
                );
              },
              onFollow: _followCat,
              onCancelRequest: _cancelFollowRequest,
              onUnfollow: _unfollowCat,
            ),
            SliverToBoxAdapter(
              child: CatProfileHeader(
                isLoading: _isProfileLoading,
                catProfile: _catProfile,
                isProfileCheckComplete: _isProfileCheckComplete,
                isOwnCat: _isOwnCat,
                canFollow: _canFollow,
                isFollowing: _isFollowing,
                isPendingRequest: _isPendingRequest,
                isFollowLoading: _isFollowLoading,
                followerCount: _followerCount,
                onFollow: _followCat,
                onDonate: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => DonationSettingsPage(
                        catHandle: widget.catHandle,
                        catName: _catProfile?['cat_name'],
                      ),
                    ),
                  );
                },
              ),
            ),
            SliverPersistentHeader(
              delegate: SliverTabBarDelegate(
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
            CatPostsList(
              posts: _posts,
              isLoading: _isLoading,
              onRefresh: _loadCatPosts,
              isOwnCat: _isOwnCat,
              onProfileTap: _refreshProfile,
            ),
            CatPhotosGrid(
              posts: _posts,
              isLoading: _isLoading,
              isOwnCat: _isOwnCat,
              onRefresh: _loadCatPosts,
            ),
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

  // UI 하위 구성 요소는 위젯 파일로 분리되었습니다.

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
