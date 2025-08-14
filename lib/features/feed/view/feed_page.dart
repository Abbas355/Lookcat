import 'package:flutter/material.dart';
import '../widgets/post_card.dart';
import '../models/post.dart';
import 'create_post_page.dart';
import 'package:lookcat_flutter/features/search/view/search_page.dart';
import 'package:lookcat_flutter/services/graphql_service.dart';

class FeedPage extends StatefulWidget {
  const FeedPage({super.key});

  @override
  State<FeedPage> createState() => _FeedPageState();
}

class _FeedPageState extends State<FeedPage> {
  final List<Post> _posts = [];
  bool _isLoading = false;
  final GraphQLService _graphqlService = GraphQLService();

  @override
  void initState() {
    super.initState();
    _loadPosts();
  }

  Future<void> _loadPosts() async {
    setState(() {
      _isLoading = true;
    });
    print('[FeedPage] Loading posts...');
    try {
      final posts = await _graphqlService.fetchPosts(count: 10);
      setState(() {
        _posts
          ..clear()
          ..addAll(posts);
        _isLoading = false;
      });
      print('[FeedPage] Loaded ${posts.length} posts');
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      print('[FeedPage] Load failed: $e');
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('피드 불러오기에 실패했습니다: $e')));
    }
  }

  // 좋아요 처리 메서드
  Future<void> _handleLike(String postId) async {
    try {
      final post = _posts.firstWhere((p) => p.postID == postId);

      // 낙관적 업데이트 (UI 즉시 반영)
      setState(() {
        post.isLiked = !post.isLiked;
        post.likes += post.isLiked ? 1 : -1;
      });

      // 서버 API 호출
      if (post.isLiked) {
        await _graphqlService.likePost(postID: postId);
      } else {
        await _graphqlService.unlikePost(postID: postId);
      }

      print('${post.isLiked ? "좋아요" : "좋아요 취소"} 성공: $postId');
    } catch (e) {
      // 실패 시 롤백
      final post = _posts.firstWhere((p) => p.postID == postId);
      setState(() {
        post.isLiked = !post.isLiked;
        post.likes += post.isLiked ? 1 : -1;
      });

      print('좋아요 처리 실패: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('좋아요 처리에 실패했습니다: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // 리트윗 처리 메서드
  Future<void> _handleRetweet(String postId) async {
    try {
      final post = _posts.firstWhere((p) => p.postID == postId);

      // 낙관적 업데이트 (UI 즉시 반영)
      setState(() {
        post.isRetweeted = !post.isRetweeted;
        post.shares += post.isRetweeted ? 1 : -1;
      });

      // 서버 API 호출
      if (post.isRetweeted) {
        await _graphqlService.repostPost(postID: postId);
      } else {
        await _graphqlService.unrepostPost(postID: postId);
      }

      print('${post.isRetweeted ? "리트윗" : "리트윗 취소"} 성공: $postId');

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(post.isRetweeted ? '리트윗했습니다!' : '리트윗을 취소했습니다!'),
          backgroundColor: const Color(0xFF87E419),
        ),
      );
    } catch (e) {
      // 실패 시 롤백
      final post = _posts.firstWhere((p) => p.postID == postId);
      setState(() {
        post.isRetweeted = !post.isRetweeted;
        post.shares += post.isRetweeted ? 1 : -1;
      });

      print('리트윗 처리 실패: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('리트윗 처리에 실패했습니다: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text(
          'LookCat',
          style: TextStyle(
            color: Color(0xFF1F2937),
            fontFamily: 'Roboto Mono',
            fontWeight: FontWeight.w700,
            fontSize: 24,
          ),
        ),
        centerTitle: true,
        backgroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.search, color: Color(0xFF1F2937)),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (context) => const SearchPage()),
              );
            },
          ),
          IconButton(
            icon: const Icon(
              Icons.add_circle_outline,
              color: Color(0xFF87E419),
            ),
            onPressed: () async {
              final created = await Navigator.of(context).push<bool>(
                MaterialPageRoute(builder: (context) => const CreatePostPage()),
              );
              if (created == true) {
                _loadPosts();
              }
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          _loadPosts();
        },
        child: _isLoading
            ? const Center(
                child: CircularProgressIndicator(color: Color(0xFF87E419)),
              )
            : ListView.builder(
                padding: const EdgeInsets.symmetric(vertical: 8),
                itemCount: _posts.length,
                itemBuilder: (context, index) {
                  return PostCard(
                    post: _posts[index],
                    onLike: (postId) {
                      _handleLike(postId);
                    },
                    onComment: (postId) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('댓글 기능은 준비 중입니다.'),
                          backgroundColor: Color(0xFF87E419),
                        ),
                      );
                    },
                    onRetweet: (postId) {
                      _handleRetweet(postId);
                    },
                    onShare: (postId) {},
                    onDelete: (postId) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('삭제 기능은 준비 중입니다.'),
                          backgroundColor: Color(0xFF87E419),
                        ),
                      );
                    },
                  );
                },
              ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          final created = await Navigator.of(context).push<bool>(
            MaterialPageRoute(builder: (context) => const CreatePostPage()),
          );
          if (created == true) {
            _loadPosts();
          }
        },
        backgroundColor: const Color(0xFF87E419),
        child: const Icon(Icons.add, color: Colors.white, size: 28),
      ),
    );
  }
}
