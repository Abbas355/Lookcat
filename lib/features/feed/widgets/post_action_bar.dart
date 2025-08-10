import 'package:flutter/material.dart';
import '../models/post.dart';
import '../utils/post_format.dart';
import 'post_bottom_sheet.dart';

class PostActionBar extends StatelessWidget {
  final Post post;
  final Color? secondaryTextColor;
  final double iconSize;
  final double fontSize;
  final void Function(String) onComment;
  final void Function(String) onRetweet;
  final void Function(String) onLike;
  final VoidCallback onShare;

  const PostActionBar({
    super.key,
    required this.post,
    required this.secondaryTextColor,
    this.iconSize = 18.0,
    this.fontSize = 13.0,
    required this.onComment,
    required this.onRetweet,
    required this.onLike,
    required this.onShare,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _button(
          context: context,
          icon: Icons.chat_bubble_outline,
          label: PostFormat.count(post.comments),
          onTap: () => onComment(post.postID),
        ),
        GestureDetector(
          onTap: () async {
            await PostBottomSheet().openRepostSheet(
              context,
              post: post,
              onRepost: onRetweet,
            );
          },
          child: _button(
            context: context,
            icon: Icons.repeat,
            label: PostFormat.count(post.shares),
            color: post.isRetweeted
                ? const Color(0xFF87E419)
                : secondaryTextColor,
            onTap: () async {
              await PostBottomSheet().openRepostSheet(
                context,
                post: post,
                onRepost: onRetweet,
              );
            },
          ),
        ),
        _button(
          context: context,
          icon: post.isLiked ? Icons.favorite : Icons.favorite_border,
          label: PostFormat.count(post.likes),
          color: post.isLiked ? Colors.pink : secondaryTextColor,
          onTap: () => onLike(post.postID),
        ),
        _button(
          context: context,
          icon: Icons.ios_share_outlined,
          onTap: onShare,
        ),
      ],
    );
  }

  Widget _button({
    required BuildContext context,
    required IconData icon,
    String? label,
    Color? color,
    required VoidCallback onTap,
  }) {
    final effectiveColor = color ?? (secondaryTextColor ?? Colors.grey[600]);
    return GestureDetector(
      onTap: onTap,
      child: Row(
        children: [
          Icon(icon, color: effectiveColor, size: iconSize),
          if (label != null && label.isNotEmpty) ...[
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: effectiveColor,
                fontSize: fontSize,
                fontFamily: 'Roboto Mono',
              ),
            ),
          ],
        ],
      ),
    );
  }
}
