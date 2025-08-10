import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:intl/intl.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../models/post.dart';
import '../view/post_detail_page.dart';
import 'package:lookcat_flutter/features/profile/view/user_profile_page.dart';
import 'package:share_plus/share_plus.dart';
import 'package:lookcat_flutter/services/media_api_service.dart';

class PostCard extends StatefulWidget {
  final Post post;
  final Function(String) onLike;
  final Function(String) onComment;
  final Function(String) onRetweet;
  final Function(String) onShare;
  final Function(String)? onDelete; // 삭제 콜백 추가
  final Function(String)? onReport; // 신고 콜백 추가
  final Function(String, int)? onCommentCountChanged; // 댓글 수 변경 콜백
  final Color? backgroundColor;
  final VoidCallback? onProfileTap;
  final PostType type; // flutter_twitter_clone의 TweetType과 유사
  final Widget? trailing; // 추가 액션 버튼 (예: 삭제, 신고 등)

  const PostCard({
    super.key,
    required this.post,
    required this.onLike,
    required this.onComment,
    required this.onRetweet,
    required this.onShare,
    this.onDelete,
    this.onReport,
    this.onCommentCountChanged,
    this.backgroundColor,
    this.onProfileTap,
    this.type = PostType.post, // 기본값은 일반 포스트
    this.trailing,
  });

  @override
  State<PostCard> createState() => _PostCardState();
}

class _PostCardState extends State<PostCard> {
  final MediaApiService _mediaService = MediaApiService();
  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage();
  String? _mediaUrl;
  bool _isLoadingMedia = false;
  bool? _isOwnPost; // 자신의 포스트인지 확인

  @override
  void initState() {
    super.initState();
    _loadMediaUrl();
    _checkIfOwnPost();
  }

  Future<void> _checkIfOwnPost() async {
    try {
      final currentUserHandle = await _secureStorage.read(key: 'userHandle');
      if (currentUserHandle != null && mounted) {
        setState(() {
          _isOwnPost = currentUserHandle == widget.post.userHandle;
        });
      }
    } catch (e) {
      print('현재 사용자 확인 오류: $e');
      if (mounted) {
        setState(() {
          _isOwnPost = false;
        });
      }
    }
  }

