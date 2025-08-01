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

  @override
  void initState() {
    super.initState();
    _loadPosts();
  }

  Future<void> _loadPosts() async {
    setState(() {
      _isLoading = true;
    });
    print('Loading posts...');
    try {
      final posts = await GraphQLService().fetchPosts(count: 10);
      setState(() {
        _posts
          ..clear()
          ..addAll(posts);
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('피드 불러오기에 실패했습니다.')));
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
            onPressed: () {
              // TODO: 새 포스트 작성 기능 구현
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
                      setState(() {
                        final post = _posts.firstWhere(
                          (p) => p.postID == postId,
                        );
                        post.isLiked = !post.isLiked;
                        post.likes += post.isLiked ? 1 : -1;
                      });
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
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('리트윗 기능은 준비 중입니다.'),
                          backgroundColor: Color(0xFF87E419),
                        ),
                      );
                    },
                    onShare: (postId) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('공유 기능은 준비 중입니다.'),
                          backgroundColor: Color(0xFF87E419),
                        ),
                      );
                    },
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
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute(builder: (context) => const CreatePostPage()),
          );
        },
        backgroundColor: const Color(0xFF87E419),
        child: const Icon(Icons.add, color: Colors.white, size: 28),
      ),
    );
  }
}
