import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:intl/intl.dart';
import '../models/post.dart';
import '../view/post_detail_page.dart';
import 'package:lookcat_flutter/features/profile/view/user_profile_page.dart';
import 'package:lookcat_flutter/services/media_api_service.dart';

class PostCard extends StatefulWidget {
  final Post post;
  final Function(String) onLike;
  final Function(String) onComment;
  final Function(String) onRetweet;
  final Function(String) onShare;
  final Color? backgroundColor;
  final VoidCallback? onProfileTap; // 프로필 클릭 콜백 추가

  const PostCard({
    super.key,
    required this.post,
    required this.onLike,
    required this.onComment,
    required this.onRetweet,
    required this.onShare,
    this.backgroundColor,
    this.onProfileTap, // 프로필 클릭 콜백 추가
  });

  @override
  State<PostCard> createState() => _PostCardState();
}

class _PostCardState extends State<PostCard> {
  final MediaApiService _mediaService = MediaApiService();
  String? _mediaUrl;
  bool _isLoadingMedia = false;

  @override
  void initState() {
    super.initState();
    _loadMediaUrl();
  }

  Future<void> _loadMediaUrl() async {
    if (widget.post.media != null &&
        widget.post.media!.isNotEmpty &&
        _mediaUrl == null) {
      final firstMedia = widget.post.media!.first;

      // URL이 이미 있는 경우 사용
      if (firstMedia.url.isNotEmpty) {
        setState(() {
          _mediaUrl = firstMedia.url;
        });
        return;
      }

      setState(() {
        _isLoadingMedia = true;
      });

      try {
        // 첫 번째 미디어의 URL을 가져옴
        final url = firstMedia.url;
        if (mounted) {
          setState(() {
            _mediaUrl = url;
            _isLoadingMedia = false;
          });
        }
      } catch (e) {
        if (mounted) {
          setState(() {
            _isLoadingMedia = false;
          });
        }
        print('미디어 URL 로드 실패: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark =
        (widget.backgroundColor ?? Colors.white).computeLuminance() < 0.5;
    final textColor = isDark ? Colors.white : Colors.black;
    final secondaryTextColor = isDark ? Colors.grey[400] : Colors.grey[600];
    print('post.media: ${widget.post.media?.length ?? 0} files');
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: widget.backgroundColor ?? Colors.white,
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
            onTap: () => _handleProfileTap(context),
            child: CircleAvatar(
              radius: 22,
              backgroundImage: widget.post.userAvatar.isNotEmpty
                  ? CachedNetworkImageProvider(widget.post.userAvatar)
                  : null,
              backgroundColor: widget.post.userAvatar.isEmpty
                  ? Colors.grey[300]
                  : null,
              child: widget.post.userAvatar.isEmpty
                  ? Icon(Icons.person, color: Colors.grey[600])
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
                  onTap: () => _navigateToPostDetail(context),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.post.content,
                        style: TextStyle(
                          fontSize: 15,
                          height: 1.4,
                          fontFamily: 'Roboto Mono',
                          color: textColor,
                        ),
                      ),
                      if (widget.post.media != null &&
                          widget.post.media!.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        _buildMediaGrid(),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                _buildActionBar(context, secondaryTextColor),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _handleProfileTap(BuildContext context) {
    // 콜백이 제공된 경우 콜백 실행 (내 프로필 페이지에서 새로고침)
    if (widget.onProfileTap != null) {
      widget.onProfileTap!();
      return;
    }

    // 기본 동작: 다른 사용자 프로필로 네비게이션
    _navigateToProfile(context);
  }

  void _navigateToProfile(BuildContext context) {
    // To avoid navigating to the same page again.
    if (ModalRoute.of(context)?.settings.name == '/profile') return;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => UserProfilePage(
          userHandle: widget.post.userHandle, // userHandle 사용
        ),
        settings: const RouteSettings(name: '/profile'),
      ),
    );
  }

  void _navigateToPostDetail(BuildContext context) {
    // 이미 포스트 상세 페이지에 있는 경우 이동하지 않음
    if (ModalRoute.of(context)?.settings.name == '/post-detail') return;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => PostDetailPage(post: widget.post),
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
                    text: widget.post.username,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      color: textColor,
                      fontFamily: 'Roboto Mono',
                    ),
                  ),
                  TextSpan(
                    text: ' ${widget.post.userHandle}',
                    style: TextStyle(
                      fontSize: 15,
                      color: secondaryTextColor,
                      fontFamily: 'Roboto Mono',
                    ),
                  ),
                  TextSpan(
                    text: ' · ${widget.post.timeAgo}',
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
    if (_isLoadingMedia) {
      return Container(
        height: 200,
        decoration: BoxDecoration(
          color: Colors.grey[200],
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(color: Color(0xFF87E419)),
              SizedBox(height: 8),
              Text(
                '이미지 로딩 중...',
                style: TextStyle(color: Colors.grey, fontSize: 12),
              ),
            ],
          ),
        ),
      );
    }

    if (_mediaUrl == null || _mediaUrl!.isEmpty) {
      return Container(
        height: 200,
        decoration: BoxDecoration(
          color: Colors.grey[200],
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.error_outline, color: Colors.grey, size: 32),
              SizedBox(height: 8),
              Text(
                '이미지를 불러올 수 없습니다',
                style: TextStyle(color: Colors.grey, fontSize: 12),
              ),
            ],
          ),
        ),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: CachedNetworkImage(
        imageUrl: _mediaUrl!,
        fit: BoxFit.cover,
        width: double.infinity,
        height: 200,
        placeholder: (context, url) => Container(
          height: 200,
          color: Colors.grey[200],
          child: const Center(
            child: CircularProgressIndicator(color: Color(0xFF87E419)),
          ),
        ),
        errorWidget: (context, url, error) {
          print('Image load error for URL: $url, Error: $error');
          return Container(
            color: Colors.grey[200],
            child: const Center(
              child: Icon(Icons.error_outline, color: Colors.grey, size: 32),
            ),
          );
        },
      ),
    );
  }

  Widget _buildMediaGrid() {
    final mediaList = widget.post.media!;

    if (mediaList.isEmpty) return const SizedBox.shrink();

    // 디버깅: 미디어 정보 출력
    for (int i = 0; i < mediaList.length; i++) {
      print('Media $i: URL=${mediaList[i].url}, Type=${mediaList[i].type}');
    }

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: mediaList.length == 1 ? 1 : 2,
        crossAxisSpacing: 4,
        mainAxisSpacing: 4,
        childAspectRatio: 1,
      ),
      itemCount: mediaList.length,
      itemBuilder: (context, index) {
        final media = mediaList[index];

        return ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Stack(
            children: [
              // 이미지 또는 영상 썸네일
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
                        errorWidget: (context, url, error) {
                          print(
                            'Image load error for URL: $url, Error: $error',
                          );
                          return Container(
                            color: Colors.grey[200],
                            child: const Center(
                              child: Icon(
                                Icons.error_outline,
                                color: Colors.grey,
                                size: 32,
                              ),
                            ),
                          );
                        },
                      )
                    : Container(
                        width: double.infinity,
                        height: double.infinity,
                        color: Colors.grey[200],
                        child: const Center(
                          child: Icon(
                            Icons.error_outline,
                            color: Colors.grey,
                            size: 32,
                          ),
                        ),
                      )
              else
                // 영상 썸네일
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
                          errorWidget: (context, url, error) {
                            print(
                              'Image load error for URL: $url, Error: $error',
                            );
                            return Container(
                              color: Colors.grey[200],
                              child: const Center(
                                child: Icon(
                                  Icons.error_outline,
                                  color: Colors.grey,
                                  size: 32,
                                ),
                              ),
                            );
                          },
                        ),
                      // 재생 버튼
                      Center(
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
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
                      // 영상 길이
                      if (media.duration != null)
                        Positioned(
                          bottom: 8,
                          right: 8,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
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
                                fontSize: 10,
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
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _buildActionButton(
          context: context,
          icon: Icons.chat_bubble_outline,
          label: _formatCount(widget.post.comments),
          onTap: () => widget.onComment(widget.post.id),
          color: secondaryTextColor,
        ),
        _buildActionButton(
          context: context,
          icon: Icons.repeat,
          label: _formatCount(widget.post.shares),
          onTap: () => widget.onRetweet(widget.post.id),
          color: secondaryTextColor,
        ),
        _buildActionButton(
          context: context,
          icon: widget.post.isLiked ? Icons.favorite : Icons.favorite_border,
          label: _formatCount(widget.post.likes),
          color: widget.post.isLiked ? Colors.pink : secondaryTextColor,
          onTap: () => widget.onLike(widget.post.id),
        ),
        _buildActionButton(
          context: context,
          icon: Icons.bar_chart,
          label: _formatCount(widget.post.views),
          onTap: () {},
          color: secondaryTextColor,
        ),
        _buildActionButton(
          context: context,
          icon: Icons.ios_share_outlined,
          onTap: () => widget.onShare(widget.post.id),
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
          ],
        ],
      ),
    );
  }
}