  Future<void> _loadMediaUrl() async {
    if (widget.post.media != null &&
        widget.post.media!.isNotEmpty &&
        _mediaUrl == null) {
      final firstMedia = widget.post.media!.first;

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

  void _onTapPost(BuildContext context) {
    // flutter_twitter_clone의 onTapTweet과 유사한 로직
    if (widget.type == PostType.detail) {
      print('상세 페이지에서는 클릭 불가1');
      return; // 상세 페이지에서는 클릭 불가
    }

    print('상세 페이지에서는 클릭 불가2');
    _navigateToPostDetail(context);
  }

  void _navigateToPostDetail(BuildContext context) {
    if (ModalRoute.of(context)?.settings.name == '/post-detail') {
      print(ModalRoute.of(context)?.settings.name);
      // return;
    }
    print('상세 페이지에서는 클릭 불가4');

    // 댓글인 경우 부모 포스트의 DetailPage로 이동하면서 스크롤 위치 설정
    if (widget.post.isReply && widget.post.parentID != null) {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (context) => PostDetailPage(
            post: widget.post, // 댓글 자체를 전달 (내부에서 부모 포스트 로드)
            scrollToReplyId: widget.post.postID, // 클릭한 댓글로 스크롤
          ),
          settings: const RouteSettings(name: '/post-detail'),
        ),
      );
    } else {
      // 일반 포스트인 경우
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (context) => PostDetailPage(post: widget.post),
          settings: const RouteSettings(name: '/post-detail'),
        ),
      );
    }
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
            UserProfilePage(userHandle: widget.post.userHandle),
        settings: const RouteSettings(name: '/profile'),
      ),
    );
  }

  void _handleCommentTap() {
    // Optimistic Update: 즉시 댓글 수 증가
    setState(() {
      widget.post.comments += 1;
    });

    // 부모 위젯에 변경 사항 알림
    widget.onCommentCountChanged?.call(
      widget.post.postID,
      widget.post.comments,
    );

    // 기존 댓글 콜백 호출
    widget.onComment(widget.post.postID);
  }

  @override
  Widget build(BuildContext context) {
    final isDark =
        (widget.backgroundColor ?? Colors.white).computeLuminance() < 0.5;
    final textColor = isDark ? Colors.white : Colors.black;
    final secondaryTextColor = isDark ? Colors.grey[400] : Colors.grey[600];

    return Stack(
      alignment: Alignment.topLeft,
      children: [
        // 댓글인 경우 왼쪽 연결선 (flutter_twitter_clone의 ParentTweet 스타일)
        widget.type == PostType.parent
            ? Positioned.fill(
                child: Container(
                  margin: const EdgeInsets.only(left: 15, top: 75),
                  decoration: BoxDecoration(
                    border: Border(
                      left: BorderSide(width: 2.0, color: Colors.grey.shade400),
                    ),
                  ),
                ),
              )
            : const SizedBox.shrink(),

        // 메인 카드 내용
        InkWell(
          onTap: () => _onTapPost(context),
          child: Container(
            padding: EdgeInsets.only(
              left: widget.post.isReply && widget.type == PostType.reply
                  ? 15
                  : 16,
              right: 16,
              top: widget.type == PostType.post || widget.type == PostType.reply
                  ? 12
                  : 8,
              bottom: 12,
            ),
            decoration: BoxDecoration(
              color: widget.backgroundColor ?? Colors.white,
              border: Border(
                bottom: BorderSide(
                  color: isDark ? Colors.grey[800]! : Colors.grey[200]!,
                  width: widget.type == PostType.detail ? 0 : 0.8,
                ),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 댓글인 경우 연결선
                if (widget.post.isReply && widget.type == PostType.reply) ...[
                  Container(
                    width: 2,
                    height: 20,
                    margin: const EdgeInsets.only(right: 8, top: 22),
                  ),
                ],

                // 프로필 아바타
                GestureDetector(
                  onTap: () => _handleProfileTap(context),
                  child: CircleAvatar(
                    radius: widget.type == PostType.reply ? 18 : 22,
                    backgroundImage: widget.post.userAvatar.isNotEmpty
                        ? CachedNetworkImageProvider(widget.post.userAvatar)
                        : null,
                    backgroundColor: widget.post.userAvatar.isEmpty
                        ? Colors.grey[300]
                        : null,
                    child: widget.post.userAvatar.isEmpty
                        ? Icon(
                            Icons.person,
                            color: Colors.grey[600],
                            size: widget.type == PostType.reply ? 18 : 22,
                          )
                        : null,
                  ),
                ),
                const SizedBox(width: 12),

                // 포스트 내용
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildHeader(context, textColor, secondaryTextColor),
                      const SizedBox(height: 4),

                      // 클릭 가능한 콘텐츠 영역
                      GestureDetector(
                        onTap: widget.type == PostType.detail
                            ? null
                            : () => _onTapPost(context),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.post.content,
                              style: TextStyle(
                                fontSize: widget.type == PostType.reply
                                    ? 14
                                    : 15,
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

                // 추가 액션 버튼 (trailing)
                if (widget.trailing != null) ...[
                  const SizedBox(width: 8),
                  widget.trailing!,
                ],
              ],
            ),
          ),
        ),
      ],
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
                    text: widget.post.nickname,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: widget.type == PostType.reply ? 14 : 15,
                      color: textColor,
                      fontFamily: 'Roboto Mono',
                    ),
                  ),
                  TextSpan(
                    text: ' ${widget.post.userHandle}',
                    style: TextStyle(
                      fontSize: widget.type == PostType.reply ? 14 : 15,
                      color: secondaryTextColor,
                      fontFamily: 'Roboto Mono',
                    ),
                  ),
                  TextSpan(
                    text: ' · ${widget.post.timeAgo}',
                    style: TextStyle(
                      fontSize: widget.type == PostType.reply ? 14 : 15,
                      color: secondaryTextColor,
                      fontFamily: 'Roboto Mono',
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          PopupMenuButton<String>(
            icon: Icon(
              Icons.more_horiz,
              color: secondaryTextColor,
              size: widget.type == PostType.reply ? 16 : 18,
            ),
            onSelected: (value) {
              if (value == 'delete') {
                widget.onDelete?.call(widget.post.postID);
              } else if (value == 'report') {
                widget.onReport?.call(widget.post.postID);
              }
            },
            itemBuilder: (BuildContext context) {
              // 아직 사용자 확인이 완료되지 않은 경우 빈 리스트 반환
              if (_isOwnPost == null) {
                return [];
              }

              if (_isOwnPost == true) {
                // 자신의 포스트인 경우 삭제하기만 표시
                return [
                  const PopupMenuItem<String>(
                    value: 'delete',
                    child: Row(
                      children: [
                        Icon(Icons.delete_outline, color: Colors.red),
                        SizedBox(width: 8),
                        Text('삭제하기', style: TextStyle(color: Colors.red)),
                      ],
                    ),
                  ),
                ];
              } else {
                // 다른 사람의 포스트인 경우 신고하기만 표시
                return [
                  const PopupMenuItem<String>(
                    value: 'report',
                    child: Row(
                      children: [
                        Icon(Icons.report_outlined, color: Colors.orange),
                        SizedBox(width: 8),
                        Text('신고하기', style: TextStyle(color: Colors.orange)),
                      ],
                    ),
                  ),
                ];
              }
            },
          ),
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

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: mediaList.length == 1 ? 1 : 2,
        crossAxisSpacing: 4,
        mainAxisSpacing: 4,
        childAspectRatio: widget.type == PostType.reply ? 1.5 : 1,
      ),
      itemCount: widget.type == PostType.reply && mediaList.length > 2
          ? 2
          : mediaList.length,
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
                        errorWidget: (context, url, error) {
                          print(
                            'Image load error for URL: $url, Error: $error',
                          );
                          return Container(
                            color: Colors.grey[200],
                            child: Center(
                              child: Icon(
                                Icons.error_outline,
                                color: Colors.grey,
                                size: widget.type == PostType.reply ? 24 : 32,
                              ),
                            ),
                          );
                        },
                      )
                    : Container(
                        width: double.infinity,
                        height: double.infinity,
                        color: Colors.grey[200],
                        child: Center(
                          child: Icon(
                            Icons.error_outline,
                            color: Colors.grey,
                            size: widget.type == PostType.reply ? 24 : 32,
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
                          errorWidget: (context, url, error) {
                            print(
                              'Image load error for URL: $url, Error: $error',
                            );
                            return Container(
                              color: Colors.grey[200],
                              child: Center(
                                child: Icon(
                                  Icons.error_outline,
                                  color: Colors.grey,
                                  size: widget.type == PostType.reply ? 24 : 32,
                                ),
                              ),
                            );
                          },
                        ),
                      Center(
                        child: Container(
                          padding: EdgeInsets.all(
                            widget.type == PostType.reply ? 6 : 8,
                          ),
                          decoration: const BoxDecoration(
                            color: Colors.black54,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.play_arrow,
                            color: Colors.white,
                            size: widget.type == PostType.reply ? 20 : 24,
                          ),
                        ),
                      ),
                      if (media.duration != null)
                        Positioned(
                          bottom: widget.type == PostType.reply ? 4 : 8,
                          right: widget.type == PostType.reply ? 4 : 8,
                          child: Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: widget.type == PostType.reply ? 4 : 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black54,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              _formatDuration(media.duration!),
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: widget.type == PostType.reply
                                    ? 9
                                    : 10,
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
    final iconSize = widget.type == PostType.reply ? 16.0 : 18.0;
    final fontSize = widget.type == PostType.reply ? 12.0 : 13.0;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _buildActionButton(
          context: context,
          icon: Icons.chat_bubble_outline,
          label: _formatCount(widget.post.comments),
          onTap: () => _handleCommentTap(),
          color: secondaryTextColor,
          iconSize: iconSize,
          fontSize: fontSize,
        ),
        _buildActionButton(
          context: context,
          icon: widget.post.isRetweeted ? Icons.repeat : Icons.repeat,
          label: _formatCount(widget.post.shares),
          onTap: () => widget.onRetweet(widget.post.postID),
          color: widget.post.isRetweeted
              ? const Color(0xFF87E419)
              : secondaryTextColor,
          iconSize: iconSize,
          fontSize: fontSize,
        ),
        _buildActionButton(
          context: context,
          icon: widget.post.isLiked ? Icons.favorite : Icons.favorite_border,
          label: _formatCount(widget.post.likes),
          color: widget.post.isLiked ? Colors.pink : secondaryTextColor,
          onTap: () => widget.onLike(widget.post.postID),
          iconSize: iconSize,
          fontSize: fontSize,
        ),
        _buildActionButton(
          context: context,
          icon: Icons.ios_share_outlined,
          onTap: () => _handleShare(),
          color: secondaryTextColor,
          iconSize: iconSize,
          fontSize: fontSize,
        ),
      ],
    );
  }

  String _formatCount(int count) {
    // 0도 표시되도록 수정
    if (count < 1000) return count.toString();
    return NumberFormat.compact().format(count);
  }

  Widget _buildActionButton({
    required BuildContext context,
    required IconData icon,
    String? label,
    Color? color,
    required VoidCallback onTap,
    double iconSize = 18.0,
    double fontSize = 13.0,
  }) {
    final effectiveColor = color ?? Colors.grey[600];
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

  void _handleShare() {
    final contentPreview = widget.post.content.length > 140
        ? widget.post.content.substring(0, 140) + '…'
        : widget.post.content;
    final shareText = StringBuffer()
      ..writeln(contentPreview)
      ..writeln()
      ..writeln('by ${widget.post.nickname}')
      ..writeln('LookCat에서 보기')
      ..writeln('post id: ${widget.post.postID}');

    // 시스템 공유 시트 호출
    Share.share(shareText.toString());

    // 기존 콜백은 선택적으로 유지(분석/로깅용)
    try {
      widget.onShare(widget.post.postID);
    } catch (_) {}
  }
}
