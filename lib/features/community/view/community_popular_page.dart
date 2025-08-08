import 'package:flutter/material.dart';
import 'package:graphql_flutter/graphql_flutter.dart';
import '../../../services/community_service.dart';
import '../models/community_post.dart';
import 'community_post_detail_page.dart';

class CommunityPopularPage extends StatelessWidget {
  const CommunityPopularPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.all(16.0),
      child: PopularTabView(),
    );
  }
}

class PopularTabView extends StatefulWidget {
  const PopularTabView({super.key});

  @override
  State<PopularTabView> createState() => _PopularTabViewState();
}

class _PopularTabViewState extends State<PopularTabView> {
  String _timeRange = 'realtime';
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
    _fetch(reset: true);
    _controller.addListener(_onScroll);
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
        sortBy: 'popular',
        timeRange: _timeRange,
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

  Widget _chip(String label, String value) {
    final selected = _timeRange == value;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) {
          setState(() => _timeRange = value);
          _fetch(reset: true);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            _chip('실시간', 'realtime'),
            _chip('일간', 'daily'),
            _chip('주간', 'weekly'),
            _chip('월간', 'monthly'),
          ],
        ),
        const SizedBox(height: 12),
        Expanded(
          child: _loading && _posts.isEmpty
              ? const Center(child: CircularProgressIndicator())
              : ListView.separated(
                  controller: _controller,
                  itemCount: _posts.length + 1,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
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
                        children: const [
                          Icon(
                            Icons.favorite_border,
                            size: 14,
                            color: Colors.red,
                          ),
                          SizedBox(width: 4),
                          // 숫자는 trailing 우측에 Text로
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
        ),
      ],
    );
  }
}
