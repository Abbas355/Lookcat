import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:intl/intl.dart';
import '../models/comment.dart';
import '../models/post.dart' show MediaType;
import '../view/post_detail_page.dart';
import 'package:lookcat_flutter/features/profile/view/user_profile_page.dart';

class CommentCard extends StatefulWidget {
  final Comment comment;
  final Function(String) onLike;
  final Function(String) onReply;
  final Color? backgroundColor;
  final VoidCallback? onProfileTap;

  const CommentCard({
    super.key,
    required this.comment,
    required this.onLike,
    required this.onReply,
    this.backgroundColor,
    this.onProfileTap,
  });

  @override
  State<CommentCard> createState() => _CommentCardState();
}

class _CommentCardState extends State<CommentCard> {
  @override
  Widget build(BuildContext context) {
    final isDark =
        (widget.backgroundColor ?? Colors.white).computeLuminance() < 0.5;
    final textColor = isDark ? Colors.white : Colors.black;
    final secondaryTextColor = isDark ? Colors.grey[400] : Colors.grey[600];

    return Container(
      padding: EdgeInsets.only(
        left: widget.comment.isReply ? 52 : 16, // 답글인 경우 들여쓰기
        right: 16,
        top: 12,
        bottom: 12,
      ),
      decoration: BoxDecoration(
        color: widget.backgroundColor ?? Colors.white,
        border: Border(
          bottom: BorderSide(
            color: isDark ? Colors.grey[800]! : Colors.grey[200]!,
            width: 0.5,
          ),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 답글인 경우 연결 선 표시
          if (widget.comment.isReply) ...[
            Container(
              width: 2,
              height: 20,
              margin: const EdgeInsets.only(right: 8, top: 22),
              decoration: BoxDecoration(
                color: Colors.grey[400],
                borderRadius: BorderRadius.circular(1),
              ),
            ),
          ],
          GestureDetector(
            onTap: () => _handleProfileTap(context),
            child: CircleAvatar(
              radius: 18, // PostCard보다 작게
              backgroundImage: widget.comment.userAvatar.isNotEmpty
                  ? CachedNetworkImageProvider(widget.comment.userAvatar)
                  : null,
              backgroundColor: widget.comment.userAvatar.isEmpty
                  ? Colors.grey[300]
                  : null,
              child: widget.comment.userAvatar.isEmpty
                  ? Icon(Icons.person, color: Colors.grey[600], size: 18)
                  : null,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeader(context, textColor, secondaryTextColor),
                const SizedBox(height: 4),
                GestureDetector(
                  onTap: () => _navigateToCommentDetail(context),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.comment.content,
                        style: TextStyle(
                          fontSize: 14, // PostCard보다 약간 작게
                          height: 1.4,
                          fontFamily: 'Roboto Mono',
                          color: textColor,
                        ),
                      ),
                      if (widget.comment.media != null &&
                          widget.comment.media!.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        _buildMediaGrid(),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                _buildActionBar(context, secondaryTextColor),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _handleProfileTap(BuildContext context) {
    if (widget.onProfileTap != null) {
      widget.onProfileTap!();
      return;
    }
    _navigateToProfile(context);
  }

  void _navigateToProfile(BuildContext context) {
    if (ModalRoute.of(context)?.settings.name == '/profile') return;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) =>
            UserProfilePage(userHandle: widget.comment.userHandle),
        settings: const RouteSettings(name: '/profile'),
      ),
    );
  }

  void _navigateToCommentDetail(BuildContext context) {
    // 이미 포스트 상세 페이지에 있는 경우 이동하지 않음
    if (ModalRoute.of(context)?.settings.name == '/post-detail') return;

    // Comment를 Post로 변환해서 PostDetailPage에서 해당 댓글의 답글들을 보여줌
    final postFromComment = widget.comment.toPost();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => PostDetailPage(
          post: postFromComment,
          originalComment: widget.comment, // 원본 댓글 정보 전달
        ),
        settings: const RouteSettings(name: '/post-detail'),
      ),
    );
  }

  Widget _buildHeader(
    BuildContext context,
    Color textColor,
    Color? secondaryTextColor,
  ) {
    return GestureDetector(
      onTap: () => _handleProfileTap(context),
      child: Row(
        children: [
          Expanded(
            child: RichText(
              overflow: TextOverflow.ellipsis,
              text: TextSpan(
                style: DefaultTextStyle.of(context).style,
                children: [
                  TextSpan(
                    text: widget.comment.username,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: textColor,
                      fontFamily: 'Roboto Mono',
                    ),
                  ),
                  TextSpan(
                    text: ' ${widget.comment.userHandle}',
                    style: TextStyle(
                      fontSize: 14,
                      color: secondaryTextColor,
                      fontFamily: 'Roboto Mono',
                    ),
                  ),
                  TextSpan(
                    text: ' · ${widget.comment.timeAgo}',
                    style: TextStyle(
                      fontSize: 14,
                      color: secondaryTextColor,
                      fontFamily: 'Roboto Mono',
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          Icon(Icons.more_horiz, color: secondaryTextColor, size: 16),
        ],
      ),
    );
  }

  Widget _buildMediaGrid() {
    final mediaList = widget.comment.media!;

    if (mediaList.isEmpty) return const SizedBox.shrink();

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: mediaList.length == 1 ? 1 : 2,
        crossAxisSpacing: 4,
        mainAxisSpacing: 4,
        childAspectRatio: 1.5, // 댓글에서는 조금 더 넓게
      ),
      itemCount: mediaList.length > 2 ? 2 : mediaList.length, // 댓글에서는 최대 2개만
      itemBuilder: (context, index) {
        final media = mediaList[index];

        return ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Stack(
            children: [
              if (media.type == MediaType.image)
                media.url.isNotEmpty
                    ? CachedNetworkImage(
                        imageUrl: media.url,
                        fit: BoxFit.cover,
                        width: double.infinity,
                        height: double.infinity,
                        placeholder: (context, url) => Container(
                          color: Colors.grey[200],
                          child: const Center(
                            child: CircularProgressIndicator(
                              color: Color(0xFF87E419),
                            ),
                          ),
                        ),
                        errorWidget: (context, url, error) => Container(
                          color: Colors.grey[200],
                          child: const Center(
                            child: Icon(
                              Icons.error_outline,
                              color: Colors.grey,
                              size: 24,
                            ),
                          ),
                        ),
                      )
                    : Container(
                        width: double.infinity,
                        height: double.infinity,
                        color: Colors.grey[200],
                        child: const Center(
                          child: Icon(
                            Icons.error_outline,
                            color: Colors.grey,
                            size: 24,
                          ),
                        ),
                      )
              else
                Container(
                  width: double.infinity,
                  height: double.infinity,
                  color: Colors.black,
                  child: Stack(
                    children: [
                      if (media.thumbnailUrl != null &&
                          media.thumbnailUrl!.isNotEmpty)
                        CachedNetworkImage(
                          imageUrl: media.thumbnailUrl!,
                          fit: BoxFit.cover,
                          width: double.infinity,
                          height: double.infinity,
                          errorWidget: (context, url, error) => Container(
                            color: Colors.grey[200],
                            child: const Center(
                              child: Icon(
                                Icons.error_outline,
                                color: Colors.grey,
                                size: 24,
                              ),
                            ),
                          ),
                        ),
                      Center(
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: const BoxDecoration(
                            color: Colors.black54,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.play_arrow,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                      ),
                      if (media.duration != null)
                        Positioned(
                          bottom: 4,
                          right: 4,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black54,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              _formatDuration(media.duration!),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 9,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  String _formatDuration(int seconds) {
    final minutes = seconds ~/ 60;
    final remainingSeconds = seconds % 60;
    return '${minutes}:${remainingSeconds.toString().padLeft(2, '0')}';
  }

  Widget _buildActionBar(BuildContext context, Color? secondaryTextColor) {
    return Row(
      children: [
        _buildActionButton(
          context: context,
          icon: Icons.chat_bubble_outline,
          label: widget.comment.replies > 0
              ? _formatCount(widget.comment.replies)
              : null,
          onTap: () => widget.onReply(widget.comment.id),
          color: secondaryTextColor,
        ),
        const SizedBox(width: 24),
        _buildActionButton(
          context: context,
          icon: widget.comment.isLiked ? Icons.favorite : Icons.favorite_border,
          label: widget.comment.likes > 0
              ? _formatCount(widget.comment.likes)
              : null,
          color: widget.comment.isLiked ? Colors.pink : secondaryTextColor,
          onTap: () => widget.onLike(widget.comment.id),
        ),
        const Spacer(),
        _buildActionButton(
          context: context,
          icon: Icons.ios_share_outlined,
          onTap: () {},
          color: secondaryTextColor,
        ),
      ],
    );
  }

  String _formatCount(int count) {
    if (count <= 0) return '';
    if (count < 1000) return count.toString();
    return NumberFormat.compact().format(count);
  }

  Widget _buildActionButton({
    required BuildContext context,
    required IconData icon,
    String? label,
    Color? color,
    required VoidCallback onTap,
  }) {
    final effectiveColor = color ?? Colors.grey[600];
    return GestureDetector(
      onTap: onTap,
      child: Row(
        children: [
          Icon(icon, color: effectiveColor, size: 16), // PostCard보다 작게
          if (label != null && label.isNotEmpty) ...[
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                color: effectiveColor,
                fontSize: 12,
                fontFamily: 'Roboto Mono',
              ),
            ),
          ],
        ],
      ),
    );
  }
}
