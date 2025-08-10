import 'package:flutter/material.dart';
import 'package:lookcat_flutter/features/feed/models/post.dart';
import 'package:lookcat_flutter/features/feed/widgets/post_card.dart';

class CatPostsList extends StatelessWidget {
  final List<Post> posts;
  final bool isLoading;
  final Future<void> Function() onRefresh;
  final VoidCallback? onProfileTap;
  final bool isOwnCat;

  const CatPostsList({
    super.key,
    required this.posts,
    required this.isLoading,
    required this.onRefresh,
    required this.isOwnCat,
    this.onProfileTap,
  });

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFF87E419)),
      );
    }

    if (posts.isEmpty) {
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
              isOwnCat ? '첫 번째 게시물을 작성해보세요!' : '이 고양이의 게시물이 아직 없습니다',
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
      onRefresh: onRefresh,
      color: const Color(0xFF87E419),
      child: ListView.builder(
        itemCount: posts.length,
        padding: EdgeInsets.zero,
        itemBuilder: (context, index) {
          return PostCard(
            post: posts[index],
            backgroundColor: Colors.white,
            onLike: (id) {},
            onComment: (id) {},
            onRetweet: (id) {},
            onShare: (id) {},
            onProfileTap: () => onProfileTap?.call(),
          );
        },
      ),
    );
  }
}
