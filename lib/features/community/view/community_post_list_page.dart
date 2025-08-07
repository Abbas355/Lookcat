import 'package:flutter/material.dart';
import 'package:lookcat_flutter/features/community/models/community_post.dart';
import 'package:graphql_flutter/graphql_flutter.dart';
import '../../../services/community_service.dart';
import 'community_post_detail_page.dart';
import 'community_post_create_page.dart';
import '../models/community_category.dart';

class CommunityPostListPage extends StatefulWidget {
  final String category;
  final int categoryId;
  const CommunityPostListPage({
    super.key,
    required this.category,
    required this.categoryId,
  });

  @override
  State<CommunityPostListPage> createState() => _CommunityPostListPageState();
}

class _CommunityPostListPageState extends State<CommunityPostListPage> {
  late final CommunityService _communityService;
  List<CommunityPost> _posts = [];
  bool _isLoading = true;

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

  Future<void> _fetchPosts({bool forceRefresh = false}) async {
    print(
      '🔄 [REFRESH] Starting fetch for category: ${widget.category} (ID: ${widget.categoryId}) - Force: $forceRefresh',
    );
    setState(() {
      _isLoading = true;
    });

    try {
      final posts = await _communityService.getPosts(
        categoryId: widget.categoryId,
        forceRefresh: forceRefresh,
      );
      print('✅ [REFRESH] Successfully fetched ${posts.length} posts');
      print('📋 [REFRESH] Post titles: ${posts.map((p) => p.title).toList()}');

      setState(() {
        _posts = posts;
        _isLoading = false;
      });

      // 성공 메시지 표시
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${posts.length}개의 게시글을 새로고침했습니다'),
          backgroundColor: Colors.green,
          duration: const Duration(seconds: 2),
        ),
      );
    } catch (e) {
      // 에러 처리
      print('❌ [REFRESH] Failed to fetch posts: $e');
      setState(() {
        _isLoading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('게시글을 불러오는데 실패했습니다: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // 시간 포맷팅 헬퍼 메서드
  String _formatTimeAgo(String? dateTime) {
    if (dateTime == null) return '';

    try {
      final date = DateTime.parse(dateTime);
      final now = DateTime.now();
      final difference = now.difference(date);

      if (difference.inMinutes < 1) {
        return '방금 전';
      } else if (difference.inHours < 1) {
        return '${difference.inMinutes}분 전';
      } else if (difference.inDays < 1) {
        return '${difference.inHours}시간 전';
      } else if (difference.inDays < 30) {
        return '${difference.inDays}일 전';
      } else {
        return '${date.month}/${date.day}';
      }
    } catch (e) {
      return '';
    }
  }

  // 통계 아이템 위젯 빌더
  Widget _buildStatItem(IconData icon, int count, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 4),
        Text(
          count.toString(),
          style: TextStyle(
            fontSize: 12,
            color: color,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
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
            fontSize: 18,
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.black),
            onPressed: () {
              print('Manual refresh triggered');
              _fetchPosts(forceRefresh: true);
            },
          ),
        ],
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFF87E419)),
            )
          : _posts.isEmpty
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.pets, size: 64, color: Colors.grey),
                  SizedBox(height: 16),
                  Text(
                    '아직 게시글이 없어요',
                    style: TextStyle(
                      fontSize: 18,
                      color: Colors.grey,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    '첫 번째 게시글을 작성해보세요!',
                    style: TextStyle(fontSize: 14, color: Colors.grey),
                  ),
                ],
              ),
            )
          : RefreshIndicator(
              color: const Color(0xFF87E419),
              onRefresh: () => _fetchPosts(forceRefresh: true),
              child: ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: _posts.length,
                separatorBuilder: (context, index) =>
                    const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final post = _posts[index];
                  return Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () {
                        print('Tapping post: ${post.title}');
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (context) =>
                                CommunityPostDetailPage(post: post),
                          ),
                        );
                      },
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // 제목
                            Text(
                              post.title,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.black87,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 8),

                            // 내용 미리보기
                            Text(
                              post.content,
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.grey[600],
                                height: 1.4,
                              ),
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 12),

                            // 메타 정보 (작성자, 시간, 통계)
                            Row(
                              children: [
                                // 작성자 정보
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.grey[100],
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    post.authorNickname ?? '익명',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey[600],
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),

                                // 시간
                                Text(
                                  _formatTimeAgo(post.createdAt),
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey[500],
                                  ),
                                ),

                                const Spacer(),

                                // 통계 정보
                                _buildStatItem(
                                  Icons.favorite_border,
                                  post.sympathyCount ?? 0,
                                  Colors.red[400]!,
                                ),
                                const SizedBox(width: 12),
                                _buildStatItem(
                                  Icons.chat_bubble_outline,
                                  post.commentCount ?? 0,
                                  Colors.blue[400]!,
                                ),
                                const SizedBox(width: 12),
                                _buildStatItem(
                                  Icons.visibility,
                                  post.viewCount ?? 0,
                                  Colors.grey[400]!,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          // 현재 카테고리 정보로 게시글 작성 페이지로 이동
          final category = CommunityCategory(
            id: widget.categoryId,
            title: widget.category,
            icon: Icons.pets,
            color: const Color(0xFF87E419),
          );

          final result = await Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) =>
                  CommunityPostCreatePage(initialCategory: category),
            ),
          );

          // 게시글 작성 완료 시 목록 새로고침
          if (result == true) {
            _fetchPosts();
          }
        },
        backgroundColor: const Color(0xFF87E419),
        child: const Icon(Icons.edit, color: Colors.white),
      ),
    );
  }
}
