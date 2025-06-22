import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:intl/intl.dart';
import '../models/post.dart';
import 'package:lookcat_flutter/features/profile/view/user_profile_page.dart';

class PostCard extends StatelessWidget {
  final Post post;
  final Function(String) onLike;
  final Function(String) onComment;
  final Function(String) onRetweet;
  final Function(String) onShare;
  final Color? backgroundColor;

  const PostCard({
    super.key,
    required this.post,
    required this.onLike,
    required this.onComment,
    required this.onRetweet,
    required this.onShare,
    this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = (backgroundColor ?? Colors.white).computeLuminance() < 0.5;
    final textColor = isDark ? Colors.white : Colors.black;
    final secondaryTextColor = isDark ? Colors.grey[400] : Colors.grey[600];

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: backgroundColor ?? Colors.white,
        border: Border(
          bottom: BorderSide(
            color: isDark ? Colors.grey[800]! : Colors.grey[200]!,
            width: 0.8,
          ),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            onTap: () => _navigateToProfile(context),
            child: CircleAvatar(
              radius: 22,
              backgroundImage: CachedNetworkImageProvider(post.userAvatar),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeader(context, textColor, secondaryTextColor),
                const SizedBox(height: 4),
                Text(
                  post.content,
                  style: TextStyle(
                    fontSize: 15,
                    height: 1.4,
                    fontFamily: 'Roboto Mono',
                    color: textColor,
                  ),
                ),
                if (post.imageUrl != null) ...[
                  const SizedBox(height: 12),
                  _buildImage(),
                ],
                const SizedBox(height: 12),
                _buildActionBar(context, secondaryTextColor),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _navigateToProfile(BuildContext context) {
    // To avoid navigating to the same page again.
    if (ModalRoute.of(context)?.settings.name == '/profile') return;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => const UserProfilePage(),
        settings: const RouteSettings(name: '/profile'),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, Color textColor, Color? secondaryTextColor) {
    return GestureDetector(
      onTap: () => _navigateToProfile(context),
      child: Row(
        children: [
          Expanded(
            child: RichText(
              overflow: TextOverflow.ellipsis,
              text: TextSpan(
                style: DefaultTextStyle.of(context).style,
                children: [
                  TextSpan(
                    text: post.username,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      color: textColor,
                      fontFamily: 'Roboto Mono',
                    ),
                  ),
                  TextSpan(
                    text: ' ${post.userHandle}',
                    style: TextStyle(
                      fontSize: 15,
                      color: secondaryTextColor,
                      fontFamily: 'Roboto Mono',
                    ),
                  ),
                  TextSpan(
                    text: ' · ${post.timeAgo}',
                    style: TextStyle(
                      fontSize: 15,
                      color: secondaryTextColor,
                      fontFamily: 'Roboto Mono',
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          Icon(Icons.more_horiz, color: secondaryTextColor),
        ],
      ),
    );
  }

  Widget _buildImage() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: CachedNetworkImage(
        imageUrl: post.imageUrl!,
        fit: BoxFit.cover,
        width: double.infinity,
        placeholder: (context, url) => Container(
          height: 200,
          color: Colors.grey[200],
          child: const Center(
            child: CircularProgressIndicator(
              color: Color(0xFF87E419),
            ),
          ),
        ),
        errorWidget: (context, url, error) => Container(
          height: 200,
          color: Colors.grey[200],
          child: const Icon(Icons.error),
        ),
      ),
    );
  }

  Widget _buildActionBar(BuildContext context, Color? secondaryTextColor) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _buildActionButton(
          context: context,
          icon: Icons.chat_bubble_outline,
          label: _formatCount(post.comments),
          onTap: () => onComment(post.id),
          color: secondaryTextColor,
        ),
        _buildActionButton(
          context: context,
          icon: Icons.repeat,
          label: _formatCount(post.shares),
          onTap: () => onRetweet(post.id),
          color: secondaryTextColor,
        ),
        _buildActionButton(
          context: context,
          icon: post.isLiked ? Icons.favorite : Icons.favorite_border,
          label: _formatCount(post.likes),
          color: post.isLiked ? Colors.pink : secondaryTextColor,
          onTap: () => onLike(post.id),
        ),
        _buildActionButton(
          context: context,
          icon: Icons.bar_chart,
          label: _formatCount(post.views),
          onTap: () {},
          color: secondaryTextColor,
        ),
        _buildActionButton(
          context: context,
          icon: Icons.ios_share_outlined,
          onTap: () => onShare(post.id),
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
          Icon(icon, color: effectiveColor, size: 18),
          if (label != null && label.isNotEmpty) ...[
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: effectiveColor,
                fontSize: 13,
                fontFamily: 'Roboto Mono',
              ),
            ),
          ]
        ],
      ),
    );
  }
} 