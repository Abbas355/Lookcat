import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../models/post.dart';
import '../models/comment.dart';
import '../widgets/post_card.dart';
import '../widgets/comment_card.dart';

class PostDetailPage extends StatefulWidget {
  final Post post;
  final Comment? originalComment; // 댓글에서 변환된 경우 원본 댓글 정보

  const PostDetailPage({super.key, required this.post, this.originalComment});

  @override
  State<PostDetailPage> createState() => _PostDetailPageState();
}

class _PostDetailPageState extends State<PostDetailPage> {
  final TextEditingController _replyController = TextEditingController();
  final FocusNode _replyFocusNode = FocusNode();
  List<Comment> _comments = [];
  bool _isLoadingComments = false;
  bool _isSubmittingReply = false;

  @override
  void initState() {
    super.initState();
    _loadComments();
  }

  @override
  void dispose() {
    _replyController.dispose();
    _replyFocusNode.dispose();
    super.dispose();
  }

  Future<void> _loadComments() async {
    setState(() {
      _isLoadingComments = true;
    });

    try {
      // TODO: 실제 API 호출로 댓글 로드
      // 임시 더미 데이터
      await Future.delayed(const Duration(milliseconds: 500));

      List<Comment> dummyComments;

      // Comment에서 변환된 Post인지 확인
      final isCommentPost = widget.originalComment != null;

      if (isCommentPost) {
        // Comment의 답글들을 로드 (parentCommentId가 현재 post.id인 댓글들)
        // 실제로는 widget.originalComment!.id에 대한 답글들을 API에서 가져와야 함
        dummyComments = [
          Comment(
            id: 'reply1_${widget.originalComment!.id}',
            postId: widget.originalComment!.postId, // 원본 포스트 ID
            parentCommentId: widget.originalComment!.id, // 부모 댓글 ID
            username: 'SFWDDil',
            userHandle: '@SFWDDil',
            userAvatar:
                'https://images.unsplash.com/photo-1472099645785-5658abf4ff4e?w=200&q=80',
            content:
                '왜니다 앉으로도 어어부들의 업청을 자로든 줄튼전이든 지는 먹이 없솜 성자이 없거든요. 지쿠 액가 가겨쳐 칼로 썽는데 도 썻시 핫보가 아닌니다. 진얘얘요.\n\n그럴 이먼.',
            likes: 2,
            replies: 0,
            timestamp: DateTime.now().subtract(const Duration(minutes: 10)),
            isLiked: false,
          ),
          Comment(
            id: 'reply2_${widget.originalComment!.id}',
            postId: widget.originalComment!.postId,
            parentCommentId: widget.originalComment!.id,
            username: '아정된 개드덱',
            userHandle: '@jefferson0079',
            userAvatar:
                'https://images.unsplash.com/photo-1500648767791-00dcc994a43e?w=200&q=80',
            content:
                '넛이 좊 ㅅㄴ5가 보고 자가는 저쩝게 못 살아 봐앙이 튀불리는ㅅ 가기들이 없넷부긂중요. 아 포우민 보치며, 게씨들 된업음슴 태그 돕리!\n\n하로고 니씨 지밀야이잣? 시겝응...',
            likes: 1,
            replies: 0,
            timestamp: DateTime.now().subtract(const Duration(minutes: 5)),
            isLiked: false,
          ),
          Comment(
            id: 'reply3_${widget.originalComment!.id}',
            postId: widget.originalComment!.postId,
            parentCommentId: widget.originalComment!.id,
            username: '캉ㅇㅏ1긷딘ㅇㅂㅊ',
            userHandle: '@jaeesung39300',
            userAvatar:
                'https://images.unsplash.com/photo-1535713875002-d1d0cf377fde?w=200&q=80',
            content: '와............',
            likes: 0,
            replies: 0,
            timestamp: DateTime.now().subtract(const Duration(minutes: 1)),
            isLiked: false,
          ),
        ];
      } else {
        // 일반 포스트의 댓글들을 로드
        dummyComments = [
          Comment(
            id: 'comment1',
            postId: widget.post.id,
            username: 'mon star',
            userHandle: '@monstar2003',
            userAvatar:
                'https://images.unsplash.com/photo-1494790108755-2616b612b47c?w=200&q=80',
            content: '예로부터 맞쏘이 옷먾 정이 맞았다. 좋았냐누들 좋리는 남차가 있는 집은 양할 수 없어...',
            likes: 8,
            replies: 3,
            timestamp: DateTime.now().subtract(const Duration(minutes: 20)),
            isLiked: false,
          ),
          Comment(
            id: 'comment2',
            postId: widget.post.id,
            username: '강시가딘 ㅂㅊ',
            userHandle: '@Hwang83758732',
            userAvatar:
                'https://images.unsplash.com/photo-1535713875002-d1d0cf377fde?w=200&q=80',
            content:
                '기 넘이 행뵉을 바로는 놓늠애낸 냑억금이 훨 컬저닌 처편얇신니.\n넙들치 짯니즌는 엏년띤 크그 럭가가 가니댓같읍 징곡를 님리괸 누읍른깨 싀응 늄들있 깨쉬러컸듯미 치낄 홅볃이 잉쯩하싸낸,\n이져니 곦리들은 크팅향가진 힐이 폽혹조얻가',
            likes: 19,
            replies: 1,
            timestamp: DateTime.now().subtract(const Duration(hours: 1)),
            isLiked: false,
          ),
        ];
      }

      if (mounted) {
        setState(() {
          _comments = dummyComments;
          _isLoadingComments = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoadingComments = false;
        });
      }
      print('댓글 로드 실패: $e');
    }
  }

