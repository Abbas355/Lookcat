import 'package:flutter/material.dart';
import 'package:graphql_flutter/graphql_flutter.dart';
import '../../../services/community_service.dart';
import '../models/community_post.dart';
import 'community_post_detail_page.dart';

class SimplePostListScreen extends StatefulWidget {
  final String kind; // 'my' or 'bookmark'
  const SimplePostListScreen({super.key, required this.kind});

  @override
  State<SimplePostListScreen> createState() => _SimplePostListScreenState();
}

class _SimplePostListScreenState extends State<SimplePostListScreen> {
  final List<CommunityPost> _posts = [];
  bool _loading = true;
  bool _hasNext = true;
  int _offset = 0;
  final int _pageSize = 20;
  late CommunityService _service;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _service = CommunityService(GraphQLProvider.of(context).value);
    _fetch(reset: true);
  }

  Future<void> _fetch({bool reset = false}) async {
    if (reset) {
      setState(() {
        _loading = true;
        _hasNext = true;
        _offset = 0;
        _posts.clear();
      });
    } else {
      setState(() {
        _loading = true;
      });
    }
    try {
      final res = widget.kind == 'my'
          ? await _service.getMyPosts(limit: _pageSize, offset: _offset)
          : await _service.getBookmarkedPosts(
              limit: _pageSize,
              offset: _offset,
            );
      setState(() {
        _posts.addAll(res.posts);
        _offset += _pageSize;
        _hasNext = res.hasNextPage;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.kind == 'my' ? '내가 쓴 글' : '북마크';
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: _loading && _posts.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : ListView.separated(
              itemCount: _posts.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final p = _posts[index];
                return ListTile(
                  title: Text(
                    p.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text(p.categoryTitle ?? ''),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.favorite_border,
                        size: 14,
                        color: Colors.red,
                      ),
                      const SizedBox(width: 4),
                      Text('${p.sympathyCount ?? 0}'),
                      const SizedBox(width: 8),
                      const Icon(
                        Icons.chat_bubble_outline,
                        size: 14,
                        color: Colors.blue,
                      ),
                      const SizedBox(width: 4),
                      Text('${p.commentCount ?? 0}'),
                    ],
                  ),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => CommunityPostDetailPage(post: p),
                    ),
                  ),
                );
              },
            ),
      floatingActionButton: _hasNext
          ? FloatingActionButton.extended(
              onPressed: _loading ? null : _fetch,
              label: _loading ? const Text('로딩 중') : const Text('더 보기'),
            )
          : null,
    );
  }
}
