import 'package:flutter/material.dart';
import '../models/community_post.dart';
import 'community_post_detail_page.dart';

class CommunityPostListPage extends StatefulWidget {
  final String category;
  const CommunityPostListPage({super.key, required this.category});

  @override
  State<CommunityPostListPage> createState() => _CommunityPostListPageState();
}

class _CommunityPostListPageState extends State<CommunityPostListPage> {
  final List<CommunityPost> _posts = [
    CommunityPost(
        category: '다이어트',
        author: '10대 익명',
        timeAgo: '17분 전',
        title: '요요..😒',
        content: '아니 1년동안 30kg 요요가 올 수 있는거양???..',
        sympathyCount: 12,
        commentCount: 1,
        unknownCount: 4),
    CommunityPost(
        category: '다이어트',
        author: '20대 익명',
        timeAgo: '21분 전',
        title: '디저트 참는 방법..',
        content: '진짜 너무 힘드네요',
        sympathyCount: 9,
        commentCount: 4,
        unknownCount: 1),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(widget.category,
            style: const TextStyle(
                color: Colors.black, fontWeight: FontWeight.bold)),
        centerTitle: true,
      ),
      body: ListView(
        children: [
          _buildFilterChips(),
          _buildNoticeBanner(),
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _posts.length,
            itemBuilder: (context, index) {
              return _buildPostListItem(context, _posts[index]);
            },
            separatorBuilder: (context, index) => const Divider(height: 1),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChips() {
    // This can be a horizontal ListView
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 16.0),
      child: Wrap(
        spacing: 8.0,
        runSpacing: 4.0,
        children: [
          _buildPostFilterChip('✨ 모든주제', isSelected: false),
          _buildPostFilterChip('🥗 다이어트', isSelected: true),
          _buildPostFilterChip('🙌 성공후기', isSelected: false),
        ],
      ),
    );
  }

  Widget _buildPostFilterChip(String label, {bool isSelected = false}) {
    return Chip(
      label: Text(label),
      backgroundColor: isSelected ? Colors.black : Colors.grey[100],
      labelStyle: TextStyle(
          color: isSelected ? Colors.white : Colors.black, fontSize: 13),
      side: BorderSide(color: Colors.grey[300]!),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    );
  }

  Widget _buildNoticeBanner() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.blue.shade50,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          const Icon(Icons.campaign, color: Colors.blue),
          const SizedBox(width: 12),
          const Expanded(
            child: Text(
              "봄맞이 '마이룸 꾸미기 콘테스트' 결과 발...",
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Text('2025.03.20',
              style: TextStyle(color: Colors.grey[600], fontSize: 12)),
        ],
      ),
    );
  }

  Widget _buildPostListItem(BuildContext context, CommunityPost post) {
    return InkWell(
      onTap: () {
        Navigator.of(context).push(MaterialPageRoute(
          builder: (_) => CommunityPostDetailPage(post: post),
        ));
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${post.category} ・ ${post.author} ・ ${post.timeAgo}',
                style: TextStyle(color: Colors.grey[600], fontSize: 12)),
            const SizedBox(height: 8),
            Text(post.title,
                style:
                    const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.face_3, size: 16, color: Colors.blue),
                const SizedBox(width: 4),
                Text('${post.unknownCount}', style: const TextStyle(fontSize: 12)),
                const SizedBox(width: 12),
                const Icon(Icons.mood, size: 16, color: Colors.orange),
                const SizedBox(width: 4),
                Text('${post.sympathyCount}', style: const TextStyle(fontSize: 12)),
                const SizedBox(width: 12),
                const Icon(Icons.chat_bubble_outline,
                    size: 16, color: Colors.blue),
                const SizedBox(width: 4),
                Text('${post.commentCount}', style: const TextStyle(fontSize: 12)),
              ],
            )
          ],
        ),
      ),
    );
  }
} 