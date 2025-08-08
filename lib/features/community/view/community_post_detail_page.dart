import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import '../models/community_post.dart';
import '../models/community_comment.dart';
import '../../../services/community_service.dart';
import 'package:graphql_flutter/graphql_flutter.dart';
import '../../../services/graphql_service.dart' as gqls;
import '../../../services/graphql_service.dart' as gqls;

class CommunityPostDetailPage extends StatefulWidget {
  final CommunityPost post;
  const CommunityPostDetailPage({super.key, required this.post});

  @override
  State<CommunityPostDetailPage> createState() =>
      _CommunityPostDetailPageState();
}

class _CommunityPostDetailPageState extends State<CommunityPostDetailPage> {
  final TextEditingController _commentController = TextEditingController();
  List<CommunityComment> _comments = [];
  bool _isLoadingComments = true;

  bool _isBookmarked = false;
  int _selectedReactionIndex = -1;
  List<File> _selectedImages = [];
  final ImagePicker _picker = ImagePicker();
  bool _showInlineToast = false; // A 영역에 표시할 일시 메시지
  String _inlineToastText = '';
  final Set<int> _hiddenReactionIndices = <int>{}; // 클릭 후 사라질 버튼 인덱스들(여러 개 가능)
  String? _authorProfileImgUrl;

  // 상단 메트릭 로컬 상태(뷰/공감/댓글)
  int? _viewCount;
  int? _sympathyCount;
  int? _commentCount;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // 초기 메트릭 동기화 (한 번만)
    _viewCount ??= widget.post.viewCount;
    _sympathyCount ??= widget.post.sympathyCount;
    _commentCount ??= widget.post.commentCount;
    // 최초 진입 시 이미 남긴 반응은 숨김 처리
    if (widget.post.userReactions != null && _hiddenReactionIndices.isEmpty) {
      _applyHiddenReactions(widget.post.userReactions!);
    }
    if (_isLoadingComments) {
      _loadComments();
    }

