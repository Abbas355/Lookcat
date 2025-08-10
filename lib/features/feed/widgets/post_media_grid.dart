import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../models/post.dart';
import '../utils/post_format.dart';

class PostMediaGrid extends StatelessWidget {
  final List<PostMedia> mediaList;
  final bool isReply;
  const PostMediaGrid({
    super.key,
    required this.mediaList,
    required this.isReply,
  });

  @override
  Widget build(BuildContext context) {
    if (mediaList.isEmpty) return const SizedBox.shrink();
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: mediaList.length == 1 ? 1 : 2,
        crossAxisSpacing: 4,
        mainAxisSpacing: 4,
        childAspectRatio: isReply ? 1.5 : 1,
      ),
      itemCount: isReply && mediaList.length > 2 ? 2 : mediaList.length,
      itemBuilder: (context, index) {
        final media = mediaList[index];
        return ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: _buildMediaTile(media),
        );
      },
    );
  }

  Widget _buildMediaTile(PostMedia media) {
    if (media.type == MediaType.image) {
      return media.url.isNotEmpty
          ? CachedNetworkImage(
              imageUrl: media.url,
              fit: BoxFit.cover,
              width: double.infinity,
              height: double.infinity,
              placeholder: (context, url) => Container(
                color: Colors.grey[200],
                child: const Center(
                  child: CircularProgressIndicator(color: Color(0xFF87E419)),
                ),
              ),
              errorWidget: (context, url, error) => _errorTile(isImage: true),
            )
          : _errorTile(isImage: true);
    }
    return Container(
      width: double.infinity,
      height: double.infinity,
      color: Colors.black,
      child: Stack(
        children: [
          if (media.thumbnailUrl != null && media.thumbnailUrl!.isNotEmpty)
            CachedNetworkImage(
              imageUrl: media.thumbnailUrl!,
              fit: BoxFit.cover,
              width: double.infinity,
              height: double.infinity,
              errorWidget: (context, url, error) => _errorTile(isImage: false),
            ),
          Center(
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: const BoxDecoration(
                color: Colors.black54,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.play_arrow,
                color: Colors.white,
                size: 24,
              ),
            ),
          ),
          if (media.duration != null)
            Positioned(
              bottom: 8,
              right: 8,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  PostFormat.duration(media.duration!),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _errorTile({required bool isImage}) {
    return Container(
      width: double.infinity,
      height: double.infinity,
      color: Colors.grey[200],
      child: Center(
        child: Icon(
          Icons.error_outline,
          color: Colors.grey,
          size: isImage ? 32 : 24,
        ),
      ),
    );
  }
}
