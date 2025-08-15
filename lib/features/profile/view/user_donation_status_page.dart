import 'package:flutter/material.dart';
import 'package:lookcat_flutter/services/graphql_service.dart';

class UserDonationStatusPage extends StatefulWidget {
  final String? userHandle;
  final String? userName;

  const UserDonationStatusPage({super.key, this.userHandle, this.userName});

  @override
  State<UserDonationStatusPage> createState() => _UserDonationStatusPageState();
}

class _UserDonationStatusPageState extends State<UserDonationStatusPage> {
  final GraphQLService _graphQLService = GraphQLService();

  List<Map<String, dynamic>> _donationRequests = [];
  List<Map<String, dynamic>> _donationLogs = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    if (widget.userHandle == null) return;

    setState(() {
      _isLoading = true;
    });

    try {
      // TODO: GraphQL API 연결
      await Future.delayed(const Duration(milliseconds: 500));

      final dummyRequests = [
        {
          'id': '1',
          'title': '고양이 사료가 필요해요',
          'productName': '프리미엄 고양이 사료',
          'productPrice': 25000,
          'status': 'active',
          'createdAt': DateTime.now().subtract(const Duration(days: 2)),
          'completeness': 60,
          'totalDonated': 15000,
        },
        {
          'id': '2',
          'title': '고양이 모래 구해요',
          'productName': '천연 고양이 모래',
          'productPrice': 15000,
          'status': 'active',
          'createdAt': DateTime.now().subtract(const Duration(days: 5)),
          'completeness': 30,
          'totalDonated': 4500,
        },
      ];

      final dummyLogs = [
        {
          'id': 'log_1',
          'donorHandle': 'user123',
          'donorNickname': '고양이집사',
          'productName': '프리미엄 고양이 사료',
          'amount': 10000,
          'createdAt': DateTime.now().subtract(const Duration(days: 1)),
        },
        {
          'id': 'log_2',
          'donorHandle': 'user456',
          'donorNickname': '동물사랑',
          'productName': '프리미엄 고양이 사료',
          'amount': 5000,
          'createdAt': DateTime.now().subtract(const Duration(days: 2)),
        },
        {
          'id': 'log_3',
          'donorHandle': 'user789',
          'donorNickname': '고양이친구',
          'productName': '천연 고양이 모래',
          'amount': 4500,
          'createdAt': DateTime.now().subtract(const Duration(days: 3)),
        },
      ];

      if (mounted) {
        setState(() {
          _donationRequests = dummyRequests;
          _donationLogs = dummyLogs;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('모금 현황 로드 오류: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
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
        title: const Text(
          '모금 현황',
          style: TextStyle(
            color: Colors.black,
            fontFamily: 'Roboto Mono',
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
      ),
      body: RefreshIndicator(
        onRefresh: _loadData,
        child: _isLoading
            // 로딩 중에도 당겨서 새로고침 되도록 스크롤러 사용
            ? ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: const [
                  SizedBox(height: 160),
                  Center(child: CircularProgressIndicator()),
                  SizedBox(height: 160),
                ],
              )
            : SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // 사용자 정보
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.blue.shade50,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.blue.shade200),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 50,
                              height: 50,
                              decoration: BoxDecoration(
                                color: Colors.blue.shade200,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.person,
                                color: Colors.white,
                                size: 25,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    widget.userName ?? '사용자',
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                      fontFamily: 'Roboto Mono',
                                    ),
                                  ),
                                  if (widget.userHandle != null)
                                    Text(
                                      '@${widget.userHandle}',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Colors.grey[600],
                                        fontFamily: 'Roboto Mono',
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 24),

                      // 모금 요청 현황
                      Text(
                        '📋 모금 요청 현황',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          fontFamily: 'Roboto Mono',
                          color: Colors.grey[800],
                        ),
                      ),

                      const SizedBox(height: 16),

                      if (_donationRequests.isEmpty)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade100,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            '아직 모금 요청이 없습니다.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.grey[600],
                              fontFamily: 'Roboto Mono',
                            ),
                          ),
                        )
                      else
                        Column(
                          children: _donationRequests.map((request) {
                            final createdAt = request['createdAt'] as DateTime;
                            final timeAgo = _getTimeAgo(createdAt);

                            final productPrice =
                                (request['productPrice'] as num?) ?? 0;
                            final totalDonated =
                                (request['totalDonated'] as num?) ?? 0;
                            final completeness =
                                (request['completeness'] as num?) ?? 0;

                            return Card(
                              margin: const EdgeInsets.only(bottom: 16),
                              elevation: 2,
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    // 헤더
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Expanded(
                                          child: Text(
                                            request['title'],
                                            style: const TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.bold,
                                              fontFamily: 'Roboto Mono',
                                            ),
                                          ),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 4,
                                          ),
                                          decoration: BoxDecoration(
                                            color: request['status'] == 'active'
                                                ? Colors.green.shade100
                                                : Colors.grey.shade100,
                                            borderRadius: BorderRadius.circular(
                                              12,
                                            ),
                                          ),
                                          child: Text(
                                            request['status'] == 'active'
                                                ? '진행중'
                                                : '완료',
                                            style: TextStyle(
                                              fontSize: 12,
                                              color:
                                                  request['status'] == 'active'
                                                  ? Colors.green.shade700
                                                  : Colors.grey.shade700,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),

                                    const SizedBox(height: 12),

                                    // 상품 정보
                                    Container(
                                      padding: const EdgeInsets.all(12),
                                      decoration: BoxDecoration(
                                        color: Colors.blue.shade50,
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(
                                          color: Colors.blue.shade200,
                                        ),
                                      ),
                                      child: Row(
                                        children: [
                                          Icon(
                                            Icons.shopping_bag,
                                            color: Colors.blue.shade600,
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  request['productName'],
                                                  style: const TextStyle(
                                                    fontWeight: FontWeight.bold,
                                                    fontFamily: 'Roboto Mono',
                                                  ),
                                                ),
                                                Text(
                                                  '₩${productPrice.toStringAsFixed(0)}',
                                                  style: TextStyle(
                                                    color: Colors.blue.shade600,
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),

                                    const SizedBox(height: 16),

                                    // 진행률과 기부 현황
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        // 진행률
                                        Row(
                                          children: [
                                            Icon(
                                              Icons.trending_up,
                                              color: Colors.orange.shade600,
                                              size: 20,
                                            ),
                                            const SizedBox(width: 8),
                                            Text(
                                              '${completeness.toStringAsFixed(0)}% 달성',
                                              style: TextStyle(
                                                color: Colors.orange.shade600,
                                                fontWeight: FontWeight.bold,
                                                fontFamily: 'Roboto Mono',
                                              ),
                                            ),
                                          ],
                                        ),

                                        // 시간
                                        Text(
                                          timeAgo,
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: Colors.grey.shade500,
                                            fontFamily: 'Roboto Mono',
                                          ),
                                        ),
                                      ],
                                    ),

                                    const SizedBox(height: 12),

                                    // 진행률 바
                                    LinearProgressIndicator(
                                      value: (completeness / 100)
                                          .clamp(0, 1)
                                          .toDouble(),
                                      backgroundColor: Colors.grey.shade200,
                                      valueColor: AlwaysStoppedAnimation<Color>(
                                        Colors.orange.shade600,
                                      ),
                                    ),

                                    const SizedBox(height: 8),

                                    // 기부 현황 요약
                                    Text(
                                      '총 ₩${totalDonated.toStringAsFixed(0)} 기부받음',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Colors.grey.shade600,
                                        fontFamily: 'Roboto Mono',
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }).toList(),
                        ),

                      const SizedBox(height: 32),

                      // 기부 기록
                      Text(
                        '🎁 기부 받은 물품 기록',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          fontFamily: 'Roboto Mono',
                          color: Colors.grey[800],
                        ),
                      ),

                      const SizedBox(height: 16),

                      if (_donationLogs.isEmpty)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade100,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            '아직 기부받은 물품이 없습니다.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.grey[600],
                              fontFamily: 'Roboto Mono',
                            ),
                          ),
                        )
                      else
                        Container(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.grey.shade300),
                          ),
                          child: Column(
                            children: _donationLogs.map((log) {
                              final createdAt = log['createdAt'] is DateTime
                                  ? log['createdAt'] as DateTime
                                  : DateTime.parse(log['createdAt'].toString());
                              final timeAgo = _getTimeAgo(createdAt);
                              final amount = (log['amount'] as num?) ?? 0;

                              final name =
                                  (log['donorNickname'] ?? log['donorHandle'])
                                      .toString();
                              final initial = name.isNotEmpty
                                  ? name[0].toUpperCase()
                                  : '?';

                              return Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 12,
                                ),
                                decoration: BoxDecoration(
                                  border: Border(
                                    bottom: BorderSide(
                                      color: Colors.grey.shade200,
                                      width: 0.5,
                                    ),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    // 기부자 프로필
                                    Container(
                                      width: 40,
                                      height: 40,
                                      decoration: BoxDecoration(
                                        color: Colors.green.shade200,
                                        shape: BoxShape.circle,
                                      ),
                                      child: Center(
                                        child: Text(
                                          initial,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 16,
                                          ),
                                        ),
                                      ),
                                    ),

                                    const SizedBox(width: 16),

                                    // 기부 정보
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            name,
                                            style: const TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.w600,
                                              fontFamily: 'Roboto Mono',
                                            ),
                                          ),
                                          Text(
                                            log['productName'],
                                            style: TextStyle(
                                              fontSize: 14,
                                              color: Colors.grey.shade600,
                                              fontFamily: 'Roboto Mono',
                                            ),
                                          ),
                                          Text(
                                            timeAgo,
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: Colors.grey.shade500,
                                              fontFamily: 'Roboto Mono',
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),

                                    // 기부 금액
                                    Text(
                                      '₩${amount.toStringAsFixed(0)}',
                                      style: TextStyle(
                                        fontSize: 16,
                                        color: Colors.green.shade600,
                                        fontWeight: FontWeight.bold,
                                        fontFamily: 'Roboto Mono',
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }

  String _getTimeAgo(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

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
