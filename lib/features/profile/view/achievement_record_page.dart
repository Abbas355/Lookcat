import 'package:flutter/material.dart';
import 'package:lookcat_flutter/services/graphql_service.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class AchievementRecordPage extends StatefulWidget {
  final String? userHandle;

  const AchievementRecordPage({super.key, this.userHandle});

  @override
  State<AchievementRecordPage> createState() => _AchievementRecordPageState();
}

class _AchievementRecordPageState extends State<AchievementRecordPage>
    with TickerProviderStateMixin {
  late TabController _tabController;
  final GraphQLService _graphQLService = GraphQLService();

  // 데이터 상태
  bool _isLoading = true;
  Map<String, dynamic>? _userStats;
  List<Map<String, dynamic>> _recentActivities = [];
  List<Map<String, dynamic>> _achievements = [];

  // 차트 데이터
  List<double> _monthlyPoints = [];
  List<String> _monthlyLabels = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadAchievementData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadAchievementData() async {
    setState(() {
      _isLoading = true;
    });

    try {
      // 병렬로 데이터 로드
      await Future.wait([
        _loadUserStats(),
        _loadRecentActivities(),
        _loadAchievements(),
        _loadChartData(),
      ]);
    } catch (e) {
      print('성과 기록 데이터 로드 오류: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _loadUserStats() async {
    // 임시 더미 데이터 (실제로는 GraphQL API 호출)
    await Future.delayed(const Duration(milliseconds: 500));
    if (mounted) {
      setState(() {
        _userStats = {
          'totalPoints': 125000,
          'totalDonations': 45000,
          'totalCareVerifications': 23,
          'monthlyEarned': 15000,
          'achievementRate': 78,
        };
      });
    }
  }

  Future<void> _loadRecentActivities() async {
    // 임시 더미 데이터
    await Future.delayed(const Duration(milliseconds: 300));
    if (mounted) {
      setState(() {
        _recentActivities = [
          {
            'type': 'care_verification',
            'title': '케어 인증 승인',
            'description': '일일 케어 인증이 승인되었습니다',
            'points': 5000,
            'timestamp': DateTime.now().subtract(const Duration(hours: 2)),
            'icon': Icons.verified,
            'color': Colors.green,
          },
          {
            'type': 'donation',
            'title': '기부 받음',
            'description': '@catlover123님이 10,000P를 기부했습니다',
            'points': 10000,
            'timestamp': DateTime.now().subtract(const Duration(days: 1)),
            'icon': Icons.favorite,
            'color': Colors.red,
          },
          {
            'type': 'achievement',
            'title': '업적 달성',
            'description': '첫 번째 케어 인증 달성!',
            'points': 2000,
            'timestamp': DateTime.now().subtract(const Duration(days: 3)),
            'icon': Icons.emoji_events,
            'color': Colors.orange,
          },
        ];
      });
    }
  }

  Future<void> _loadAchievements() async {
    // 임시 더미 데이터
    await Future.delayed(const Duration(milliseconds: 400));
    if (mounted) {
      setState(() {
        _achievements = [
          {
            'id': 'first_care',
            'title': '첫 번째 케어',
            'description': '첫 번째 케어 인증을 완료했습니다',
            'icon': Icons.verified,
            'color': Colors.blue,
            'isUnlocked': true,
            'progress': 1.0,
          },
          {
            'id': 'care_master',
            'title': '케어 마스터',
            'description': '10번의 케어 인증을 완료했습니다',
            'icon': Icons.star,
            'color': Colors.orange,
            'isUnlocked': true,
            'progress': 1.0,
          },
          {
            'id': 'donation_king',
            'title': '기부의 왕',
            'description': '총 50,000P 이상의 기부를 받았습니다',
            'icon': Icons.emoji_events,
            'color': Colors.purple,
            'isUnlocked': false,
            'progress': 0.9,
          },
          {
            'id': 'social_butterfly',
            'title': '소셜 버터플라이',
            'description': '100명 이상의 팔로워를 확보했습니다',
            'icon': Icons.people,
            'color': Colors.pink,
            'isUnlocked': false,
            'progress': 0.6,
          },
        ];
      });
    }
  }

  Future<void> _loadChartData() async {
    // 임시 더미 데이터
    await Future.delayed(const Duration(milliseconds: 200));
    if (mounted) {
      setState(() {
        _monthlyPoints = [8000, 12000, 9500, 15000, 18000, 22000, 25000];
        _monthlyLabels = ['1월', '2월', '3월', '4월', '5월', '6월', '7월'];
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          '성과 기록',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontFamily: 'Roboto Mono',
          ),
        ),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
      ),
      body: _isLoading ? _buildLoadingView() : _buildContent(),
    );
  }

  Widget _buildLoadingView() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(),
          SizedBox(height: 16),
          Text(
            '성과 기록을 불러오는 중...',
            style: TextStyle(fontSize: 16, color: Colors.grey),
          ),
        ],
      ),
    );
  }

  Widget _buildContent() {
    return Column(
      children: [
        // 통계 요약 카드
        _buildStatsSummary(),

        // 탭바
        Container(
          color: Colors.white,
          child: TabBar(
            controller: _tabController,
            labelColor: Colors.black,
            unselectedLabelColor: Colors.grey,
            indicatorColor: Colors.green,
            tabs: const [
              Tab(text: '활동 내역'),
              Tab(text: '포인트 차트'),
              Tab(text: '업적'),
            ],
          ),
        ),

        // 탭 내용
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [
              _buildActivityTab(),
              _buildChartTab(),
              _buildAchievementTab(),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStatsSummary() {
    if (_userStats == null) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            spreadRadius: 1,
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          // 제목
          Row(
            children: [
              Icon(Icons.analytics, color: Colors.green[600], size: 24),
              const SizedBox(width: 8),
              const Text(
                '전체 통계',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'Roboto Mono',
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // 통계 그리드
          Row(
            children: [
              Expanded(
                child: _buildStatItem(
                  '총 포인트',
                  '${_userStats!['totalPoints'].toStringAsFixed(0)}P',
                  Icons.account_balance_wallet,
                  Colors.blue,
                ),
              ),
              Expanded(
                child: _buildStatItem(
                  '총 기부',
                  '${_userStats!['totalDonations'].toStringAsFixed(0)}P',
                  Icons.favorite,
                  Colors.red,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildStatItem(
                  '케어 인증',
                  '${_userStats!['totalCareVerifications']}회',
                  Icons.verified,
                  Colors.green,
                ),
              ),
              Expanded(
                child: _buildStatItem(
                  '업적 달성률',
                  '${_userStats!['achievementRate']}%',
                  Icons.emoji_events,
                  Colors.orange,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(
    String label,
    String value,
    IconData icon,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: color,
              fontFamily: 'Roboto Mono',
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey[600],
              fontFamily: 'Roboto Mono',
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildActivityTab() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _recentActivities.length,
      itemBuilder: (context, index) {
        final activity = _recentActivities[index];
        return _buildActivityCard(activity);
      },
    );
  }

  Widget _buildActivityCard(Map<String, dynamic> activity) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            spreadRadius: 1,
            blurRadius: 5,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          // 아이콘
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: activity['color'].withOpacity(0.1),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Icon(activity['icon'], color: activity['color'], size: 24),
          ),
          const SizedBox(width: 16),

          // 내용
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  activity['title'],
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'Roboto Mono',
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  activity['description'],
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey[600],
                    fontFamily: 'Roboto Mono',
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(Icons.access_time, size: 14, color: Colors.grey[500]),
                    const SizedBox(width: 4),
                    Text(
                      _formatTimestamp(activity['timestamp']),
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey[500],
                        fontFamily: 'Roboto Mono',
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // 포인트
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: activity['color'].withOpacity(0.1),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(
              '+${activity['points'].toStringAsFixed(0)}P',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: activity['color'],
                fontFamily: 'Roboto Mono',
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChartTab() {
    return Container(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '월별 포인트 변화',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              fontFamily: 'Roboto Mono',
            ),
          ),
          const SizedBox(height: 16),

          // 간단한 막대 차트 (실제로는 fl_chart 등의 라이브러리 사용)
          Container(
            height: 200,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.grey.withOpacity(0.1),
                  spreadRadius: 1,
                  blurRadius: 5,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: List.generate(
                _monthlyPoints.length,
                (index) => _buildChartBar(
                  _monthlyPoints[index],
                  _monthlyLabels[index],
                  index,
                ),
              ),
            ),
          ),

          const SizedBox(height: 24),

          // 통계 요약
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.green.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.green.withOpacity(0.3)),
            ),
            child: Row(
              children: [
                Icon(Icons.trending_up, color: Colors.green[600], size: 24),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '이번 달 성과',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          fontFamily: 'Roboto Mono',
                        ),
                      ),
                      Text(
                        '${_monthlyPoints.last.toStringAsFixed(0)}P 획득',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.green[600],
                          fontFamily: 'Roboto Mono',
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChartBar(double value, String label, int index) {
    final maxValue = _monthlyPoints.reduce((a, b) => a > b ? a : b);
    final height = (value / maxValue) * 120;

    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Container(
          width: 30,
          height: height,
          decoration: BoxDecoration(
            color: Colors.green.withOpacity(0.7),
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          label,
          style: const TextStyle(fontSize: 12, fontFamily: 'Roboto Mono'),
        ),
      ],
    );
  }

  Widget _buildAchievementTab() {
    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
        childAspectRatio: 0.8,
      ),
      itemCount: _achievements.length,
      itemBuilder: (context, index) {
        final achievement = _achievements[index];
        return _buildAchievementCard(achievement);
      },
    );
  }

  Widget _buildAchievementCard(Map<String, dynamic> achievement) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            spreadRadius: 1,
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // 아이콘
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: achievement['isUnlocked']
                  ? achievement['color'].withOpacity(0.2)
                  : Colors.grey.withOpacity(0.2),
              borderRadius: BorderRadius.circular(32),
            ),
            child: Icon(
              achievement['icon'],
              color: achievement['isUnlocked']
                  ? achievement['color']
                  : Colors.grey,
              size: 32,
            ),
          ),
          const SizedBox(height: 16),

          // 제목
          Text(
            achievement['title'],
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: achievement['isUnlocked'] ? Colors.black : Colors.grey,
              fontFamily: 'Roboto Mono',
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),

          // 설명
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Text(
              achievement['description'],
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey[600],
                fontFamily: 'Roboto Mono',
              ),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(height: 12),

          // 진행률
          if (!achievement['isUnlocked'])
            Column(
              children: [
                LinearProgressIndicator(
                  value: achievement['progress'],
                  backgroundColor: Colors.grey[300],
                  valueColor: AlwaysStoppedAnimation<Color>(
                    achievement['color'],
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${(achievement['progress'] * 100).toInt()}%',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[600],
                    fontFamily: 'Roboto Mono',
                  ),
                ),
              ],
            ),

          // 달성 표시
          if (achievement['isUnlocked'])
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.green.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.green.withOpacity(0.3)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.check_circle, color: Colors.green[600], size: 16),
                  const SizedBox(width: 4),
                  Text(
                    '달성',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Colors.green[600],
                      fontFamily: 'Roboto Mono',
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  String _formatTimestamp(DateTime timestamp) {
    final now = DateTime.now();
    final difference = now.difference(timestamp);

    if (difference.inDays > 0) {
      return '${difference.inDays}일 전';
    } else if (difference.inHours > 0) {
      return '${difference.inHours}시간 전';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes}분 전';
    } else {
      return '방금 전';
    }
  }
}
