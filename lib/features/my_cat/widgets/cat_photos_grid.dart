import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:lookcat_flutter/features/feed/models/post.dart';

class CatPhotosGrid extends StatelessWidget {
  final List<Post> posts;
  final bool isLoading;
  final bool isOwnCat;
  final Future<void> Function() onRefresh;

  const CatPhotosGrid({
    super.key,
    required this.posts,
    required this.isLoading,
    required this.isOwnCat,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFF87E419)),
      );
    }

    final postsWithPhotos = posts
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
              isOwnCat ? '첫 번째 사진을 업로드해보세요!' : '이 고양이의 사진이 아직 없습니다',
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
}
