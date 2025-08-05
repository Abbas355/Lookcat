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
  final GraphQLService _graphqlService = GraphQLService();

  List<Post> _replies = [];
  bool _isLoadingReplies = true;
  bool _isSubmittingReply = false;

  Post? _mainPost; // 현재 포커싱된 포스트
  Post? _parentPost; // 바로 위 부모 (있다면)
  List<Post> _ancestorChain = []; // origin부터 현재까지 chain

  bool _expandedReplies = false; // show more 상태

  final Map<String, Post> _postCache = {}; // 간단 캐시 (ancestor 중복 fetch 방지)

  @override
  void initState() {
    super.initState();
    _initializeMainPost(widget.post);
  }

  Future<void> _initializeMainPost(Post basePost) async {
    print('[init] initializing focus for post ${basePost.postID}');
    setState(() {
      _mainPost = basePost;
      _isLoadingReplies = true;
      _expandedReplies = false;
    });

    // ancestor chain 로드 (origin부터 basePost까지)
    _ancestorChain = await _loadAncestorChain(basePost.postID);
    _parentPost = _ancestorChain.length >= 2
        ? _ancestorChain[_ancestorChain.length - 2]
        : null;

    // 댓글 로드 (직계)
    await _loadReplies();
  }

  @override
  void dispose() {
    _replyController.dispose();
    _replyFocusNode.dispose();
    super.dispose();
  }

  Future<void> _loadReplies() async {
    if (_mainPost == null) return;

    setState(() {
      _isLoadingReplies = true;
    });

    try {
      print('[_loadReplies] Fetching direct replies for ${_mainPost!.postID}');
      final replies = await _graphqlService.fetchComments(
        parentID: _mainPost!.postID,
        count: 50,
      );
      print('[loadReplies] got ${replies.length} replies');

      if (mounted) {
        setState(() {
          _replies = replies;
          _isLoadingReplies = false;
        });
      }
    } catch (e) {
      print('[_loadReplies] failed to load replies: $e');
      if (mounted) {
        setState(() {
          _isLoadingReplies = false;
        });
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

  Future<List<Post>> _loadAncestorChain(String postID) async {
    List<Post> chain = [];
    String? currentID = postID;
    int depthLimit = 10; // 너무 깊어지지 않도록
    while (currentID != null && depthLimit-- > 0) {
      if (_postCache.containsKey(currentID)) {
        final cached = _postCache[currentID]!;
        chain.insert(0, cached);
        currentID = cached.parentID;
        continue;
      }

      try {
        final post = await _graphqlService.fetchPost(postID: currentID);
        print("@@@@ ${post?.profileImg}");
        if (post == null) break;
        _postCache[currentID] = post;
        chain.insert(0, post);
        currentID = post.parentID;
      } catch (e) {
        print('[ancestorChain] failed fetching $currentID: $e');
        break;
      }
    }
    print('[ancestorChain] chain length ${chain.length} for $postID');
    return chain;
  }

  Future<void> _submitReply() async {
    if (_replyController.text.trim().isEmpty || _mainPost == null) return;

    setState(() {
      _isSubmittingReply = true;
    });

    try {
      print('[submitReply] creating reply to ${_mainPost!.postID}');
      final result = await _graphqlService.createPost(
        content: _replyController.text.trim(),
        parentID: _mainPost!.postID,
        userType: "user",
      );

      if (result != null) {
        print('[submitReply] success: ${result['postID']}');
        await _loadReplies();
        if (mounted) {
          setState(() {
            _replyController.clear();
            _isSubmittingReply = false;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('댓글이 작성되었습니다.'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } else {
        throw Exception('댓글 작성 실패 (null 결과)');
      }
    } catch (e) {
      print('[submitReply] error: $e');
      if (mounted) {
        setState(() {
          _isSubmittingReply = false;
        });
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
                        ? '${_mainPost!.nickname}님에게 답글'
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

  Widget _mainPostCard() {
    return PostCard(
      post: _mainPost!,
      type: PostType.detail,
      onLike: _handlePostLike,
      onComment: _handlePostComment,
      onRetweet: _handlePostRetweet,
      onShare: _handlePostShare,
      onDelete: _handlePostDelete,
      backgroundColor: Colors.white,
    );
  }

  Widget _parentPostCard() {
    return PostCard(
      post: _parentPost!,
      type: PostType.detail,
      onLike: _handlePostLike,
      onComment: _handlePostComment,
      onRetweet: _handlePostRetweet,
      onShare: _handlePostShare,
      onDelete: _handlePostDelete,
      backgroundColor: Colors.white,
    );
  }

  Widget _replyCard(Post reply) {
    return Container(
      child: PostCard(
        post: reply,
        type: PostType.reply,
        onLike: _handleReplyLike,
        onComment: _handleReplyComment,
        onRetweet: _handleReplyRetweet,
        onShare: _handleReplyShare,
        onDelete: _handleReplyDelete,
        backgroundColor: Colors.white,
      ),
    );
  }

  Widget _replyCardWithTap(Post reply) {
    return GestureDetector(
      onTap: () => _onReplyTapped(reply),
      child: _replyCard(reply),
    );
  }

  Future<void> _onReplyTapped(Post reply) async {
    // reply를 새 포커싱으로, ancestor chain 재로딩
    await _initializeMainPost(reply);
    // optional: scrollToReplyId 처리하거나.. 필요하면 추가
  }

  // 메인 포스트 좋아요 처리
  Future<void> _handlePostLike(String postId) async {
    if (_mainPost == null) return;

    try {
      // 낙관적 업데이트
      setState(() {
        _mainPost!.isLiked = !_mainPost!.isLiked;
        _mainPost!.likes += _mainPost!.isLiked ? 1 : -1;
      });

      // 서버 API 호출
      if (_mainPost!.isLiked) {
        await _graphqlService.likePost(postID: postId);
      } else {
        await _graphqlService.unlikePost(postID: postId);
      }
    } catch (e) {
      // 실패 시 롤백
      setState(() {
        _mainPost!.isLiked = !_mainPost!.isLiked;
        _mainPost!.likes += _mainPost!.isLiked ? 1 : -1;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('좋아요 처리에 실패했습니다: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _handlePostComment(String postId) {
    _replyFocusNode.requestFocus();
  }

  // 메인 포스트 리트윗 처리
  Future<void> _handlePostRetweet(String postId) async {
    if (_mainPost == null) return;

    try {
      // 낙관적 업데이트
      setState(() {
        _mainPost!.isRetweeted = !_mainPost!.isRetweeted;
        _mainPost!.shares += _mainPost!.isRetweeted ? 1 : -1;
      });

      // 서버 API 호출
      if (_mainPost!.isRetweeted) {
        await _graphqlService.repostPost(postID: postId);
      } else {
        await _graphqlService.unrepostPost(postID: postId);
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_mainPost!.isRetweeted ? '리트윗했습니다!' : '리트윗을 취소했습니다!'),
          backgroundColor: const Color(0xFF87E419),
        ),
      );
    } catch (e) {
      // 실패 시 롤백
      setState(() {
        _mainPost!.isRetweeted = !_mainPost!.isRetweeted;
        _mainPost!.shares += _mainPost!.isRetweeted ? 1 : -1;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('리트윗 처리에 실패했습니다: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _handlePostShare(String postId) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('공유 기능은 준비 중입니다.'),
        backgroundColor: Color(0xFF87E419),
      ),
    );
  }

  // 댓글 좋아요 처리
  Future<void> _handleReplyLike(String replyId) async {
    try {
      final idx = _replies.indexWhere((r) => r.postID == replyId);
      if (idx == -1) return;

      final reply = _replies[idx];

      // 낙관적 업데이트
      setState(() {
        reply.isLiked = !reply.isLiked;
        reply.likes += reply.isLiked ? 1 : -1;
      });

      // 서버 API 호출
      if (reply.isLiked) {
        await _graphqlService.likePost(postID: replyId);
      } else {
        await _graphqlService.unlikePost(postID: replyId);
      }
    } catch (e) {
      // 실패 시 롤백
      final idx = _replies.indexWhere((r) => r.postID == replyId);
      if (idx != -1) {
        final reply = _replies[idx];
        setState(() {
          reply.isLiked = !reply.isLiked;
          reply.likes += reply.isLiked ? 1 : -1;
        });
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('좋아요 처리에 실패했습니다: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _handleReplyComment(String replyId) {
    _replyFocusNode.requestFocus();
  }

  // 댓글 리트윗 처리
  Future<void> _handleReplyRetweet(String replyId) async {
    try {
      final idx = _replies.indexWhere((r) => r.postID == replyId);
      if (idx == -1) return;

      final reply = _replies[idx];

      // 낙관적 업데이트
      setState(() {
        reply.isRetweeted = !reply.isRetweeted;
        reply.shares += reply.isRetweeted ? 1 : -1;
      });

      // 서버 API 호출
      if (reply.isRetweeted) {
        await _graphqlService.repostPost(postID: replyId);
      } else {
        await _graphqlService.unrepostPost(postID: replyId);
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(reply.isRetweeted ? '리트윗했습니다!' : '리트윗을 취소했습니다!'),
          backgroundColor: const Color(0xFF87E419),
        ),
      );
    } catch (e) {
      // 실패 시 롤백
      final idx = _replies.indexWhere((r) => r.postID == replyId);
      if (idx != -1) {
        final reply = _replies[idx];
        setState(() {
          reply.isRetweeted = !reply.isRetweeted;
          reply.shares += reply.isRetweeted ? 1 : -1;
        });
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('리트윗 처리에 실패했습니다: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _handleReplyShare(String replyId) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('공유 기능은 준비 중입니다.'),
        backgroundColor: Color(0xFF87E419),
      ),
    );
  }

  void _handlePostDelete(String postId) {
    print('Post delete: $postId');
  }

  void _handleReplyDelete(String replyId) {
    print('Reply delete: $replyId');
  }

  Widget _buildBreadcrumb() {
    if (_ancestorChain.isEmpty) return const SizedBox.shrink();
    final labels = _ancestorChain.map((p) => p.nickname).toList();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (int i = 0; i < labels.length; i++) ...[
              Text(
                labels[i],
                style: const TextStyle(fontFamily: 'Roboto Mono', fontSize: 12),
              ),
              if (i != labels.length - 1)
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 4),
                  child: Icon(Icons.chevron_right, size: 14),
                ),
            ],
          ],
        ),
      ),
    );
  }

  List<Widget> _buildSimpleRepliesList() {
    List<Widget> slivers = [];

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

    // Show more / less control
    if (_replies.length > 2) {
      slivers.add(
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Align(
              alignment: Alignment.centerLeft,
              child: GestureDetector(
                onTap: () {
                  setState(() {
                    _expandedReplies = !_expandedReplies;
                  });
                },
                child: Text(
                  _expandedReplies ? 'Show less' : 'Show more',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    decoration: TextDecoration.underline,
                    fontFamily: 'Roboto Mono',
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    final repliesToShow = (_expandedReplies || _replies.length <= 2)
        ? _replies
        : _replies.take(2).toList();

    slivers.add(
      SliverList(
        delegate: SliverChildBuilderDelegate(
          (context, index) => _replyCardWithTap(repliesToShow[index]),
          childCount: repliesToShow.length,
        ),
      ),
    );

    return slivers;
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
          backgroundColor: Colors.white,
          foregroundColor: Colors.black,
          elevation: 0,
        ),
        body: const Center(
          child: CircularProgressIndicator(color: Color(0xFF87E419)),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.white,
      resizeToAvoidBottomInset: true,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            title: const Text(
              '댓글',
              style: TextStyle(fontFamily: 'Roboto Mono'),
            ),
            pinned: true,
            backgroundColor: Colors.white,
            foregroundColor: Colors.black,
            elevation: 0,
          ),

          // breadcrumb (origin → ... → focus)
          SliverToBoxAdapter(child: _buildBreadcrumb()),

          // 부모 포스트 (있다면)
          if (_parentPost != null) ...[
            SliverToBoxAdapter(child: _parentPostCard()),
            SliverToBoxAdapter(
              child: Container(height: 1, color: Colors.grey[300]),
            ),
          ],

          // 메인 포스트 (포커싱된 것)
          SliverToBoxAdapter(child: _mainPostCard()),

          // 입력
          SliverToBoxAdapter(child: _simpleReplyInput()),

          // 구분
          SliverToBoxAdapter(
            child: Container(height: 6, color: Colors.grey[100]),
          ),

          // 댓글 리스트
          ..._buildSimpleRepliesList(),

          // 여유공간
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
}
