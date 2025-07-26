import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../models/post.dart';
import '../widgets/post_card.dart';

class PostDetailPage extends StatefulWidget {
  final Post post;

  const PostDetailPage({super.key, required this.post});

  @override
  State<PostDetailPage> createState() => _PostDetailPageState();
}

class _PostDetailPageState extends State<PostDetailPage> {
  final TextEditingController _replyController = TextEditingController();
  final FocusNode _replyFocusNode = FocusNode();
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  List<Post> _replies = [];
  bool _isLoadingReplies = false;
  bool _isSubmittingReply = false;

  @override
  void initState() {
    super.initState();
    _loadReplies();
  }

  @override
  void dispose() {
    _replyController.dispose();
    _replyFocusNode.dispose();
    super.dispose();
  }

  Future<void> _loadReplies() async {
    setState(() {
      _isLoadingReplies = true;
    });

    try {
      // TODO: 실제 API 호출로 댓글 로드
      // widget.post.id에 대한 댓글들을 가져옴 (parentId == widget.post.id)
      await Future.delayed(const Duration(milliseconds: 500));

      final dummyReplies = [
        Post(
          id: 'reply1_${widget.post.id}',
          parentId: widget.post.id, // 부모 포스트 ID
          username: 'SFWDDil',
          userHandle: '@SFWDDil',
          userAvatar:
              'https://images.unsplash.com/photo-1472099645785-5658abf4ff4e?w=200&q=80',
          content:
              '왜니다 앉으로도 어어부들의 업청을 자로든 줄튼전이든 지는 먹이 없솜 성자이 없거든요. 지쿠 액가 가겨쳐 칼로 썽는데 도 썻시 핫보가 아닌니다. 진얘얘요.\n\n그럴 이먼.',
          likes: 2,
          comments: 1,
          shares: 0,
          views: 139,
          timestamp: DateTime.now().subtract(const Duration(hours: 2)),
          isLiked: false,
          replyKeyList: [],
        ),
        Post(
          id: 'reply2_${widget.post.id}',
          parentId: 'reply1_${widget.post.id}',
          username: 'mon star',
          userHandle: '@monstar2003',
          userAvatar:
              'https://images.unsplash.com/photo-1494790108755-2616b612b47c?w=200&q=80',
          content: '예로부터 맞쏘이 옷먾 정이 맞았다. 좋았냐누들 좋리는 남차가 있는 집은 양할 수 없어...',
          likes: 8,
          comments: 3,
          shares: 0,
          views: 5500,
          timestamp: DateTime.now().subtract(const Duration(minutes: 35)),
          isLiked: false,
          replyKeyList: [],
        ),
        Post(
          id: 'reply3_${widget.post.id}',
          parentId: widget.post.id,
          username: '강시가딘 ㅂㅊ',
          userHandle: '@Hwang83758732',
          userAvatar:
              'https://images.unsplash.com/photo-1535713875002-d1d0cf377fde?w=200&q=80',
          content:
              '기 넘이 행뵉을 바로는 놓늠애낸 냑억금이 훨 컬저닌 처편얇신니.\n넙들치 짯니즌는 엏년띤 크그 럭가가 가니댓같읍 징곡를 님리괸 누읍른깨 싀응 늄들있 깨쉬러컸듯미 치낄 홅볃이 잉쯩하싸낸,\n이져니 곦리들은 크팅향가진 힐이 폽혹조얻가',
          likes: 19,
          comments: 1,
          shares: 0,
          views: 2100,
          timestamp: DateTime.now().subtract(const Duration(hours: 1)),
          isLiked: false,
          replyKeyList: [],
        ),
        Post(
          id: 'reply4_${widget.post.id}',
          parentId: widget.post.id,
          username: '아정된 개드덱',
          userHandle: '@jefferson0079',
          userAvatar:
              'https://images.unsplash.com/photo-1500648767791-00dcc994a43e?w=200&q=80',
          content:
              '넛이 좊 ㅅㄴ5가 보고 자가는 저쩝게 못 살아 봐앙이 튀불리는ㅅ 가기들이 없넷부긂중요. 아 포우민 보치며, 게씨들 된업음슴 태그 돕리!\n\n하로고 니씨 지밀야이잣? 시겝응...',
          likes: 24,
          comments: 0,
          shares: 0,
          views: 1900,
          timestamp: DateTime.now().subtract(const Duration(minutes: 10)),
          isLiked: false,
          replyKeyList: [],
        ),
        Post(
          id: 'reply5_${widget.post.id}',
          parentId: widget.post.id,
          username: '캉ㅇㅏ1긷딘ㅇㅂㅊ',
          userHandle: '@jaeesung39300',
          userAvatar:
              'https://images.unsplash.com/photo-1535713875002-d1d0cf377fde?w=200&q=80',
          content: '와............',
          likes: 0,
          comments: 0,
          shares: 0,
          views: 190,
          timestamp: DateTime.now().subtract(const Duration(minutes: 1)),
          isLiked: false,
          replyKeyList: [],
        ),
      ];

      if (mounted) {
        setState(() {
          _replies = dummyReplies;
          _isLoadingReplies = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoadingReplies = false;
        });
      }
      print('댓글 로드 실패: $e');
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
                    backgroundImage: widget.post.userAvatar.isNotEmpty
                        ? CachedNetworkImageProvider(widget.post.userAvatar)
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
                                text: widget.post.username,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontFamily: 'Roboto Mono',
                                ),
                              ),
                              TextSpan(
                                text:
                                    ' ${widget.post.userHandle} · ${widget.post.timeAgo}',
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
                          widget.post.content,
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
                          hintText: '${widget.post.username}님에게 답글',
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
      // TODO: 실제 API 호출로 댓글 전송
      await Future.delayed(const Duration(milliseconds: 500));

      final newReply = Post(
        id: 'new_reply_${DateTime.now().millisecondsSinceEpoch}',
        parentId: widget.post.id, // 부모 포스트 ID
        username: '내 이름', // 실제로는 현재 사용자 정보
        userHandle: '@my_handle',
        userAvatar:
            'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=200&q=80',
        content: _replyController.text.trim(),
        likes: 0,
        comments: 0,
        shares: 0,
        views: 0,
        timestamp: DateTime.now(),
        isLiked: false,
        replyKeyList: [],
      );

      if (mounted) {
        setState(() {
          _replies.insert(0, newReply);
          _replyController.clear();
          _isSubmittingReply = false;
        });
        Navigator.pop(context); // 바텀시트 닫기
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
          const SnackBar(
            content: Text('댓글 전송에 실패했습니다. 다시 시도해주세요.'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Widget _replyCard(Post reply) {
    return PostCard(
      post: reply,
      type: PostType.reply,
      onLike: _handleReplyLike,
      onComment: _handleReplyComment,
      onRetweet: _handleReplyRetweet,
      onShare: _handleReplyShare,
      backgroundColor: Colors.white,
    );
  }

  Widget _mainPostCard() {
    return PostCard(
      post: widget.post,
      type: PostType.detail,
      onLike: _handlePostLike,
      onComment: _handlePostComment,
      onRetweet: _handlePostRetweet,
      onShare: _handlePostShare,
      backgroundColor: Colors.white,
    );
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
      final replyIndex = _replies.indexWhere((r) => r.id == replyId);
      if (replyIndex != -1) {
        final reply = _replies[replyIndex];
        reply.isLiked = !reply.isLiked;
        reply.likes += reply.isLiked ? 1 : -1;
      }
    });
  }

  void _handleReplyComment(String replyId) {
    // TODO: 답글에 답글 처리 (답글의 답글)
    final reply = _replies.firstWhere((r) => r.id == replyId);
    Navigator.of(context).push(
      MaterialPageRoute(builder: (context) => PostDetailPage(post: reply)),
    );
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
        slivers: [
          // 앱바
          SliverAppBar(
            pinned: true,
            title: const Text(
              '트윗',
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
        ],
      ),
    );
  }
}
