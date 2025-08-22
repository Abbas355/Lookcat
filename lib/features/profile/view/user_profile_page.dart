import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../feed/models/post.dart';
import '../../feed/widgets/post_card.dart';
// import 'package:lookcat_flutter/features/home/widgets/bottom_navigation.dart';
import 'package:lookcat_flutter/services/graphql_service.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'user_profile_edit_page.dart';
// import 'package:lookcat_flutter/services/media_api_service.dart';
import 'follow_list_page.dart';
import 'package:lookcat_flutter/features/profile/view/donation_management_page.dart';
import 'user_donation_status_page.dart';
import 'donation_page.dart';
import 'achievement_record_page.dart';

class UserProfilePage extends StatefulWidget {
  final bool isEmbedded; // 다른 페이지에 임베드될 때 사용
  final String? userHandle; // 사용자 프로필일 때 사용
  final Function(double)? onScroll; // 스크롤 콜백 추가

  const UserProfilePage({
    super.key,
    this.isEmbedded = false,
    this.userHandle,
    this.onScroll,
  });

  @override
  State<UserProfilePage> createState() => _UserProfilePageState();
}

class _UserProfilePageState extends State<UserProfilePage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final List<Post> _posts = [];
  // double _lastScrollOffset = 0.0;
  final ScrollController _scrollController = ScrollController();
  final GraphQLService _graphQLService = GraphQLService();
  bool _isLoading = false;
  bool _isOwnProfile = false;
  bool _isProfileCheckComplete = false; // 프로필 확인 완료 플래그

  // 사용자 프로필 정보
  Map<String, dynamic>? _userProfile;
  bool _isProfileLoading = false;

  @override
  void initState() {
    super.initState();
    print('userHandle2: ${widget.userHandle}');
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
    // 프로필 확인, 게시물 로드, 프로필 정보 로드를 병렬로 실행
    await Future.wait([
      _checkIfOwnProfile(),
      _loadUserPosts(),
      _loadUserProfile(),
    ]);
  }

  // 사용자 프로필 정보 로드
  Future<void> _loadUserProfile() async {
    if (widget.userHandle == null || widget.userHandle!.isEmpty) {
      return;
    }

    setState(() {
      _isProfileLoading = true;
    });

    try {
      final userProfile = await _graphQLService.getUserProfile(
        userHandle: widget.userHandle!,
      );

      print('userProfile: $userProfile');
      // 이미지 핸들(hash) → signed URL 변환
      String? profileImgUrl;
      String? headerImgUrl;
      // final mediaService = MediaApiService();

      if (userProfile?['profileImg'] != null &&
          userProfile!['profileImg'].toString().isNotEmpty) {
        profileImgUrl = userProfile['profileImg'];
      }
      if (userProfile?['headerImg'] != null &&
          userProfile!['headerImg'].toString().isNotEmpty) {
        headerImgUrl = userProfile['headerImg'];
      }
      print('@@@@@@@@@@@@@@@profileImgUrl: $profileImgUrl');
      print('@@@@@@@@@@@@@@@headerImgUrl: $headerImgUrl');
      print(
        '@@@@@@@@@@@@@@@profileImgHandle: ${userProfile?['profileImgHandle']}',
      );
      print(
        '@@@@@@@@@@@@@@@headerImgHandle: ${userProfile?['headerImgHandle']}',
      );

      if (mounted) {
        setState(() {
          _userProfile = {
            ...?userProfile,
            'profileImg': profileImgUrl,
            'headerImg': headerImgUrl,
            'profileImgHandle': userProfile?['profileImgHandle'],
            'headerImgHandle': userProfile?['headerImgHandle'],
          };
          _isProfileLoading = false;
        });
      }
    } catch (e) {
      print('프로필 정보 로드 오류: $e');
      if (mounted) {
        setState(() {
          _isProfileLoading = false;
        });
        // 오류 발생 시 사용자에게 알림
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('프로필 정보를 불러오는데 실패했습니다: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _loadUserPosts() async {
    if (_isLoading) return;

    setState(() {
      _isLoading = true;
    });

    try {
      List<Post> posts;

      if (widget.userHandle != null && widget.userHandle != '') {
        // 모든 경우에 fetchUserPostsByUserId 사용
        // 백엔드에서 사용자 인증과 권한을 처리
        print('widget.userHandle: ${widget.userHandle}');
        posts = await _graphQLService.fetchUserPostsByUserId(
          userHandle: widget.userHandle!,
          count: 20,
        );
      } else {
        // userHandle이 없는 경우 빈 리스트
        print('widget.userHandle is null');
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
      print('게시물 로드 오류: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        // 오류 발생 시 사용자에게 알림
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('게시물을 불러오는데 실패했습니다: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _checkIfOwnProfile() async {
    try {
      // 서버에서 현재 사용자 정보를 가져와서 비교 (토큰 기반 검증)
      final currentUserHandle = await FlutterSecureStorage().read(
        key: 'userHandle',
      );
      print('currentUserHandle: $currentUserHandle');
      if (currentUserHandle != null && widget.userHandle != null) {
        final isOwn = currentUserHandle == widget.userHandle;
        print('isOwn: $isOwn');
        if (mounted) {
          setState(() {
            _isOwnProfile = isOwn;
            _isProfileCheckComplete = true;
          });
        }
      } else {
        // 사용자 정보를 가져올 수 없는 경우 보안상 false로 설정
        if (mounted) {
          setState(() {
            _isOwnProfile = false;
            _isProfileCheckComplete = true;
          });
        }
      }
    } catch (e) {
      print('현재 사용자 확인 오류: $e');
      // 오류 발생 시 보안상 false로 설정
      if (mounted) {
        setState(() {
          _isOwnProfile = false;
          _isProfileCheckComplete = true;
        });
      }
    }
  }

  // void _onScroll(double offset) {}

  @override
  Widget build(BuildContext context) {
    final body = NotificationListener<ScrollNotification>(
      onNotification: (ScrollNotification scrollInfo) {
        // _onScroll(scrollInfo.metrics.pixels);
        return false;
      },
      child: NestedScrollView(
        controller: _scrollController, // 스크롤 컨트롤러 추가
        headerSliverBuilder: (context, innerBoxIsScrolled) {
          return [
            SliverAppBar(
              backgroundColor: Colors.white,
              expandedHeight: 200.0,
              floating: false,
              pinned: true,
              elevation: 0,
              automaticallyImplyLeading:
                  !widget.isEmbedded, // 임베드된 경우 뒤로가기 버튼 숨김
              leading: widget.isEmbedded
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.arrow_back, color: Colors.black),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
              actions: [
                if (_isProfileCheckComplete && _isOwnProfile)
                  PopupMenuButton<String>(
                    icon: const Icon(Icons.settings, color: Colors.black),
                    onSelected: (value) async {
                      if (value == 'edit_profile') {
                        final result = await Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (context) => UserProfileEditPage(
                              initialProfile: _userProfile,
                            ),
                          ),
                        );
                        // 저장이 성공했으면 프로필 정보 다시 로드
                        if (result == true) {
                          await _loadUserProfile();
                        }
                      } else if (value == 'donation_management') {
                        // 모금 관리 페이지로 이동
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (context) => DonationManagementPage(
                              userHandle: widget.userHandle,
                              userName: _userProfile?['nickname'],
                            ),
                          ),
                        );
                      } else if (value == 'donation_status') {
                        // 모금 현황 페이지로 이동
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (context) => UserDonationStatusPage(
                              userHandle: widget.userHandle,
                              userName: _userProfile?['nickname'],
                            ),
                          ),
                        );
                      } else if (value == 'achievement_record') {
                        // 성과 기록 페이지로 이동
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (context) => AchievementRecordPage(
                              userHandle: widget.userHandle,
                            ),
                          ),
                        );
                      }
                    },
                    itemBuilder: (BuildContext context) {
                      return [
                        const PopupMenuItem<String>(
                          value: 'edit_profile',
                          child: Row(
                            children: [
                              Icon(Icons.edit, color: Colors.black),
                              SizedBox(width: 8),
                              Text('프로필 편집'),
                            ],
                          ),
                        ),
                        const PopupMenuItem<String>(
                          value: 'donation_management',
                          child: Row(
                            children: [
                              Icon(Icons.manage_accounts, color: Colors.blue),
                              SizedBox(width: 8),
                              Text('모금 관리'),
                            ],
                          ),
                        ),
                        const PopupMenuItem<String>(
                          value: 'donation_status',
                          child: Row(
                            children: [
                              Icon(Icons.analytics, color: Colors.orange),
                              SizedBox(width: 8),
                              Text('모금 현황'),
                            ],
                          ),
                        ),
                        const PopupMenuItem<String>(
                          value: 'achievement_record',
                          child: Row(
                            children: [
                              Icon(Icons.analytics, color: Colors.orange),
                              SizedBox(width: 8),
                              Text('성과 기록'),
                            ],
                          ),
                        ),
                      ];
                    },
                  )
                else if (_isProfileCheckComplete && !_isOwnProfile)
                  IconButton(
                    icon: const Icon(Icons.more_horiz, color: Colors.black),
                    onPressed: () {
                      // 신고 또는 기타 옵션
                    },
                  ),
              ],
              flexibleSpace: FlexibleSpaceBar(
                background: Stack(
                  clipBehavior: Clip.none,
                  fit: StackFit.expand,
                  children: [
                    // 배경 이미지
                    Positioned.fill(
                      child: _isProfileLoading
                          ? Container(
                              color: Colors.grey[200],
                              child: const Center(
                                child: CircularProgressIndicator(
                                  color: Color(0xFF87E419),
                                ),
                              ),
                            )
                          : CachedNetworkImage(
                              imageUrl:
                                  _userProfile?['headerImg'] ??
                                  'https://images.unsplash.com/photo-1548802673-380ab8ebc7b7?w=800&q=80',
                              fit: BoxFit.cover,
                              color: Colors.black.withOpacity(0.2),
                              colorBlendMode: BlendMode.darken,
                            ),
                    ),

                    // 아바타
                    Positioned(
                      left: 16,
                      bottom: 8,
                      child: _buildAvatarOverlay(),
                    ),

                    // 액션 버튼(메시지/후원/팔로우)
                    Positioned(
                      right: 16,
                      bottom: 16,
                      child: Row(
                        children: [
                          if (_isProfileCheckComplete && !_isOwnProfile) ...[
                            _buildIconButton(context, icon: Icons.mail_outline),
                            const SizedBox(width: 8),
                          ],
                          if (_isProfileCheckComplete && !_isOwnProfile) ...[
                            _buildChipButton(
                              context,
                              label: '모금',
                              color: const Color(0xFF87E419),
                              onTap: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (context) => DonationPage(
                                      userHandle: widget.userHandle,
                                      userName: _userProfile?['nickname'],
                                    ),
                                  ),
                                );
                              },
                            ),
                            const SizedBox(width: 8),
                            _buildChipButton(
                              context,
                              label: '팔로우',
                              color: const Color(0xFF87E419),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              // 헤더 하단에 아바타를 오버레이로 배치
              // bottom 오버레이는 사용하지 않음 (일부 기기에서 클리핑 이슈)
            ),
            SliverToBoxAdapter(child: _buildProfileHeader()),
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
                    Tab(text: 'Replies'),
                    Tab(text: 'Media'),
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
            _buildUserPosts(),
            _buildEmptyTab('Replies will be shown here'),
            _buildMediaGrid(),
          ],
        ),
      ),
    );

    if (widget.isEmbedded) {
      return body;
    } else {
      return Scaffold(backgroundColor: Colors.white, body: body);
    }
  }

  Widget _buildProfileHeader() {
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
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                height: 40,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(height: 16),
              _buildStatsAndHousing(),
              const SizedBox(height: 24),
              _buildRecentAchievements(),
              const SizedBox(height: 16),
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
            // 헤더에 이미 아바타/액션 버튼을 배치했으므로 본문 헤더에서는 중복 오버레이 제거
            const SizedBox(height: 8),
            const SizedBox(height: 12),
            // 이름/핸들/바이오는 아바타 오른쪽으로 시작
            Padding(
              padding: const EdgeInsets.only(left: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _userProfile?['nickname'] ?? '사용자',
                    style: const TextStyle(
                      color: Colors.black,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'Roboto Mono',
                    ),
                  ),
                  const SizedBox(height: 4),
                  if (_userProfile?['userId'] != null) ...[
                    Text(
                      '@${_userProfile!['userId']}',
                      style: TextStyle(
                        color: Colors.grey[600],
                        fontSize: 16,
                        fontFamily: 'Roboto Mono',
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],

                  Text(
                    _userProfile?['bio'] ?? '고양이와 함께하는 일상을 공유합니다.\nDM은 언제나 환영!',
                    style: TextStyle(
                      color: Colors.grey[600],
                      fontSize: 14,
                      fontFamily: 'Roboto Mono',
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _buildStatsAndHousing(),
            const SizedBox(height: 24),
            _buildRecentAchievements(),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  // 개인 정보 섹션은 현재 사용하지 않음(디자인 단순화)

  // Widget _buildInfoRow(String label, String value) {
  //   return Padding(
  //     padding: const EdgeInsets.only(bottom: 8.0),
  //     child: Row(
  //       children: [
  //         SizedBox(
  //           width: 80,
  //           child: Text(
  //             label,
  //             style: TextStyle(
  //               color: Colors.grey[600],
  //               fontSize: 14,
  //               fontFamily: 'Roboto Mono',
  //             ),
  //           ),
  //         ),
  //         Text(
  //           value,
  //           style: const TextStyle(
  //             color: Colors.black,
  //             fontSize: 14,
  //             fontFamily: 'Roboto Mono',
  //           ),
  //         ),
  //       ],
  //     ),
  //   );
  // }

  Widget _buildIconButton(BuildContext context, {required IconData icon}) {
    return Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: Colors.grey[400]!, width: 1),
      ),
      child: IconButton(
        icon: Icon(icon, color: Colors.black, size: 20),
        onPressed: () {},
        constraints: const BoxConstraints(),
        padding: const EdgeInsets.all(8),
        splashRadius: 20,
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

  Widget _buildStatsAndHousing() {
    return IntrinsicHeight(
      child: Row(
        children: [
          Expanded(
            flex: 4,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                GestureDetector(
                  onTap: () {
                    if (widget.userHandle != null &&
                        widget.userHandle!.isNotEmpty) {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => FollowListPage(
                            userHandle: widget.userHandle!,
                            initialTab: FollowTab.catFriends,
                          ),
                        ),
                      );
                    }
                  },
                  child: _buildStatItem(
                    '${_userProfile?['catFrends'] ?? 0}',
                    'Cat Frends',
                  ),
                ),
                const SizedBox(width: 20),
                GestureDetector(
                  onTap: () {
                    if (widget.userHandle != null &&
                        widget.userHandle!.isNotEmpty) {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => FollowListPage(
                            userHandle: widget.userHandle!,
                            initialTab: FollowTab.followers,
                          ),
                        ),
                      );
                    }
                  },
                  child: _buildStatItem(
                    '${_userProfile?['followers'] ?? 0}',
                    'Followers',
                  ),
                ),
                const SizedBox(width: 20),
                _buildStatItem('${_userProfile?['catLevel'] ?? 1}', 'CatLevel'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Widget _buildStatRow(String label, String value) {
  //   return Row(
  //     children: [
  //       SizedBox(
  //         width: 90,
  //         child: Text(
  //           label,
  //           style: TextStyle(
  //             color: Colors.grey[600],
  //             fontSize: 14,
  //             fontFamily: 'Roboto Mono',
  //           ),
  //         ),
  //       ),
  //       Text(
  //         value,
  //         style: const TextStyle(
  //           color: Colors.black,
  //           fontSize: 16,
  //           fontWeight: FontWeight.bold,
  //           fontFamily: 'Roboto Mono',
  //         ),
  //       ),
  //     ],
  //   );
  // }

  Widget _buildStatItem(String value, String label) {
    return Row(
      children: [
        Text(
          value,
          style: const TextStyle(
            color: Colors.black,
            fontSize: 16,
            fontWeight: FontWeight.bold,
            fontFamily: 'Roboto Mono',
          ),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            color: Colors.grey[600],
            fontSize: 14,
            fontFamily: 'Roboto Mono',
          ),
        ),
      ],
    );
  }

  Widget _buildRecentAchievements() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Recent Achievements',
              style: TextStyle(
                color: Colors.black,
                fontSize: 18,
                fontWeight: FontWeight.bold,
                fontFamily: 'Roboto Mono',
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        _buildAchievementItem('3 cats found'),
        _buildAchievementItem('5 cats pictures uploaded'),
        _buildAchievementItem('12-Day Clean Streak: No Tails Stepped!'),
      ],
    );
  }

  Widget _buildAchievementItem(String achievement) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Row(
        children: [
          Expanded(
            child: Text(
              achievement,
              style: TextStyle(
                color: Colors.grey[700],
                fontSize: 14,
                fontFamily: 'Roboto Mono',
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUserPosts() {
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
            Icon(Icons.post_add, size: 64, color: Colors.grey[400]),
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
              _isOwnProfile ? '첫 번째 게시물을 작성해보세요!' : '이 사용자는 아직 게시물을 작성하지 않았습니다',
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
      onRefresh: _loadUserPosts,
      color: const Color(0xFF87E419),
      child: ListView.builder(
        itemCount: _posts.length,
        padding: EdgeInsets.zero,
        itemBuilder: (context, index) {
          return PostCard(
            post: _posts[index],
            backgroundColor: Colors.white,
            onLike: (id) {},
            onComment: (id) => _handleComment(id),
            onRetweet: (id) {},
            onShare: (id) {},
            onCommentCountChanged: (postId, newCount) {
              // 다른 PostCard들도 같은 포스트면 업데이트
              _syncCommentCount(postId, newCount);
            },
            onProfileTap: () {
              // 내 프로필 페이지에서 프로필 클릭 시 새로고침
              _refreshProfile();
            },
          );
        },
      ),
    );
  }

  void _refreshProfile() {
    // 스크롤을 맨 위로 올리기
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOut,
      );
    }

    // 데이터 다시 로드
    _loadUserPosts();
    _loadUserProfile();
  }

  void _handleComment(String postId) {
    // 댓글 작성 페이지로 이동하거나 다이얼로그 표시
    print('댓글 작성: $postId');
    // TODO: 실제 댓글 작성 로직 구현
  }

  void _syncCommentCount(String postId, int newCount) {
    // 같은 포스트 ID를 가진 다른 PostCard들의 댓글 수도 동기화
    setState(() {
      for (var post in _posts) {
        if (post.postID == postId) {
          post.comments = newCount;
        }
      }
    });
  }

  Widget _buildEmptyTab(String message) {
    return Center(
      child: Text(
        message,
        style: TextStyle(color: Colors.grey[600], fontFamily: 'Roboto Mono'),
      ),
    );
  }

  // 미디어 탭: 이미지가 있는 포스트만 격자 스타일로 표시
  Widget _buildMediaGrid() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFF87E419)),
      );
    }
    // 이미지가 포함된 포스트만 필터링 → 이미지 목록으로 평탄화
    final List<String> imageUrls = _posts
        .where((p) => p.media != null)
        .expand((p) => p.media!)
        .where(
          (m) =>
              m.type == MediaType.image &&
              ((m.thumbnailUrl ?? m.url).isNotEmpty),
        )
        .map((m) => (m.thumbnailUrl ?? m.url).trim())
        .toList();
    if (imageUrls.isEmpty) {
      return _buildEmptyTab('아직 업로드한 미디어가 없습니다');
    }

    // 인스타그램 스타일: 3열 그리드, 정사각형 썸네일
    return GridView.builder(
      padding: const EdgeInsets.all(1),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 1,
        mainAxisSpacing: 1,
        childAspectRatio: 1,
      ),
      itemCount: imageUrls.length,
      itemBuilder: (context, index) {
        final url = imageUrls[index];
        return GestureDetector(
          onTap: () {
            // 추후: 전체보기 또는 상세로 이동하도록 확장 가능
          },
          child: CachedNetworkImage(
            imageUrl: Uri.encodeFull(url),
            fit: BoxFit.cover,
            placeholder: (context, url) => Container(color: Colors.grey[200]),
            errorWidget: (context, url, error) => Container(
              color: Colors.grey[200],
              child: const Icon(Icons.image_not_supported, color: Colors.grey),
            ),
          ),
        );
      },
    );
  }

  // 헤더 위에 오버레이되는 프로필 아바타 위젯
  Widget _buildAvatarOverlay() {
    final String? img = _userProfile?['profileImg'] as String?;
    return Container(
      width: 96,
      height: 96,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 3),
        boxShadow: const [
          BoxShadow(
            color: Color(0x33000000),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: ClipOval(
        child: img != null && img.isNotEmpty
            ? CachedNetworkImage(
                imageUrl: img,
                width: 96,
                height: 96,
                fit: BoxFit.cover,
              )
            : CachedNetworkImage(
                imageUrl:
                    'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=200&q=80',
                width: 96,
                height: 96,
                fit: BoxFit.cover,
              ),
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
