import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../feed/models/post.dart';
import '../../feed/widgets/post_card.dart';
import 'package:lookcat_flutter/features/home/widgets/bottom_navigation.dart';

class UserProfilePage extends StatefulWidget {
  const UserProfilePage({super.key});

  @override
  State<UserProfilePage> createState() => _UserProfilePageState();
}

class _UserProfilePageState extends State<UserProfilePage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final List<Post> _posts = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadUserPosts();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _loadUserPosts() {
    setState(() {
      _posts.addAll([
        Post(
          id: '1',
          username: 'Human',
          userHandle: '@human_account',
          userAvatar:
              'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=200&q=80',
          content: '오늘의 고양이 관찰 일지 🐾',
          media: [
            PostMedia(
              url:
                  'https://images.unsplash.com/photo-1596854407944-bf87f6fdd49e?w=800&q=80',
              type: MediaType.image,
            ),
          ],
          likes: 120,
          comments: 15,
          shares: 8,
          views: 2200,
          timestamp: DateTime.now().subtract(const Duration(days: 1)),
          isLiked: true,
        ),
        Post(
          id: '2',
          username: 'Human',
          userHandle: '@human_account',
          userAvatar:
              'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=200&q=80',
          content: '창가에서 햇볕 쬐는 중 ☀️',
          media: [
            PostMedia(
              url:
                  'https://images.unsplash.com/photo-1543852786-1cf6624b9378?w=800&q=80',
              type: MediaType.image,
            ),
          ],
          likes: 250,
          comments: 23,
          shares: 12,
          views: 4500,
          timestamp: DateTime.now().subtract(const Duration(days: 3)),
          isLiked: false,
        ),
      ]);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1A1A1A),
      body: NestedScrollView(
        headerSliverBuilder: (context, innerBoxIsScrolled) {
          return [
            SliverAppBar(
              backgroundColor: const Color(0xFF1A1A1A),
              expandedHeight: 140.0,
              floating: false,
              pinned: true,
              elevation: 0,
              leading: IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () => Navigator.of(context).pop(),
              ),
              actions: [
                IconButton(
                  icon: const Icon(Icons.more_horiz),
                  onPressed: () {},
                ),
              ],
              flexibleSpace: FlexibleSpaceBar(
                background: CachedNetworkImage(
                  imageUrl:
                      'https://images.unsplash.com/photo-1548802673-380ab8ebc7b7?w=800&q=80',
                  fit: BoxFit.cover,
                  color: Colors.black.withOpacity(0.3),
                  colorBlendMode: BlendMode.darken,
                ),
              ),
            ),
            SliverToBoxAdapter(child: _buildProfileHeader()),
            SliverPersistentHeader(
              delegate: _SliverTabBarDelegate(
                TabBar(
                  controller: _tabController,
                  labelColor: const Color(0xFF87E419),
                  unselectedLabelColor: Colors.grey[400],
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
            _buildEmptyTab('Media will be shown here'),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileHeader() {
    return Transform.translate(
      offset: const Offset(0, -40),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                const CircleAvatar(
                  radius: 44,
                  backgroundColor: Color(0xFF1A1A1A),
                  child: CircleAvatar(
                    radius: 40,
                    backgroundImage: CachedNetworkImageProvider(
                      'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=200&q=80',
                    ),
                  ),
                ),
                Row(
                  children: [
                    _buildIconButton(context, icon: Icons.mail_outline),
                    const SizedBox(width: 8),
                    _buildChipButton(
                      context,
                      label: '후원',
                      color: const Color(0xFF87E419),
                    ),
                    const SizedBox(width: 8),
                    _buildChipButton(
                      context,
                      label: 'Nyan1',
                      color: const Color(0xFF87E419),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Text(
              'Human',
              style: TextStyle(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.bold,
                fontFamily: 'Roboto Mono',
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '고양이와 함께하는 일상을 공유합니다.\nDM은 언제나 환영!',
              style: TextStyle(
                color: Colors.grey[400],
                fontSize: 14,
                fontFamily: 'Roboto Mono',
                height: 1.4,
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

  Widget _buildIconButton(BuildContext context, {required IconData icon}) {
    return Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: Colors.grey[600]!, width: 1),
      ),
      child: IconButton(
        icon: Icon(icon, color: Colors.white, size: 20),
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
  }) {
    return ActionChip(
      label: Text(label),
      onPressed: () {},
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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _buildStatRow('Cat Frends', '45'),
                const SizedBox(height: 8),
                _buildStatRow('Followers', '200'),
                const SizedBox(height: 8),
                _buildStatRow('Cat Level', '1'),
              ],
            ),
          ),
          VerticalDivider(
            color: Colors.grey[800],
            thickness: 1,
            width: 32,
            indent: 8,
            endIndent: 8,
          ),
          Expanded(
            flex: 5,
            child: AspectRatio(
              aspectRatio: 1.0,
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  image: const DecorationImage(
                    image: CachedNetworkImageProvider(
                      'https://i.pinimg.com/originals/7c/d2/33/7cd233a3a2d217988229a8f4c9a17112.gif',
                    ),
                    fit: BoxFit.cover,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatRow(String label, String value) {
    return Row(
      children: [
        SizedBox(
          width: 90,
          child: Text(
            label,
            style: TextStyle(
              color: Colors.grey[400],
              fontSize: 14,
              fontFamily: 'Roboto Mono',
            ),
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.bold,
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
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
                fontFamily: 'Roboto Mono',
              ),
            ),
            OutlinedButton(
              onPressed: () {},
              child: const Text('Details'),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white,
                side: BorderSide(color: Colors.grey[600]!),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                minimumSize: const Size(50, 10),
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
                color: Colors.grey[300],
                fontSize: 14,
                fontFamily: 'Roboto Mono',
              ),
            ),
          ),
          Icon(Icons.chevron_right, color: Colors.grey[600], size: 20),
        ],
      ),
    );
  }

  Widget _buildUserPosts() {
    return ListView.builder(
      itemCount: _posts.length,
      padding: EdgeInsets.zero,
      itemBuilder: (context, index) {
        return PostCard(
          post: _posts[index],
          backgroundColor: const Color(0xFF1A1A1A),
          onLike: (id) {},
          onComment: (id) {},
          onRetweet: (id) {},
          onShare: (id) {},
        );
      },
    );
  }

  Widget _buildEmptyTab(String message) {
    return Center(
      child: Text(
        message,
        style: TextStyle(color: Colors.grey[400], fontFamily: 'Roboto Mono'),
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
    return Container(color: const Color(0xFF1A1A1A), child: _tabBar);
  }

  @override
  bool shouldRebuild(_SliverTabBarDelegate oldDelegate) {
    return false;
  }
}
