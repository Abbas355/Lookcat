import 'package:flutter/material.dart';
import 'package:graphql_flutter/graphql_flutter.dart';
import '../../../services/community_service.dart';
import '../models/community_post.dart';
import 'community_post_detail_page.dart';

class CommunityAllPostsPage extends StatefulWidget {
  const CommunityAllPostsPage({super.key});

  @override
  State<CommunityAllPostsPage> createState() => _CommunityAllPostsPageState();
}

class _CommunityAllPostsPageState extends State<CommunityAllPostsPage> {
  final List<CommunityPost> _posts = [];
  bool _loading = true;
  bool _hasNext = true;
  int _offset = 0;
  final int _pageSize = 20;

  late CommunityService _service;
  final ScrollController _controller = ScrollController();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _service = CommunityService(GraphQLProvider.of(context).value);
    _controller.addListener(_onScroll);
    _fetch(reset: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_hasNext || _loading) return;
    if (_controller.position.pixels >=
        _controller.position.maxScrollExtent - 200) {
      _fetch();
    }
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
      setState(() => _loading = true);
    }
    try {
      final res = await _service.getPostsPaged(
        limit: _pageSize,
        offset: _offset,
        sortBy: 'latest',
        forceRefresh: reset,
      );
      setState(() {
        _posts.addAll(res.posts);
        _offset += _pageSize;
        _hasNext = res.hasNextPage;
        _loading = false;
      });
    } catch (_) {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: _loading && _posts.isEmpty
              ? const Center(child: CircularProgressIndicator())
              : ListView.separated(
                  controller: _controller,
                  itemCount: _posts.length + 1,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    if (index == _posts.length) {
                      return _hasNext
                          ? const Padding(
                              padding: EdgeInsets.symmetric(vertical: 12),
                              child: Center(child: CircularProgressIndicator()),
                            )
                          : const SizedBox.shrink();
                    }
                    final p = _posts[index];
                    return ListTile(
                      title: Text(
                        p.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text(p.categoryTitle ?? ''),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.favorite_border,
                            size: 14,
                            color: Colors.red[400],
                          ),
                          const SizedBox(width: 4),
                          Text('${p.sympathyCount ?? 0}'),
                          const SizedBox(width: 12),
                          Icon(
                            Icons.chat_bubble_outline,
                            size: 14,
                            color: Colors.blue[400],
                          ),
                          const SizedBox(width: 4),
                          Text('${p.commentCount ?? 0}'),
                        ],
                      ),
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => CommunityPostDetailPage(post: p),
                          ),
                        );
                      },
                    );
                  },
                ),
        ),
      ],
    );
  }
}
