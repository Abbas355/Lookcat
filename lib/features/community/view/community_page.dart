import 'package:flutter/material.dart';
import '../models/community_category.dart';
import 'package:lookcat_flutter/services/graphql_service.dart';
import 'community_post_list_page.dart';
import 'package:lookcat_flutter/features/community/view/_simple_post_list_screen.dart';
import 'community_all_posts_page.dart';
import 'community_popular_page.dart';
import 'community_guide_page.dart';
import 'community_search_page.dart';
import 'community_post_detail_page.dart';
import 'package:graphql_flutter/graphql_flutter.dart';
import '../../../services/community_service.dart';
import '../models/community_post.dart';

class CommunityPage extends StatefulWidget {
  const CommunityPage({super.key});

  @override
  State<CommunityPage> createState() => _CommunityPageState();
}

class _CommunityPageState extends State<CommunityPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  final List<CommunityCategory> _categories = [
    CommunityCategory(
      id: 1,
      title: '냥이 자랑',
      icon: Icons.pets,
      color: Colors.orange.shade100,
    ),
    CommunityCategory(
      id: 2,
      title: '건강',
      icon: Icons.healing,
      color: Colors.red.shade100,
    ),
    CommunityCategory(
      id: 3,
      title: '제품 리뷰',
      icon: Icons.reviews,
      color: Colors.blue.shade100,
    ),
    CommunityCategory(
      id: 4,
      title: '자유',
      icon: Icons.chat_bubble_outline,
      color: Colors.green.shade100,
    ),
    CommunityCategory(
      id: 5,
      title: '스페셜',
      icon: Icons.star,
      color: Colors.purple.shade100,
    ),
    CommunityCategory(
      id: 6,
      title: '궁금해용',
      icon: Icons.question_answer,
      color: Colors.yellow.shade100,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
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
        backgroundColor: Colors.white,
        elevation: 0,
        title: TabBar(
          controller: _tabController,
          isScrollable: true,
          labelColor: Colors.black,
          unselectedLabelColor: Colors.grey[400],
          indicatorColor: Colors.black,
          indicatorSize: TabBarIndicatorSize.label,
          labelStyle: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
          unselectedLabelStyle: const TextStyle(fontSize: 18),
          onTap: (_) {},
          tabs: const [
            Tab(text: '추천'),
            Tab(text: '전체'),
            Tab(text: '인기'),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.search, color: Colors.black),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const CommunitySearchPage()),
              );
            },
          ),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: GestureDetector(
              onTapDown: (d) async {
                final selected = await showMenu<String>(
                  context: context,
                  position: RelativeRect.fromLTRB(
                    d.globalPosition.dx,
                    d.globalPosition.dy,
                    0,
                    0,
                  ),
                  items: const [
                    PopupMenuItem(value: 'my', child: Text('내가 쓴 글 보기')),
                    PopupMenuItem(value: 'bookmark', child: Text('북마크')),
                  ],
                );
                if (!context.mounted) return;
                if (selected == 'my') {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const SimplePostListScreen(kind: 'my'),
                    ),
                  );
                } else if (selected == 'bookmark') {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) =>
                          const SimplePostListScreen(kind: 'bookmark'),
                    ),
                  );
                }
              },
              child: FutureBuilder<String?>(
                future: GraphQLService().getCurrentUserProfileImgUrl(),
                builder: (context, snapshot) {
                  final url = snapshot.data;
                  if (url != null && url.isNotEmpty) {
                    return CircleAvatar(
                      radius: 16,
                      backgroundImage: NetworkImage(url),
                    );
                  }
                  return const CircleAvatar(
                    radius: 16,
                    child: Icon(Icons.person, size: 18),
                  );
                },
              ),
            ),
          ),
        ],
      ),
      body: TabBarView(
        controller: _tabController,
        physics: const NeverScrollableScrollPhysics(),
        children: [
          // 추천 탭 (기존 홈 구성)
          SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _categories.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 5, // 두 줄 확보
                    childAspectRatio: 0.86,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 8,
                  ),
                  itemBuilder: (context, index) {
                    final category = _categories[index];
                    return GestureDetector(
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => CommunityPostListPage(
                              category: category.title,
                              categoryId: category.id,
                            ),
                          ),
                        );
                      },
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          CircleAvatar(
                            radius: 24,
                            backgroundColor: category.color,
                            child: Icon(category.icon, color: Colors.black54),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            category.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12),
                          ),
                        ],
                      ),
                    );
                  },
                ),

                _buildGuideBanner(),
                const SizedBox(height: 16),
                _buildPopularPostsSection(),
              ],
            ),
          ),
          // 전체 탭
          const CommunityAllPostsPage(),
          // 인기 탭
          const CommunityPopularPage(),
        ],
      ),
    );
  }

  Widget _buildGuideBanner() {
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: () {
        Navigator.of(
          context,
        ).push(MaterialPageRoute(builder: (_) => const CommunityGuidePage()));
      },
      child: Container(
        margin: const EdgeInsets.only(top: 8),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: Colors.grey[100],
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: const [
            Icon(Icons.book, color: Colors.blue),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                '커뮤니티 이용 가이드 보기',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            Icon(Icons.chevron_right, color: Colors.grey),
          ],
        ),
      ),
    );
  }

  Widget _buildPopularPostsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          '🏆 인기글만 모았어',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 16),
        _PopularPostStrip(),
      ],
    );
  }

  // (사용 안 함) 이전 칩 빌더 제거됨
}