  Future<void> _submitReply() async {
    if (_replyController.text.trim().isEmpty) return;

    setState(() {
      _isSubmittingReply = true;
    });

    try {
      // TODO: 실제 API 호출로 댓글 전송
      await Future.delayed(const Duration(milliseconds: 500));

      // Comment에서 변환된 Post인지 확인
      final isCommentPost = widget.originalComment != null;

      final newComment = Comment(
        id: 'new_comment_${DateTime.now().millisecondsSinceEpoch}',
        postId: isCommentPost
            ? widget.originalComment!.postId
            : widget.post.id, // Comment에서 변환된 경우 원본 포스트 ID
        parentCommentId: isCommentPost
            ? widget.originalComment!.id
            : null, // Comment에서 변환된 경우 부모 댓글 ID 설정
        username: '내 이름', // 실제로는 현재 사용자 정보
        userHandle: '@my_handle',
        userAvatar:
            'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=200&q=80',
        content: _replyController.text.trim(),
        likes: 0,
        replies: 0,
        timestamp: DateTime.now(),
        isLiked: false,
      );

      if (mounted) {
        setState(() {
          _comments.insert(0, newComment);
          _replyController.clear();
          _replyFocusNode.unfocus();
          _isSubmittingReply = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isSubmittingReply = false;
        });
      }
      print('댓글 전송 실패: $e');

      // 에러 메시지 표시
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

  void _handlePostLike(String postId) {
    // TODO: 포스트 좋아요 처리
    print('Post like: $postId');
  }

  void _handlePostComment(String postId) {
    // 댓글 입력창에 포커스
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

  void _handleCommentLike(String commentId) {
    // TODO: 댓글 좋아요 처리
    setState(() {
      final commentIndex = _comments.indexWhere((c) => c.id == commentId);
      if (commentIndex != -1) {
        final comment = _comments[commentIndex];
        comment.isLiked = !comment.isLiked;
        comment.likes += comment.isLiked ? 1 : -1;
      }
    });
  }

  void _handleCommentReply(String commentId) {
    // TODO: 댓글에 답글 처리
    print('Comment reply: $commentId');
    _replyFocusNode.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text(
          '포스트',
          style: TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.bold,
            fontFamily: 'Roboto Mono',
          ),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: Colors.grey[200]),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: CustomScrollView(
              slivers: [
                // 포스트 상세 정보
                SliverToBoxAdapter(
                  child: PostCard(
                    post: widget.post,
                    onLike: _handlePostLike,
                    onComment: _handlePostComment,
                    onRetweet: _handlePostRetweet,
                    onShare: _handlePostShare,
                    backgroundColor: Colors.white,
                  ),
                ),

                // 댓글 헤더
                SliverToBoxAdapter(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.grey[50],
                      border: Border(
                        top: BorderSide(color: Colors.grey[200]!, width: 1),
                        bottom: BorderSide(color: Colors.grey[200]!, width: 1),
                      ),
                    ),
                    child: Text(
                      widget.originalComment != null
                          ? '답글 ${_comments.length}개'
                          : '댓글 ${_comments.length}개',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                        fontFamily: 'Roboto Mono',
                      ),
                    ),
                  ),
                ),

                // 댓글 리스트
                if (_isLoadingComments)
                  const SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.all(32),
                      child: Center(
                        child: CircularProgressIndicator(
                          color: Color(0xFF87E419),
                        ),
                      ),
                    ),
                  )
                else
                  SliverList(
                    delegate: SliverChildBuilderDelegate((context, index) {
                      final comment = _comments[index];
                      return CommentCard(
                        comment: comment,
                        onLike: _handleCommentLike,
                        onReply: _handleCommentReply,
                        backgroundColor: Colors.white,
                      );
                    }, childCount: _comments.length),
                  ),
              ],
            ),
          ),

          // 댓글 작성 박스
          _buildReplyBox(),
        ],
      ),
    );
  }

  Widget _buildReplyBox() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Colors.grey[200]!, width: 1)),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              // 사용자 아바타
              CircleAvatar(
                radius: 18,
                backgroundImage: const CachedNetworkImageProvider(
                  'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=200&q=80',
                ),
              ),
              const SizedBox(width: 12),

              // 텍스트 입력 필드
              Expanded(
                child: Container(
                  constraints: const BoxConstraints(maxHeight: 120),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey[300]!),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: TextField(
                    controller: _replyController,
                    focusNode: _replyFocusNode,
                    maxLines: null,
                    style: const TextStyle(
                      fontSize: 15,
                      fontFamily: 'Roboto Mono',
                    ),
                    decoration: InputDecoration(
                      hintText: widget.originalComment != null
                          ? '답글을 입력하세요...'
                          : '댓글을 입력하세요...',
                      hintStyle: const TextStyle(
                        color: Colors.grey,
                        fontFamily: 'Roboto Mono',
                      ),
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                    ),
                  ),
                ),
              ),

              const SizedBox(width: 8),

              // 전송 버튼
              GestureDetector(
                onTap: _isSubmittingReply ? null : _submitReply,
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color:
                        _replyController.text.trim().isNotEmpty &&
                            !_isSubmittingReply
                        ? const Color(0xFF87E419)
                        : Colors.grey[300],
                    shape: BoxShape.circle,
                  ),
                  child: _isSubmittingReply
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : Icon(
                          Icons.send,
                          color: _replyController.text.trim().isNotEmpty
                              ? Colors.white
                              : Colors.grey[600],
                          size: 16,
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
