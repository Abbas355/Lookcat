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

  Post? _mainPost; // nullable로 변경
  String? _scrollToReplyId;
  String? _activeReplyId; // 현재 답글 작성 중인 댓글 ID

  @override
  void initState() {
    super.initState();
    _initializeMainPost();
  }

  Future<void> _initializeMainPost() async {
    print('[_initializeMainPost] Starting initialization');
    print('[_initializeMainPost] Widget post ID: ${widget.post.postID}');
    print('[_initializeMainPost] Widget post isReply: ${widget.post.isReply}');
    print(
      '[_initializeMainPost] Widget post parentID: ${widget.post.parentID}',
    );

    // 댓글을 클릭한 경우 무조건 부모 포스트를 메인으로 설정
    if (widget.post.isReply && widget.post.parentID != null) {
      print(
        '[_initializeMainPost] Loading parent post: ${widget.post.parentID}',
      );
      try {
        final parentPost = await _graphqlService.fetchPost(
          postID: widget.post.parentID!,
        );
        if (parentPost != null && mounted) {
          setState(() {
            _mainPost = parentPost; // 부모 포스트를 메인으로
            _scrollToReplyId = widget.post.postID; // 클릭한 댓글로 스크롤
            // 댓글을 클릭해서 들어온 경우에만 해당 댓글에 답글 입력 필드 표시
            if (widget.scrollToReplyId != null) {
              _activeReplyId = widget.post.postID;
            }
          });
          print(
            '[_initializeMainPost] Parent post loaded: ${parentPost.postID}',
          );
          print('[_initializeMainPost] Will scroll to: ${widget.post.postID}');
          print(
            '[_initializeMainPost] Active reply ID set to: $_activeReplyId',
          );
          _loadReplies();
          return; // 성공했으면 여기서 종료
        }
      } catch (e) {
        print('[_initializeMainPost] Parent post load failed: $e');
      }
    }

    // 일반 포스트이거나 부모 로딩 실패한 경우
    setState(() {
      _mainPost = widget.post;
      _scrollToReplyId = widget.scrollToReplyId;
    });
    print(
      '[_initializeMainPost] Using current post as main: ${widget.post.postID}',
    );
    _loadReplies();
  }

  @override
  void dispose() {
    _replyController.dispose();
    _replyFocusNode.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadReplies() async {
    if (_mainPost == null) return;

    setState(() {
      _isLoadingReplies = true;
    });

    try {
      print('Loading comments for postID: ${_mainPost!.postID}');

      // GraphQL로 직접 댓글만 가져오기
      final replies = await _graphqlService.fetchComments(
        parentID: _mainPost!.postID,
        count: 50,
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

  Widget _simpleReplyInput() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: Colors.grey[200]!, width: 1)),
      ),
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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: _replyController,
                  focusNode: _replyFocusNode,
                  maxLines: null,
                  style: const TextStyle(
                    fontSize: 16,
                    fontFamily: 'Roboto Mono',
                  ),
                  decoration: InputDecoration(
                    hintText: _mainPost != null
                        ? '${_mainPost!.username}님에게 답글'
                        : '답글 작성',
                    hintStyle: TextStyle(
                      color: Colors.grey[500],
                      fontFamily: 'Roboto Mono',
                    ),
                    border: InputBorder.none,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    ElevatedButton(
                      onPressed: _isSubmittingReply ? null : _submitReply,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF87E419),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 8,
                        ),
                      ),
                      child: _isSubmittingReply
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text(
                              '답글',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontFamily: 'Roboto Mono',
                              ),
                            ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _submitReply() async {
    if (_replyController.text.trim().isEmpty || _mainPost == null) return;

    setState(() {
      _isSubmittingReply = true;
    });

    try {
      print('Submitting reply to postID: ${_mainPost!.postID}');

      // GraphQL로 실제 댓글 생성
      final result = await _graphqlService.createPost(
        content: _replyController.text.trim(),
        parentID: _mainPost!.postID, // 부모 포스트 ID 설정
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
      post: _mainPost!,
      type: PostType.detail,
      onLike: _handlePostLike,
      onComment: _handlePostComment,
      onRetweet: _handlePostRetweet,
      onShare: _handlePostShare,
      backgroundColor: Colors.white,
    );
  }

  void _scrollToReply(String replyId) {
    print('[_scrollToReply] Scrolling to reply: $replyId');

    final targetKey = _replyKeys[replyId];
    final context = targetKey?.currentContext;

    if (context != null) {
      // 간단한 스크롤
      Future.delayed(const Duration(milliseconds: 100), () {
        final currentContext = targetKey?.currentContext;
        if (currentContext != null) {
          Scrollable.ensureVisible(
            currentContext,
            duration: const Duration(milliseconds: 600),
            curve: Curves.easeInOut,
            alignment: 0.1,
          );
        }
      });
    } else {
      print('[_scrollToReply] Context not found, retrying...');
      // 한 번만 재시도
      Future.delayed(const Duration(milliseconds: 300), () {
        final retryKey = _replyKeys[replyId];
        if (retryKey?.currentContext != null) {
          Scrollable.ensureVisible(
            retryKey!.currentContext!,
            duration: const Duration(milliseconds: 600),
            curve: Curves.easeInOut,
            alignment: 0.1,
          );
        }
      });
    }
  }

  void _handlePostLike(String postId) {
    // TODO: 포스트 좋아요 처리
    print('Post like: $postId');
  }

  void _handlePostComment(String postId) {
    // 메인 포스트 아래 답글 입력 필드로 포커스 이동
    setState(() {
      _activeReplyId = null; // 다른 답글 입력 필드는 닫기
    });
    _replyFocusNode.requestFocus();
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
    // 답글 입력 필드를 해당 댓글 아래에 표시
    setState(() {
      if (_activeReplyId == replyId) {
        _activeReplyId = null; // 이미 열려있으면 닫기
      } else {
        _activeReplyId = replyId; // 새로 열기
      }
      _replyController.clear();
    });

    // 답글 입력 필드가 열렸으면 포커스
    if (_activeReplyId == replyId) {
      Future.delayed(const Duration(milliseconds: 100), () {
        _replyFocusNode.requestFocus();
      });
    }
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
    if (_mainPost == null) {
      return Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          title: const Text('게시글'),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.black),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ),
        body: const Center(
          child: CircularProgressIndicator(color: Color(0xFF87E419)),
        ),
      );
    }

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: Colors.white,
      resizeToAvoidBottomInset: true,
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

          // 답글 입력 필드 (댓글 클릭으로 들어온 경우가 아닐 때만 표시)
          if (_activeReplyId == null)
            SliverToBoxAdapter(child: _simpleReplyInput()),

          // 구분선
          SliverToBoxAdapter(
            child: Container(height: 6, color: Colors.grey[100]),
          ),

          // 댓글 리스트 (동적으로 구성)
          ..._buildDynamicRepliesList(),

          // 더미 공간
          SliverToBoxAdapter(
            child: Container(
              height: MediaQuery.of(context).size.height * 1.5,
              color: Colors.transparent,
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildDynamicRepliesList() {
    List<Widget> slivers = [];

    // 로딩 중일 때
    if (_isLoadingReplies) {
      slivers.add(
        const SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.all(32),
            child: Center(
              child: CircularProgressIndicator(color: Color(0xFF87E419)),
            ),
          ),
        ),
      );
      return slivers;
    }

    // 댓글이 없을 때
    if (_replies.isEmpty) {
      slivers.add(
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
        ),
      );
      return slivers;
    }

    // 댓글 리스트 구성
    for (int i = 0; i < _replies.length; i++) {
      final reply = _replies[i];

      // 댓글 카드 추가
      slivers.add(SliverToBoxAdapter(child: _replyCard(reply)));

      // 클릭한 댓글이면 그 아래에 답글 입력 필드 추가
      if (_activeReplyId != null && reply.postID == _activeReplyId) {
        print(
          '[_buildDynamicRepliesList] Adding reply input for: ${reply.postID}',
        );
        slivers.add(SliverToBoxAdapter(child: _replyInputForComment(reply)));
      }
    }

    print('[_buildDynamicRepliesList] Active reply ID: $_activeReplyId');
    print('[_buildDynamicRepliesList] Total slivers: ${slivers.length}');
    return slivers;
  }

  Widget _replyInputForComment(Post targetComment) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        border: Border(
          top: BorderSide(color: Colors.grey[300]!, width: 1),
          bottom: BorderSide(color: Colors.grey[300]!, width: 1),
        ),
      ),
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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: _replyController,
                  focusNode: _replyFocusNode,
                  maxLines: null,
                  style: const TextStyle(
                    fontSize: 16,
                    fontFamily: 'Roboto Mono',
                  ),
                  decoration: InputDecoration(
                    hintText: '${targetComment.username}님에게 답글',
                    hintStyle: TextStyle(
                      color: Colors.grey[500],
                      fontFamily: 'Roboto Mono',
                    ),
                    border: InputBorder.none,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    TextButton(
                      onPressed: () {
                        setState(() {
                          _activeReplyId = null;
                          _replyController.clear();
                        });
                      },
                      child: const Text(
                        '취소',
                        style: TextStyle(color: Colors.grey),
                      ),
                    ),
                    ElevatedButton(
                      onPressed: _isSubmittingReply
                          ? null
                          : () => _submitReplyToComment(targetComment),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF87E419),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 8,
                        ),
                      ),
                      child: _isSubmittingReply
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text(
                              '답글',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontFamily: 'Roboto Mono',
                              ),
                            ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _submitReplyToComment(Post targetComment) async {
    if (_replyController.text.trim().isEmpty) return;

    setState(() {
      _isSubmittingReply = true;
    });

    try {
      print('Submitting reply to commentID: ${targetComment.postID}');

      // GraphQL로 실제 댓글 생성
      final result = await _graphqlService.createPost(
        content: _replyController.text.trim(),
        parentID: targetComment.postID, // 댓글 ID 설정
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
            _activeReplyId = null; // 답글 입력 필드 닫기
          });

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
            action: SnackBarAction(
              label: '다시 시도',
              onPressed: () => _submitReplyToComment(targetComment),
            ),
          ),
        );
      }
    }
  }
}