class _PopularPostStrip extends StatefulWidget {
  @override
  State<_PopularPostStrip> createState() => _PopularPostStripState();
}

class _PopularPostStripState extends State<_PopularPostStrip> {
  String _timeRange = 'realtime';
  final List<CommunityPost> _posts = [];
  bool _loading = true;
  bool _hasNext = true;
  int _offset = 0;
  final int _pageSize = 10;

  late CommunityService _communityService;
  final ScrollController _controller = ScrollController();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _communityService = CommunityService(GraphQLProvider.of(context).value);
    _fetch(reset: true);
    _controller.addListener(_onScroll);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_hasNext || _loading) return;
    if (_controller.position.pixels >=
        _controller.position.maxScrollExtent - 200) {
      _fetch();
    }
  }

  Future<void> _fetch({bool reset = false}) async {
    if (reset) {
      setState(() {
        _loading = true;
        _hasNext = true;
        _offset = 0;
        _posts.clear();
      });
    } else {
      setState(() => _loading = true);
    }
    try {
      final res = await _communityService.getPostsPaged(
        limit: _pageSize,
        offset: _offset,
        sortBy: 'popular',
        timeRange: _timeRange,
        forceRefresh: reset,
      );
      setState(() {
        _posts.addAll(res.posts);
        _offset += _pageSize;
        _hasNext = res.hasNextPage;
        _loading = false;
      });
    } catch (_) {
      setState(() => _loading = false);
    }
  }

  Widget _chip(String label, String value) {
    final selected = _timeRange == value;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) {
          setState(() => _timeRange = value);
          _fetch(reset: true);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            _chip('실시간', 'realtime'),
            _chip('일간', 'daily'),
            _chip('주간', 'weekly'),
            _chip('월간', 'monthly'),
          ],
        ),
        const SizedBox(height: 12),
        if (_loading)
          const SizedBox(
            height: 80,
            child: Center(child: CircularProgressIndicator()),
          )
        else if (_posts.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Text('인기글이 없어요'),
          )
        else
          ListView.separated(
            controller: _controller,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _posts.length + 1,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              if (index == _posts.length) {
                return _hasNext
                    ? const Padding(
                        padding: EdgeInsets.symmetric(vertical: 12),
                        child: Center(child: CircularProgressIndicator()),
                      )
                    : const SizedBox.shrink();
              }
              final p = _posts[index];
              return InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => CommunityPostDetailPage(post: p),
                    ),
                  );
                },
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.05),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        p.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Icon(
                            Icons.favorite_border,
                            size: 14,
                            color: Colors.red[400],
                          ),
                          const SizedBox(width: 4),
                          Text('${p.sympathyCount ?? 0}'),
                          const SizedBox(width: 12),
                          Icon(
                            Icons.chat_bubble_outline,
                            size: 14,
                            color: Colors.blue[400],
                          ),
                          const SizedBox(width: 4),
                          Text('${p.commentCount ?? 0}'),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
      ],
    );
  }
}
