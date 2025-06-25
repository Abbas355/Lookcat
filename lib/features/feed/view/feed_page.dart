import 'package:flutter/material.dart';
import '../widgets/post_card.dart';
import '../models/post.dart';
import 'create_post_page.dart';
import 'package:lookcat_flutter/features/search/view/search_page.dart';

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

  void _loadPosts() {
    setState(() {
      _isLoading = true;
    });

    // 임시 데이터 로드
    Future.delayed(const Duration(seconds: 1), () {
      setState(() {
        _posts.clear();
        _posts.addAll([
          Post(
            id: '1',
            username: '퀭씨 Queng.c',
            userHandle: '@hey_tinsel',
            userAvatar: 'https://images.unsplash.com/photo-1514888286974-6c03e2ca1dba?w=150&h=150&fit=crop&crop=face',
            content: '발밑에 뭐가 많아서 들춰보니 물개벽지 있음\n\n개웃긴점:내가 여름이불(우편에 흰거) 꺼내서 자니 어디선가 흰수건ㅋㅋ 끌어다 옆에 두고 잠 아 개웃겨\n\n고양이도 모방본능이 있나요...????',
            imageUrl: 'https://images.unsplash.com/photo-1574144611937-0DF059b5ef3e?w=800&q=80',
            likes: 336,
            comments: 1,
            shares: 181,
            views: 7500,
            timestamp: DateTime.now().subtract(const Duration(hours: 10)),
            isLiked: true,
          ),
          Post(
            id: '2',
            username: 'feline_friend',
            userHandle: '@feline_friend',
            userAvatar: 'https://images.unsplash.com/photo-1495360010541-f48722b34f7d?w=150&h=150&fit=crop&crop=face',
            content: '새로운 고양이 장난감을 샀는데 완전히 사랑하고 있어요! 🎾 #장난감 #고양이생활',
            imageUrl: 'https://images.unsplash.com/photo-1495360010541-f48722b34f7d?w=400&h=300&fit=crop',
            likes: 67,
            comments: 12,
            shares: 5,
            views: 1200,
            timestamp: DateTime.now().subtract(const Duration(hours: 14)),
            isLiked: true,
          ),
          Post(
            id: '3',
            username: 'purrfect_moments',
            userHandle: '@purrfect',
            userAvatar: 'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=150&h=150&fit=crop&crop=face',
            content: '고양이와 함께하는 아침 커피 시간 ☕️ #아침 #커피 #고양이 #평화',
            imageUrl: 'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=400&h=300&fit=crop',
            likes: 89,
            comments: 15,
            shares: 7,
            views: 2300,
            timestamp: DateTime.now().subtract(const Duration(days: 1)),
            isLiked: false,
          ),
        ]);
        _isLoading = false;
      });
    });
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
              Navigator.of(context).push(MaterialPageRoute(
                builder: (context) => const SearchPage(),
              ));
            },
          ),
          IconButton(
            icon: const Icon(Icons.add_circle_outline, color: Color(0xFF87E419)),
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
                child: CircularProgressIndicator(
                  color: Color(0xFF87E419),
                ),
              )
            : ListView.builder(
                padding: const EdgeInsets.symmetric(vertical: 8),
                itemCount: _posts.length,
                itemBuilder: (context, index) {
                  return PostCard(
                    post: _posts[index],
                    onLike: (postId) {
                      setState(() {
                        final post = _posts.firstWhere((p) => p.id == postId);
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