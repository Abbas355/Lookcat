import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../models/post.dart';
import '../widgets/post_card.dart';
import 'package:lookcat_flutter/services/graphql_service.dart';

class PostDetailPage extends StatefulWidget {
  final Post post;
  final String? scrollToReplyId; // 초기에 스크롤할 댓글 ID

  const PostDetailPage({super.key, required this.post, this.scrollToReplyId});

  @override
  State<PostDetailPage> createState() => _PostDetailPageState();
}

class _PostDetailPageState extends State<PostDetailPage> {
  final TextEditingController _replyController = TextEditingController();
  final FocusNode _replyFocusNode = FocusNode();
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final GraphQLService _graphqlService = GraphQLService();
  final ScrollController _scrollController = ScrollController();

  List<Post> _replies = [];
  bool _isLoadingReplies = false;
  bool _isSubmittingReply = false;
  final Map<String, GlobalKey> _replyKeys = {};

  late Post _mainPost; // 원본 포스트 (항상 맨 위)
  String? _scrollToReplyId; // 스크롤할 댓글 ID

  @override
  void initState() {
    super.initState();
    _initializeMainPost();
  }

  Future<void> _initializeMainPost() async {
    // 댓글을 클릭한 경우 원본 포스트를 로드
    if (widget.post.isReply && widget.post.parentID != null) {
      try {
        final parentPost = await _graphqlService.fetchPost(
          postID: widget.post.parentID!,
        );
        if (parentPost != null && mounted) {
          setState(() {
            _mainPost = parentPost;
            _scrollToReplyId = widget.scrollToReplyId ?? widget.post.postID;
          });
          _loadReplies();
        }
      } catch (e) {
        print('원본 포스트 로드 실패: $e');
        if (mounted) {
          setState(() {
            _mainPost = widget.post;
            _scrollToReplyId = widget.scrollToReplyId;
          });
          _loadReplies();
        }
      }
    } else {
      // 일반 포스트인 경우 그대로 사용
      _mainPost = widget.post;
      _scrollToReplyId = widget.scrollToReplyId;
      _loadReplies();
    }
  }

