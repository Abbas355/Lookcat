import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:lookcat_flutter/core/session/user_session.dart';
import '../models/post.dart';
import '../view/post_detail_page.dart';
import 'package:lookcat_flutter/features/profile/view/user_profile_page.dart';
import 'package:lookcat_flutter/features/my_cat/view/cat_profile_page.dart';
import 'package:share_plus/share_plus.dart';
// import 'package:lookcat_flutter/services/media_api_service.dart';
import 'post_bottom_sheet.dart';
import 'post_header.dart';
import 'post_media_grid.dart';
import 'post_action_bar.dart';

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
  // final MediaApiService _mediaService = MediaApiService();
  // UserSession 도입으로 직접 저장소 접근은 제거
  String? _mediaUrl;
  // bool _isLoadingMedia = false;
  bool? _isOwnPost; // 자신의 포스트인지 확인
  // kept for compatibility; actions moved to PostActionBar/PostHeader
  // ignore: unused_field
  final PostBottomSheet _bottomSheet = PostBottomSheet();

  @override
  void initState() {
    super.initState();
    _loadMediaUrl();
    _checkIfOwnPost();
  }

  Future<void> _checkIfOwnPost() async {
    try {
      await UserSession.instance.ensureInitialized();
      await UserSession.instance.refreshOwnedCatsIfStale(
        const Duration(minutes: 5),
      );
      final isOwn = UserSession.instance.isOwnHandle(
        widget.post.userHandle,
        widget.post.userType,
      );
      if (mounted) {
        setState(() {
          _isOwnPost = isOwn;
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

      // setState(() {
      //   _isLoadingMedia = true;
      // });

      try {
        final url = firstMedia.url;
        if (mounted) {
          setState(() {
            _mediaUrl = url;
            // _isLoadingMedia = false;
          });
        }
      } catch (e) {
        if (mounted) {
          // setState(() {
          //   _isLoadingMedia = false;
          // });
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
    final userType = widget.post.userType.toLowerCase();
    print('userType!!!!!!!!: $userType');
    if (userType == 'cat') {
      print('cat profile');
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (context) =>
              CatProfilePage(catHandle: widget.post.userHandle),
          settings: const RouteSettings(name: '/cat-profile'),
        ),
      );
    } else {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (context) =>
              UserProfilePage(userHandle: widget.post.userHandle),
          settings: const RouteSettings(name: '/profile'),
        ),
      );
    }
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
    return PostHeader(
      post: widget.post,
      textColor: textColor,
      secondaryTextColor: secondaryTextColor,
      isOwnPostFlag: _isOwnPost,
      onDelete: widget.onDelete,
      onReport: widget.onReport,
      onShare: widget.onShare,
      onProfileTap: () => _handleProfileTap(context),
    );
  }

  // Legacy single-image renderer kept for reference (not used).
  // Widget _buildImage() { /* unused */ }

  Widget _buildMediaGrid() {
    final mediaList = widget.post.media!;
    return PostMediaGrid(
      mediaList: mediaList,
      isReply: widget.type == PostType.reply,
    );
  }

  Widget _buildActionBar(BuildContext context, Color? secondaryTextColor) {
    final iconSize = widget.type == PostType.reply ? 16.0 : 18.0;
    final fontSize = widget.type == PostType.reply ? 12.0 : 13.0;

    return PostActionBar(
      post: widget.post,
      secondaryTextColor: secondaryTextColor,
      iconSize: iconSize,
      fontSize: fontSize,
      onComment: (id) => _handleCommentTap(),
      onRetweet: widget.onRetweet,
      onLike: (id) => widget.onLike(id),
      onShare: _handleShare,
    );
  }

  // legacy: removed local action button builder (moved to PostActionBar)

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