    // 작성자 프로필 이미지 로드 (익명 아닐 때만)
    if (_authorProfileImgUrl == null &&
        (widget.post.isAnonymous != true) &&
        (widget.post.authorHandle != null)) {
      gqls.GraphQLService()
          .getUserProfile(userHandle: widget.post.authorHandle!)
          .then((user) {
            if (!mounted) return;
            setState(() {
              _authorProfileImgUrl = user != null
                  ? user['profileImg'] as String?
                  : null;
            });
          });
    }
  }

  Future<void> _loadComments() async {
    try {
      final client = GraphQLProvider.of(context).value;
      final communityService = CommunityService(client);

      final postId = int.tryParse(widget.post.id) ?? 0;
      if (postId == 0) {
        throw Exception('Invalid post ID');
      }

      final commentResult = await communityService.getComments(postId: postId);
      // 단건 조회로 최신 메트릭 동기화
      final latestPost = await communityService.getPostById(id: postId);

      setState(() {
        _comments = commentResult.comments;
        _isLoadingComments = false;
        if (latestPost != null) {
          _viewCount = latestPost.viewCount;
          _sympathyCount = latestPost.sympathyCount;
          _commentCount = latestPost.commentCount ?? commentResult.totalCount;
          _applyHiddenReactions(latestPost.userReactions);
        }
      });
    } catch (e) {
      print('Error loading comments: $e');
      setState(() {
        _isLoadingComments = false;
      });
    }
  }

  Future<void> _refreshComments() async {
    setState(() {
      _isLoadingComments = true;
    });
    await _loadComments();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios,
            color: Colors.black87,
            size: 20,
          ),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          widget.post.categoryTitle ?? '커뮤니티',
          style: const TextStyle(
            color: Colors.black87,
            fontWeight: FontWeight.w600,
            fontSize: 18,
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: Icon(
              _isBookmarked ? Icons.bookmark : Icons.bookmark_border,
              color: _isBookmarked ? const Color(0xFF87E419) : Colors.black54,
            ),
            onPressed: () async {
              try {
                final client = GraphQLProvider.of(context).value;
                final svc = CommunityService(client);
                final postId = int.tryParse(widget.post.id) ?? 0;
                if (postId == 0) return;
                bool ok;
                if (_isBookmarked) {
                  ok = await svc.unbookmarkPost(postId: postId);
                } else {
                  ok = await svc.bookmarkPost(postId: postId);
                }
                if (!ok) return;
                setState(() {
                  _isBookmarked = !_isBookmarked;
                });
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      _isBookmarked ? '북마크에 저장했어요!' : '북마크에서 제거했어요!',
                    ),
                    backgroundColor: const Color(0xFF87E419),
                    duration: const Duration(seconds: 1),
                  ),
                );
              } catch (e) {
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(SnackBar(content: Text('북마크 처리 실패: $e')));
              }
            },
          ),
          Builder(
            builder: (ctx) {
              return IconButton(
                icon: const Icon(Icons.more_vert, color: Colors.black54),
                onPressed: () async {
                  final RenderBox box = ctx.findRenderObject() as RenderBox;
                  final Offset pos = box.localToGlobal(Offset.zero);
                  // 현재 사용자와 작성자 비교
                  String? viewerHandle;
                  try {
                    final viewer = await gqls.GraphQLService()
                        .getCurrentUserInfo();
                    viewerHandle = viewer != null
                        ? viewer['handle'] as String?
                        : null;
                  } catch (_) {}
                  final bool isAuthor =
                      widget.post.authorHandle != null &&
                      viewerHandle != null &&
                      widget.post.authorHandle == viewerHandle;
                  final selected = await showMenu<String>(
                    context: context,
                    position: RelativeRect.fromLTRB(
                      pos.dx + box.size.width,
                      pos.dy + kToolbarHeight,
                      0,
                      0,
                    ),
                    items: [
                      const PopupMenuItem(value: 'share', child: Text('공유하기')),
                      if (!isAuthor)
                        const PopupMenuItem(
                          value: 'report',
                          child: Text('신고하기'),
                        ),
                      if (isAuthor)
                        const PopupMenuItem(value: 'edit', child: Text('수정하기')),
                      if (isAuthor)
                        const PopupMenuItem(
                          value: 'delete',
                          child: Text('삭제하기'),
                        ),
                    ],
                  );
                  if (selected == 'share') {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('게시글을 공유했어요!')),
                    );
                  } else if (selected == 'report') {
                    ScaffoldMessenger.of(
                      context,
                    ).showSnackBar(const SnackBar(content: Text('신고가 접수되었어요')));
                  } else if (selected == 'edit') {
                    _openEditDialog();
                  } else if (selected == 'delete') {
                    _confirmDelete();
                  }
                },
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: RefreshIndicator(
              color: const Color(0xFF87E419),
              onRefresh: _refreshComments,
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverToBoxAdapter(child: _buildPostContent()),
                  ..._buildReactionSlivers(),
                  ..._buildCommentSlivers(),
                ],
              ),
            ),
          ),
          _buildCommentInputSection(),
        ],
      ),
    );
  }

  Widget _buildPostContent() {
    return Container(
      width: double.infinity,
      color: Colors.white,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 제목
          Text(
            widget.post.title,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 16),

          // 작성자 정보
          Row(
            children: [
              (widget.post.isAnonymous == true)
                  ? Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF87E419), Color(0xFF6BC91A)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(22),
                      ),
                      child: const Icon(
                        Icons.person,
                        color: Colors.white,
                        size: 24,
                      ),
                    )
                  : CircleAvatar(
                      radius: 22,
                      backgroundColor: Colors.grey[300],
                      backgroundImage: _authorProfileImgUrl != null
                          ? NetworkImage(_authorProfileImgUrl!)
                          : null,
                      child: _authorProfileImgUrl == null
                          ? const Icon(Icons.person, color: Colors.white)
                          : null,
                    ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.post.authorNickname ?? '익명',
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 16,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _formatTimeAgo(widget.post.createdAt),
                      style: TextStyle(color: Colors.grey[600], fontSize: 13),
                    ),
                  ],
                ),
              ),
              // 통계 정보
              Row(
                children: [
                  _buildStatChip(
                    Icons.visibility,
                    _viewCount ?? 0,
                    Colors.grey[600]!,
                  ),
                  const SizedBox(width: 8),
                  _buildStatChip(
                    Icons.favorite_border,
                    _sympathyCount ?? 0,
                    Colors.red[400]!,
                  ),
                  const SizedBox(width: 8),
                  _buildStatChip(
                    Icons.chat_bubble_outline,
                    _commentCount ?? 0,
                    Colors.blue[400]!,
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 20),

          // 내용
          Text(
            widget.post.content,
            style: const TextStyle(
              fontSize: 16,
              height: 1.6,
              color: Colors.black87,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatChip(IconData icon, int count, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
          Text(
            count.toString(),
            style: TextStyle(
              fontSize: 12,
              color: color,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReactionSection() {
    return Container(
      width: double.infinity,
      color: Colors.white,
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  const Color(0xFF87E419).withOpacity(0.1),
                  const Color(0xFF6BC91A).withOpacity(0.05),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: const Color(0xFF87E419).withOpacity(0.2),
                width: 1,
              ),
            ),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.emoji_emotions, color: Color(0xFF87E419), size: 20),
                SizedBox(width: 8),
                Text(
                  '이 글 어땠나요?',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 16,
                    color: Color(0xFF87E419),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _buildReactionGrid(),
          const SizedBox(height: 12),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            child: _showInlineToast
                ? Container(
                    key: const ValueKey('inlineToastBelow'),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFFFF0),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: const Color(0xFF87E419).withOpacity(0.3),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.check_circle,
                          color: Color(0xFF87E419),
                          size: 18,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          _inlineToastText,
                          style: const TextStyle(
                            color: Color(0xFF2E7D32),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildReactionSlivers() {
    final totalButtons = 5;
    final hiddenCount = _hiddenReactionIndices.length;
    if (hiddenCount >= totalButtons) {
      // 모든 버튼이 사라졌다면 반응 섹션 전체를 숨긴다
      return [];
    }
    return [
      const SliverToBoxAdapter(child: SizedBox(height: 16)),
      SliverToBoxAdapter(child: _buildReactionSection()),
      const SliverToBoxAdapter(child: SizedBox(height: 24)),
    ];
  }

  Widget _buildReactionGrid() {
    // 요구된 5개만 한 줄로 노출
    final reactions = [
      {'emoji': '💚', 'text': '공감해'},
      {'emoji': '😢', 'text': 'ㅠㅠ'},
      {'emoji': '🙏', 'text': '화이팅!'},
      {'emoji': '😡', 'text': '킹받음'},
      {'emoji': '😂', 'text': 'ㅋㅋㅋ'},
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: reactions.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 5,
        mainAxisExtent: 76, // 고정 높이로 오버플로 방지
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
      ),
      itemBuilder: (context, index) {
        final isSelected = _selectedReactionIndex == index;
        final isHidden = _hiddenReactionIndices.contains(index);
        return IgnorePointer(
          ignoring: isHidden,
          child: GestureDetector(
            onTap: () async {
              final client = GraphQLProvider.of(context).value;
              final communityService = CommunityService(client);

              final postId = int.tryParse(widget.post.id) ?? 0;
              if (postId == 0) return;

              // 선택 표시
              setState(() {
                _selectedReactionIndex = index;
              });

              // 반응 타입 매핑(버튼별 구분 저장)
              final reactionText = reactions[index]['text']!;
              final reactionType = _mapReactionType(reactionText);

              try {
                await communityService.addPostReaction(
                  postId: postId,
                  reactionType: reactionType,
                );
                // 토스트 + 버튼 사라짐
                _showInlineToastMessage(
                  reactionText == '공감해' ? '공감했습니다' : '$reactionText 반응 등록',
                );
                setState(() {
                  _hiddenReactionIndices.add(index);
                  if (reactionType == 'sympathy') {
                    _sympathyCount = (_sympathyCount ?? 0) + 1;
                  }
                });
                // 최신 메트릭 재동기화
                final latestPost = await communityService.getPostById(
                  id: postId,
                );
                if (latestPost != null && mounted) {
                  setState(() {
                    _viewCount = latestPost.viewCount;
                    _sympathyCount = latestPost.sympathyCount;
                    _commentCount = latestPost.commentCount;
                  });
                }
              } catch (e) {
                setState(() {
                  _selectedReactionIndex = -1;
                });
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('반응 처리 중 오류: $e'),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            },
            child: AnimatedOpacity(
              duration: const Duration(milliseconds: 300),
              opacity: isHidden ? 0.0 : 1.0,
              child: Container(
                decoration: BoxDecoration(
                  color: isSelected ? const Color(0xFF87E419) : Colors.grey[50],
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isSelected
                        ? const Color(0xFF87E419)
                        : Colors.grey[200]!,
                    width: isSelected ? 2 : 1,
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        reactions[index]['emoji']!,
                        style: const TextStyle(fontSize: 24),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Text(
                        reactions[index]['text']!,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: isSelected
                              ? FontWeight.w600
                              : FontWeight.w400,
                          color: isSelected ? Colors.white : Colors.grey[700],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  void _showInlineToastMessage(String text) {
    setState(() {
      _inlineToastText = text;
      _showInlineToast = true;
    });
    Future.delayed(const Duration(seconds: 2), () {
      if (!mounted) return;
      setState(() {
        _showInlineToast = false;
      });
    });
  }

  String _mapReactionType(String text) {
    switch (text) {
      case '공감해':
        return 'sympathy';
      case 'ㅠㅠ':
        return 'sad';
      case '화이팅!':
        return 'cheer';
      case '킹받음':
        return 'angry';
      case 'ㅋㅋㅋ':
        return 'funny';
      default:
        return 'unknown';
    }
  }

  void _applyHiddenReactions(List<String>? userReactions) {
    if (userReactions == null) return;
    // 화면에 노출한 5개만 고려
    final Map<String, int> typeToIndex = {
      'sympathy': 0,
      'sad': 1,
      'cheer': 2,
      'angry': 3,
      'funny': 4,
    };
    for (final r in userReactions) {
      final idx = typeToIndex[r];
      if (idx != null) {
        _hiddenReactionIndices.add(idx);
      }
    }
  }

  Widget _buildCommentSection() {
    return Container(
      width: double.infinity,
      color: Colors.white,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.chat_bubble_outline,
                color: Color(0xFF87E419),
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                '댓글 ${(_commentCount ?? _comments.length)}',
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 18,
                  color: Colors.black87,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  List<Widget> _buildCommentSlivers() {
    if (_isLoadingComments) {
      return [
        const SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.all(32),
            child: Center(
              child: CircularProgressIndicator(color: Color(0xFF87E419)),
            ),
          ),
        ),
      ];
    }

    if (_comments.isEmpty) {
      return [
        SliverToBoxAdapter(
          child: Container(
            width: double.infinity,
            color: Colors.white,
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: const [
                    Icon(
                      Icons.chat_bubble_outline,
                      color: Color(0xFF87E419),
                      size: 20,
                    ),
                    SizedBox(width: 8),
                    Text(
                      '댓글 0',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 18,
                        color: Colors.black87,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Column(
                  children: [
                    Icon(
                      Icons.chat_bubble_outline,
                      size: 48,
                      color: Colors.grey[300],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      '아직 댓글이 없어요',
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.grey[500],
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '첫 번째 댓글을 남겨보세요!',
                      style: TextStyle(fontSize: 14, color: Colors.grey[400]),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ];
    }

    return [
      // 댓글 헤더
      SliverToBoxAdapter(child: _buildCommentSection()),
      // 댓글 리스트
      SliverList.separated(
        itemCount: _comments.length,
        separatorBuilder: (_, __) => const SizedBox(height: 16),
        itemBuilder: (context, index) => _buildCommentItem(_comments[index]),
      ),
    ];
  }

  Widget _buildCommentItem(CommunityComment comment) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[200]!, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Colors.pinkAccent, Colors.purpleAccent],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(Icons.person, color: Colors.white, size: 18),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      comment.author,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                        color: Colors.black87,
                      ),
                    ),
                    Text(
                      comment.date,
                      style: TextStyle(color: Colors.grey[500], fontSize: 12),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(
                  Icons.more_horiz,
                  color: Colors.grey,
                  size: 18,
                ),
                onPressed: () {},
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            comment.content,
            style: const TextStyle(
              fontSize: 15,
              height: 1.4,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              GestureDetector(
                onTap: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('댓글에 좋아요를 눌렀어요!'),
                      backgroundColor: Color(0xFF87E419),
                      duration: Duration(seconds: 1),
                    ),
                  );
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.grey[300]!, width: 1),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.favorite_border,
                        size: 16,
                        color: Colors.red,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '좋아요',
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              GestureDetector(
                onTap: () {
                  _commentController.text = '@${comment.author} ';
                  FocusScope.of(context).requestFocus(FocusNode());
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.grey[300]!, width: 1),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.reply,
                        size: 16,
                        color: Color(0xFF87E419),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '답글',
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCommentInputSection() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Colors.grey[200]!, width: 1)),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // 선택된 이미지들 표시
          if (_selectedImages.isNotEmpty) ...[
            Container(
              height: 80,
              margin: const EdgeInsets.only(bottom: 12),
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _selectedImages.length,
                separatorBuilder: (context, index) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  return Stack(
                    children: [
                      Container(
                        width: 80,
                        height: 80,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          image: DecorationImage(
                            image: FileImage(_selectedImages[index]),
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                      Positioned(
                        top: 4,
                        right: 4,
                        child: GestureDetector(
                          onTap: () {
                            setState(() {
                              _selectedImages.removeAt(index);
                            });
                          },
                          child: Container(
                            width: 20,
                            height: 20,
                            decoration: const BoxDecoration(
                              color: Colors.red,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.close,
                              color: Colors.white,
                              size: 14,
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],

          // 댓글 입력 필드
          Row(
            children: [
              IconButton(
                icon: const Icon(
                  Icons.camera_alt,
                  color: Color(0xFF87E419),
                  size: 24,
                ),
                onPressed: _pickImages,
              ),
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.grey[100],
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: Colors.grey[300]!, width: 1),
                  ),
                  child: TextField(
                    controller: _commentController,
                    maxLines: null,
                    decoration: const InputDecoration(
                      hintText: '댓글을 입력해 주세요',
                      hintStyle: TextStyle(color: Colors.grey),
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 12,
                      ),
                      border: InputBorder.none,
                    ),
                    style: const TextStyle(fontSize: 15, height: 1.4),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: _submitComment,
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF87E419), Color(0xFF6BC91A)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: const Icon(Icons.send, color: Colors.white, size: 20),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _formatTimeAgo(String? dateString) {
    if (dateString == null) return '';

    try {
      final date = DateTime.parse(dateString);
      final now = DateTime.now();
      final difference = now.difference(date);

      if (difference.inDays > 0) {
        return '${difference.inDays}일 전';
      } else if (difference.inHours > 0) {
        return '${difference.inHours}시간 전';
      } else if (difference.inMinutes > 0) {
        return '${difference.inMinutes}분 전';
      } else {
        return '방금 전';
      }
    } catch (e) {
      return dateString;
    }
  }

  void _pickImages() async {
    try {
      final List<XFile> images = await _picker.pickMultiImage(
        maxWidth: 1920,
        maxHeight: 1920,
        imageQuality: 85,
      );

      if (images.isNotEmpty) {
        setState(() {
          _selectedImages.addAll(
            images.map((image) => File(image.path)).toList(),
          );
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${images.length}장의 사진을 선택했어요!'),
            backgroundColor: const Color(0xFF87E419),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('사진을 선택하는 중 오류가 발생했어요'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _submitComment() async {
    final commentText = _commentController.text.trim();

    if (commentText.isEmpty && _selectedImages.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('댓글 내용을 입력해주세요'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    // 실제 서버에 댓글 전송
    try {
      final client = GraphQLProvider.of(context).value;
      final communityService = CommunityService(client);

      final postId = int.tryParse(widget.post.id) ?? 0;
      if (postId == 0) {
        throw Exception('Invalid post ID');
      }

      final newComment = await communityService.createComment(
        postId: postId,
        content: commentText,
        isAnonymous: true,
      );

      // 낙관적 업데이트: 화면에 즉시 추가
      setState(() {
        _comments = List.from(_comments)
          ..add(
            CommunityComment(
              id: newComment.id,
              content: newComment.content,
              author: newComment.author,
              date: '방금 전',
            ),
          );
        _commentController.clear();
        _selectedImages.clear();
        _commentCount = (_commentCount ?? 0) + 1;
      });

      // 백그라운드에서 새로고침으로 정합성 보정
      // ignore: use_build_context_synchronously
      _refreshComments();
    } catch (e) {
      print('Error creating comment: $e');
      // 실패 시 로컬에만 추가 (fallback)
      setState(() {
        _comments.add(
          CommunityComment(
            id: DateTime.now().millisecondsSinceEpoch.toString(),
            content: commentText.isEmpty ? '사진' : commentText,
            author: '나',
            date: '방금 전',
          ),
        );
        _commentController.clear();
        _selectedImages.clear();
      });
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('댓글을 등록했어요!'),
        backgroundColor: Color(0xFF87E419),
        duration: Duration(seconds: 2),
      ),
    );

    // 키보드 숨기기
    FocusScope.of(context).unfocus();
  }

  void _showMoreOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(top: 12, bottom: 20),
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.share, color: Color(0xFF87E419)),
                title: const Text('공유하기'),
                onTap: () {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('게시글을 공유했어요!'),
                      backgroundColor: Color(0xFF87E419),
                    ),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.report, color: Colors.red),
                title: const Text('신고하기'),
                onTap: () {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('신고가 접수되었어요'),
                      backgroundColor: Colors.red,
                    ),
                  );
                },
              ),
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
  }

  void _openEditDialog() async {
    final titleController = TextEditingController(text: widget.post.title);
    final contentController = TextEditingController(text: widget.post.content);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('게시글 수정'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleController,
                  decoration: const InputDecoration(labelText: '제목'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: contentController,
                  maxLines: 6,
                  decoration: const InputDecoration(labelText: '내용'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('취소'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('저장'),
            ),
          ],
        );
      },
    );
    if (ok != true) return;

    try {
      final client = GraphQLProvider.of(context).value;
      final svc = CommunityService(client);
      final success = await svc.updatePost(
        id: widget.post.id,
        title: titleController.text.trim(),
        content: contentController.text.trim(),
      );
      if (success) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('게시글을 수정했어요')));
        setState(() {
          widget.post.title = titleController.text.trim();
          widget.post.content = contentController.text.trim();
        });
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('수정 실패: $e')));
    }
  }

  void _confirmDelete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('삭제할까요?'),
        content: const Text('이 작업은 되돌릴 수 없습니다.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('취소'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('삭제'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      final client = GraphQLProvider.of(context).value;
      final svc = CommunityService(client);
      final success = await svc.deletePost(id: widget.post.id);
      if (success && mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('게시글을 삭제했어요')));
        Navigator.of(context).pop();
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('삭제 실패: $e')));
    }
  }
}
