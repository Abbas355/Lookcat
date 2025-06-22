import 'package:flutter/material.dart';
import '../models/community_post.dart';
import '../models/community_comment.dart';

class CommunityPostDetailPage extends StatefulWidget {
  final CommunityPost post;
  const CommunityPostDetailPage({super.key, required this.post});

  @override
  State<CommunityPostDetailPage> createState() =>
      _CommunityPostDetailPageState();
}

class _CommunityPostDetailPageState extends State<CommunityPostDetailPage> {
  final List<CommunityComment> _comments = [
    CommunityComment(
        author: '20대 익명', content: '웅 난 두달만에 15키로 쪘는걸?', date: '25.06.22')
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
        title: Text(widget.post.category,
            style: const TextStyle(
                color: Colors.black, fontWeight: FontWeight.bold)),
        centerTitle: true,
        actions: [
          IconButton(
              icon: const Icon(Icons.bookmark_border, color: Colors.black),
              onPressed: () {})
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16.0),
              children: [
                _buildPostContent(),
                const SizedBox(height: 24),
                _buildReactionPrompt(),
                const SizedBox(height: 16),
                _buildReactionGrid(),
                const SizedBox(height: 24),
                _buildAdBanner(),
                const SizedBox(height: 24),
                _buildCommentSection(),
              ],
            ),
          ),
          _buildCommentInputField(),
        ],
      ),
    );
  }

  Widget _buildPostContent() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(widget.post.title,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        const SizedBox(height: 16),
        Row(
          children: [
            const CircleAvatar(radius: 20, backgroundColor: Colors.greenAccent),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(widget.post.author,
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                Text(
                  widget.post.timeAgo,
                  style: TextStyle(color: Colors.grey[600], fontSize: 12),
                )
              ],
            ),
            const Spacer(),
            const Icon(Icons.more_horiz, color: Colors.grey),
          ],
        ),
        const SizedBox(height: 24),
        Text(widget.post.content, style: const TextStyle(fontSize: 16, height: 1.5)),
      ],
    );
  }

  Widget _buildReactionPrompt() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: BorderRadius.circular(8),
      ),
      child: const Center(
        child: Text('이 글 어땠나요?',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
      ),
    );
  }

  Widget _buildReactionGrid() {
    final reactions = [
      'ㅋㅋㅋ', '대박', '화이팅!', '멋져', 'ㅇㅈ', '공감해', 'ㅠㅠ', '설레', '글쎄', '킹받음'
    ];
    final emojis = ['😂', '😲', '🙏', '✨', '👍', '💚', '😢', '😍', '🤔', '😡'];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: reactions.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 5,
        childAspectRatio: 1.2,
      ),
      itemBuilder: (context, index) {
        return Column(
          children: [
            Text(emojis[index], style: const TextStyle(fontSize: 24)),
            const SizedBox(height: 4),
            Text(reactions[index], style: const TextStyle(fontSize: 12)),
          ],
        );
      },
    );
  }

  Widget _buildAdBanner() {
    return Container(
      height: 70,
      decoration: BoxDecoration(
        color: Colors.yellow,
        borderRadius: BorderRadius.circular(8),
      ),
      child: const Center(child: Text('AD BANNER')),
    );
  }

  Widget _buildCommentSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('댓글 ${_comments.length}',
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        const SizedBox(height: 16),
        ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: _comments.length,
          itemBuilder: (context, index) =>
              _buildCommentItem(_comments[index]),
          separatorBuilder: (context, index) => const SizedBox(height: 16),
        )
      ],
    );
  }

  Widget _buildCommentItem(CommunityComment comment) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const CircleAvatar(radius: 18, backgroundColor: Colors.pinkAccent),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(comment.author,
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  const Spacer(),
                  Text(comment.date,
                      style: TextStyle(color: Colors.grey[500], fontSize: 12)),
                  const SizedBox(width: 4),
                  const Icon(Icons.more_horiz, color: Colors.grey, size: 18),
                ],
              ),
              const SizedBox(height: 4),
              Text(comment.content),
              const SizedBox(height: 8),
              Row(children: [
                const Icon(Icons.favorite_border, size: 16, color: Colors.grey),
                const SizedBox(width: 4),
                Text('대댓글 달기',
                    style: TextStyle(color: Colors.grey[600], fontSize: 12))
              ])
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCommentInputField() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 12.0),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Colors.grey[200]!)),
      ),
      child: Row(
        children: [
          IconButton(
              icon: const Icon(Icons.image_outlined, color: Colors.grey),
              onPressed: () {}),
          Expanded(
            child: TextField(
              decoration: InputDecoration(
                hintText: '댓글을 입력해 주세요',
                filled: true,
                fillColor: Colors.grey[100],
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(20),
                    borderSide: BorderSide.none),
              ),
            ),
          ),
          IconButton(
              icon: const Icon(Icons.arrow_upward, color: Colors.grey),
              onPressed: () {}),
        ],
      ),
    );
  }
} 