  @override
  void dispose() {
    _replyController.dispose();
    _replyFocusNode.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadReplies() async {
    setState(() {
      _isLoadingReplies = true;
    });

    try {
      print('Loading comments for postID: ${_mainPost.postID}');

      // GraphQL로 실제 댓글 데이터 가져오기
      final replies = await _graphqlService.fetchComments(
        parentID: _mainPost.postID,
        count: 50, // 최대 50개의 댓글
      );

      print('Loaded ${replies.length} replies');

      if (mounted) {
        setState(() {
          _replies = replies;
          _isLoadingReplies = false;
        });

        // 초기 스크롤 위치 설정
        if (_scrollToReplyId != null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _scrollToReply(_scrollToReplyId!);
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoadingReplies = false;
        });
      }
      print('댓글 로드 실패: $e');

      // 에러 발생 시 사용자에게 알림
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('댓글을 불러오는데 실패했습니다: $e'),
            backgroundColor: Colors.red,
            action: SnackBarAction(label: '다시 시도', onPressed: _loadReplies),
          ),
        );
      }
    }
  }

  Widget _floatingActionButton() {
    return FloatingActionButton(
      backgroundColor: const Color(0xFF87E419),
      onPressed: () {
        _showReplyBottomSheet();
      },
      child: const Icon(Icons.add, color: Colors.white),
    );
  }

  void _showReplyBottomSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _buildReplyBottomSheet(),
    );
  }

  Widget _buildReplyBottomSheet() {
    return Container(
      height: MediaQuery.of(context).size.height * 0.75,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(20),
          topRight: Radius.circular(20),
        ),
      ),
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: Column(
          children: [
            // 핸들 바
            Container(
              margin: const EdgeInsets.only(top: 8),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),

            // 헤더
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text(
                      '취소',
                      style: TextStyle(color: Colors.grey),
                    ),
                  ),
                  const Spacer(),
                  const Text(
                    '트윗에 답글 달기',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'Roboto Mono',
                    ),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: _isSubmittingReply ? null : _submitReply,
                    child: _isSubmittingReply
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text(
                            '답글',
                            style: TextStyle(
                              color: Color(0xFF87E419),
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                  ),
                ],
              ),
            ),

            const Divider(height: 1),

            // 원본 포스트 (축약된 형태)
            Container(
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 20,
                    backgroundImage: _mainPost.userAvatar.isNotEmpty
                        ? CachedNetworkImageProvider(_mainPost.userAvatar)
                        : null,
                    backgroundColor: Colors.grey[300],
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        RichText(
                          text: TextSpan(
                            style: const TextStyle(color: Colors.black),
                            children: [
                              TextSpan(
                                text: _mainPost.username,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontFamily: 'Roboto Mono',
                                ),
                              ),
                              TextSpan(
                                text:
                                    ' ${_mainPost.userHandle} · ${_mainPost.timeAgo}',
                                style: TextStyle(
                                  color: Colors.grey[600],
                                  fontFamily: 'Roboto Mono',
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _mainPost.content,
                          style: const TextStyle(
                            fontSize: 15,
                            height: 1.4,
                            fontFamily: 'Roboto Mono',
                          ),
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // 답글 입력 영역
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const CircleAvatar(
                      radius: 20,
                      backgroundImage: CachedNetworkImageProvider(
                        'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=200&q=80',
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: _replyController,
                        focusNode: _replyFocusNode,
                        maxLines: null,
                        style: const TextStyle(
                          fontSize: 16,
                          fontFamily: 'Roboto Mono',
                        ),
                        decoration: InputDecoration(
                          hintText: '${_mainPost.username}님에게 답글',
                          hintStyle: TextStyle(
                            color: Colors.grey[500],
                            fontFamily: 'Roboto Mono',
                          ),
                          border: InputBorder.none,
                        ),
                        autofocus: true,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _submitReply() async {
    if (_replyController.text.trim().isEmpty) return;

    setState(() {
      _isSubmittingReply = true;
    });

    try {
      print('Submitting reply to postID: ${_mainPost.postID}');

      // GraphQL로 실제 댓글 생성
      final result = await _graphqlService.createPost(
        content: _replyController.text.trim(),
        parentID: _mainPost.postID, // 부모 포스트 ID 설정
        userType: "user",
      );

      if (result != null) {
        print('Reply created successfully: ${result['postID']}');

        // 댓글 목록 새로고침
        await _loadReplies();

        if (mounted) {
          setState(() {
            _replyController.clear();
            _isSubmittingReply = false;
          });
          Navigator.pop(context); // 바텀시트 닫기

          // 성공 메시지
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('댓글이 작성되었습니다.'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } else {
        throw Exception('댓글 작성에 실패했습니다.');
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isSubmittingReply = false;
        });
      }
      print('댓글 전송 실패: $e');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('댓글 전송에 실패했습니다: $e'),
            backgroundColor: Colors.red,
            action: SnackBarAction(label: '다시 시도', onPressed: _submitReply),
          ),
        );
      }
    }
  }

  Widget _replyCard(Post reply) {
    // 각 댓글에 고유한 GlobalKey 할당
    _replyKeys[reply.postID] ??= GlobalKey();

    return Container(
      key: _replyKeys[reply.postID],
      child: PostCard(
        post: reply,
        type: PostType.reply,
        onLike: _handleReplyLike,
        onComment: _handleReplyComment,
        onRetweet: _handleReplyRetweet,
        onShare: _handleReplyShare,
        backgroundColor: Colors.white,
      ),
    );
  }

  Widget _mainPostCard() {
    return PostCard(
      post: _mainPost,
      type: PostType.detail,
      onLike: _handlePostLike,
      onComment: _handlePostComment,
      onRetweet: _handlePostRetweet,
      onShare: _handlePostShare,
      backgroundColor: Colors.white,
    );
  }

  void _scrollToReply(String replyId) {
    final targetKey = _replyKeys[replyId];
    final context = targetKey?.currentContext;
    if (context != null) {
      // RenderBox를 사용해 정확한 위치 계산
      final RenderBox renderBox = context.findRenderObject() as RenderBox;
      final position = renderBox.localToGlobal(Offset.zero);
      final scrollOffset = _scrollController.offset;

      // 댓글이 화면 상단에서 100픽셀 아래에 오도록 계산
      final targetScrollOffset = scrollOffset + position.dy - 100;

      _scrollController.animateTo(
        targetScrollOffset.clamp(
          _scrollController.position.minScrollExtent,
          _scrollController.position.maxScrollExtent,
        ),
        duration: const Duration(milliseconds: 800),
        curve: Curves.easeInOut,
      );
    }
  }

  void _handlePostLike(String postId) {
    // TODO: 포스트 좋아요 처리
    print('Post like: $postId');
  }

  void _handlePostComment(String postId) {
    _showReplyBottomSheet();
  }

  void _handlePostRetweet(String postId) {
    // TODO: 리트윗 처리
    print('Post retweet: $postId');
  }

  void _handlePostShare(String postId) {
    // TODO: 공유 처리
    print('Post share: $postId');
  }

  void _handleReplyLike(String replyId) {
    setState(() {
      final replyIndex = _replies.indexWhere((r) => r.postID == replyId);
      if (replyIndex != -1) {
        final reply = _replies[replyIndex];
        reply.isLiked = !reply.isLiked;
        reply.likes += reply.isLiked ? 1 : -1;
      }
    });
  }

  void _handleReplyComment(String replyId) {
    // 댓글 버튼 클릭 시 답글 작성창 열기
    _showReplyBottomSheet();
  }

  void _handleReplyRetweet(String replyId) {
    // TODO: 답글 리트윗 처리
    print('Reply retweet: $replyId');
  }

  void _handleReplyShare(String replyId) {
    // TODO: 답글 공유 처리
    print('Reply share: $replyId');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: Colors.white,
      floatingActionButton: _floatingActionButton(),
      body: CustomScrollView(
        controller: _scrollController,
        slivers: [
          // 앱바
          SliverAppBar(
            pinned: true,
            title: const Text(
              '게시글',
              style: TextStyle(
                color: Colors.black,
                fontWeight: FontWeight.bold,
                fontFamily: 'Roboto Mono',
              ),
            ),
            leading: IconButton(
              icon: const Icon(Icons.arrow_back, color: Colors.black),
              onPressed: () => Navigator.of(context).pop(),
            ),
            backgroundColor: Colors.white,
            elevation: 0,
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(1),
              child: Container(height: 1, color: Colors.grey[200]),
            ),
          ),

          // 메인 포스트
          SliverToBoxAdapter(child: _mainPostCard()),

          // 구분선
          SliverToBoxAdapter(
            child: Container(height: 6, color: Colors.grey[100]),
          ),

          // 댓글 리스트
          if (_isLoadingReplies)
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: Center(
                  child: CircularProgressIndicator(color: Color(0xFF87E419)),
                ),
              ),
            )
          else if (_replies.isEmpty)
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: Center(
                  child: Text(
                    '아직 댓글이 없습니다.\n첫 번째 댓글을 남겨보세요!',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.grey,
                      fontSize: 16,
                      fontFamily: 'Roboto Mono',
                    ),
                  ),
                ),
              ),
            )
          else
            SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, index) => _replyCard(_replies[index]),
                childCount: _replies.length,
              ),
            ),

          // 더미 공간 - 스크롤을 길게 만들기 위함
          SliverToBoxAdapter(
            child: Container(
              height: MediaQuery.of(context).size.height * 1.5, // 화면 높이의 1.5배
              color: Colors.transparent,
            ),
          ),
        ],
      ),
    );
  }
}
