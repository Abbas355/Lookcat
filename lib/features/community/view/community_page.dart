import 'package:flutter/material.dart';
import '../models/community_category.dart';
import 'community_post_list_page.dart';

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
          tabs: const [
            Tab(text: '추천'),
            Tab(text: '전체'),
            Tab(text: '인기'),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.search, color: Colors.black),
            onPressed: () {},
          ),
          Padding(
            padding: const EdgeInsets.only(right: 16.0),
            child: CircleAvatar(
              radius: 15,
              backgroundColor: Colors.purple.shade100,
              child: const Text(
                '30',
                style: TextStyle(
                  color: Colors.purple,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _categories.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 5,
                childAspectRatio: 0.9,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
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
                        radius: 25,
                        backgroundColor: category.color,
                        child: Icon(category.icon, color: Colors.black54),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        category.title,
                        style: const TextStyle(fontSize: 12),
                      ),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: 20),
            _buildGuideBanner(),
            const SizedBox(height: 30),
            _buildPopularPostsSection(),
          ],
        ),
      ),
    );
  }

  Widget _buildGuideBanner() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          const Icon(Icons.book, color: Colors.blue),
          const SizedBox(width: 8),
          const Expanded(
            child: Text(
              '커뮤니티 이용 가이드 보기',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          const Icon(Icons.chevron_right, color: Colors.grey),
        ],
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
        Row(
          children: [
            _buildFilterChip('실시간', isSelected: true),
            const SizedBox(width: 8),
            _buildFilterChip('일간'),
            const SizedBox(width: 8),
            _buildFilterChip('주간'),
            const SizedBox(width: 8),
            _buildFilterChip('월간'),
          ],
        ),
        // Popular posts list can be added here
      ],
    );
  }

  Widget _buildFilterChip(String label, {bool isSelected = false}) {
    return Chip(
      label: Text(label),
      backgroundColor: isSelected ? Colors.black : Colors.grey[200],
      labelStyle: TextStyle(
        color: isSelected ? Colors.white : Colors.black,
        fontWeight: FontWeight.bold,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 8),
    );
  }
}
