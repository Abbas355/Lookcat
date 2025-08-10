import 'package:flutter/material.dart';
import 'package:lookcat_flutter/services/graphql_service.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:lookcat_flutter/features/my_cat/view/cat_profile_page.dart';

enum FollowTab { catFriends, followers }

class FollowListPage extends StatefulWidget {
  final String userHandle;
  final FollowTab initialTab;

  const FollowListPage({
    super.key,
    required this.userHandle,
    this.initialTab = FollowTab.catFriends,
  });

  @override
  State<FollowListPage> createState() => _FollowListPageState();
}

class _FollowListPageState extends State<FollowListPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final GraphQLService _graphQL = GraphQLService();

  bool _isLoadingFollowing = true;
  bool _isLoadingFollowers = true;
  List<Map<String, dynamic>> _followingCats = [];
  List<Map<String, dynamic>> _followers = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 2,
      vsync: this,
      initialIndex: widget.initialTab == FollowTab.catFriends ? 0 : 1,
    );
    _loadData();
  }

  Future<void> _loadData() async {
    // Following: 기존에 있는 고양이 친구 목록 API를 임시 사용
    try {
      final cats = await _graphQL.getCatUsersByUserHandle(
        userHandle: widget.userHandle,
      );
      if (mounted) {
        setState(() {
          _followingCats = cats;
          _isLoadingFollowing = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoadingFollowing = false);
    }

    // Followers: 서버 스키마에 리스트가 없어 우선 빈 상태로 처리
    if (mounted) setState(() => _isLoadingFollowers = false);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('관계', style: TextStyle(fontFamily: 'Roboto Mono')),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: const Color(0xFF87E419),
          labelColor: const Color(0xFF87E419),
          unselectedLabelColor: Colors.grey[600],
          labelStyle: const TextStyle(
            fontWeight: FontWeight.bold,
            fontFamily: 'Roboto Mono',
          ),
          unselectedLabelStyle: const TextStyle(fontFamily: 'Roboto Mono'),
          tabs: const [
            Tab(text: 'Cat Frends'),
            Tab(text: 'Followers'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [_buildCatFriendsTab(), _buildFollowersTab()],
      ),
    );
  }

  Widget _buildCatFriendsTab() {
    if (_isLoadingFollowing) {
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFF87E419)),
      );
    }
    if (_followingCats.isEmpty) {
      return _buildEmpty('아직 Cat Frends가 없습니다.');
    }
    return ListView.separated(
      itemCount: _followingCats.length,
      separatorBuilder: (_, __) => Divider(color: Colors.grey[200], height: 1),
      itemBuilder: (context, index) {
        final item = _followingCats[index];
        final name = item['cat_name'] ?? '고양이';
        final img = item['profile_img'] as String?;
        final handle = item['cat_handle'] as String?;
        final owner = item['user_handle'] as String?;
        return ListTile(
          leading: CircleAvatar(
            backgroundImage: (img != null && img.isNotEmpty)
                ? CachedNetworkImageProvider(img)
                : null,
            backgroundColor: img == null || img.isEmpty
                ? Colors.grey[300]
                : null,
            child: (img == null || img.isEmpty)
                ? const Icon(Icons.pets, color: Colors.grey)
                : null,
          ),
          title: Text(name, style: const TextStyle(fontFamily: 'Roboto Mono')),
          subtitle: handle != null
              ? Text('@$handle', style: TextStyle(color: Colors.grey[600]))
              : null,
          onTap: handle == null
              ? null
              : () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) =>
                          CatProfilePage(catHandle: handle, userHandle: owner),
                    ),
                  );
                },
        );
      },
    );
  }

  Widget _buildFollowersTab() {
    if (_isLoadingFollowers) {
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFF87E419)),
      );
    }
    // TODO: 서버 API 준비되면 실제 목록으로 교체
    return _buildEmpty('팔로워 목록은 준비 중입니다.');
  }

  Widget _buildEmpty(String text) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.group_outlined, color: Color(0xFF87E419), size: 48),
          const SizedBox(height: 12),
          Text(
            text,
            style: TextStyle(
              color: Colors.grey[600],
              fontFamily: 'Roboto Mono',
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
