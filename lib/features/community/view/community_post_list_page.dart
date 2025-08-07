import 'package:flutter/material.dart';
import 'package:lookcat_flutter/features/community/models/community_post.dart';
import 'package:graphql_flutter/graphql_flutter.dart';
import '../../../services/community_service.dart';

class CommunityPostListPage extends StatefulWidget {
  final String category;
  const CommunityPostListPage({super.key, required this.category});

  @override
  State<CommunityPostListPage> createState() => _CommunityPostListPageState();
}

class _CommunityPostListPageState extends State<CommunityPostListPage> {
  late final CommunityService _communityService;
  List<CommunityPost> _posts = [];

  @override
  void initState() {
    super.initState();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // GraphQLClient 는 이 시점에 InheritedWidget 트리에서 안전하게 가져올 수 있습니다.
    _communityService = CommunityService(GraphQLProvider.of(context).value);
    _fetchPosts();
  }

  Future<void> _fetchPosts() async {
    try {
      final posts = await _communityService.getPosts(
        categoryId: int.tryParse(widget.category),
      );
      setState(() {
        _posts = posts;
      });
    } catch (e) {
      // 에러 처리
      print('Failed to fetch posts: $e');
    }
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
        title: Text(
          widget.category,
          style: const TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
      ),
      body: ListView.builder(
        itemCount: _posts.length,
        itemBuilder: (context, index) {
          final post = _posts[index];
          return ListTile(
            title: Text(post.title),
            subtitle: Text(post.content),
            onTap: () {
              // 게시글 상세 페이지로 이동
            },
          );
        },
      ),
    );
  }
}
