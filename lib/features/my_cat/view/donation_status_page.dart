import 'package:flutter/material.dart';
import 'package:lookcat_flutter/services/graphql_service.dart';

class DonationStatusPage extends StatefulWidget {
  final String? catHandle;
  final String? catName;

  const DonationStatusPage({super.key, this.catHandle, this.catName});

  @override
  State<DonationStatusPage> createState() => _DonationStatusPageState();
}

class _DonationStatusPageState extends State<DonationStatusPage> {
  final GraphQLService _graphQLService = GraphQLService();

  List<Map<String, dynamic>> _donationRecords = [];
  List<Map<String, dynamic>> _donationRankings = [];

  bool _isLoading = false;
  bool _isLoadingRanking = false;

  int _currentPage = 1;
  final int _pageSize = 16; // 4페이지 x 4개씩 = 16개
  final int _maxPages = 4;

  @override
  void initState() {
    super.initState();
    _loadDonationRanking();
    _loadDonationRecords();
  }

  Future<void> _loadDonationRanking() async {
    if (widget.catHandle == null) return;

    setState(() {
      _isLoadingRanking = true;
    });

    try {
      final rankings = await _graphQLService.getDonationRanking(
        catHandle: widget.catHandle!,
        limit: 10,
      );

      if (mounted) {
        setState(() {
          _donationRankings = rankings;
          _isLoadingRanking = false;
        });
      }
    } catch (e) {
      print('기부자 랭킹 로드 오류: $e');
      if (mounted) {
        setState(() {
          _isLoadingRanking = false;
        });
      }
    }
  }

  Future<void> _loadDonationRecords() async {
    if (widget.catHandle == null) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final records = await _graphQLService.getDonationRecords(
        catHandle: widget.catHandle!,
        limit: _pageSize * _maxPages, // 최대 4페이지 분량
        offset: 0,
      );

      if (mounted) {
        setState(() {
          _donationRecords = records;
          _isLoading = false;
        });
      }
    } catch (e) {
      print('기부 기록 로드 오류: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  List<Map<String, dynamic>> _getCurrentPageRecords() {
    final startIndex = (_currentPage - 1) * _pageSize;
    final endIndex = startIndex + _pageSize;

    if (startIndex >= _donationRecords.length) {
      return [];
    }

    return _donationRecords.sublist(
      startIndex,
      endIndex > _donationRecords.length ? _donationRecords.length : endIndex,
    );
  }

  int get _totalPages {
    return (_donationRecords.length / _pageSize).ceil();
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
        onRefresh: () async {
          await Future.wait([_loadDonationRanking(), _loadDonationRecords()]);
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 고양이 정보
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.orange.shade50,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.orange.shade200),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 50,
                        height: 50,
                        decoration: BoxDecoration(
                          color: Colors.orange.shade200,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.pets,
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
                              widget.catName ?? '고양이',
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                fontFamily: 'Roboto Mono',
                              ),
                            ),
                            if (widget.catHandle != null)
                              Text(
                                '@${widget.catHandle}',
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

                // 기부자 랭킹
                Text(
                  '🏆 최다 기부자 랭킹',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'Roboto Mono',
                    color: Colors.grey[800],
                  ),
                ),

                const SizedBox(height: 16),

                if (_isLoadingRanking)
                  const Center(child: CircularProgressIndicator())
                else if (_donationRankings.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '아직 기부자가 없습니다.',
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
                      children: _donationRankings.take(5).map((ranking) {
                        final rank = ranking['rank'] as int;
                        final isTop3 = rank <= 3;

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
                              // 순위
                              Container(
                                width: 32,
                                height: 32,
                                decoration: BoxDecoration(
                                  color: isTop3
                                      ? (rank == 1
                                            ? Colors.amber
                                            : rank == 2
                                            ? Colors.grey.shade400
                                            : Colors.orange.shade300)
                                      : Colors.grey.shade200,
                                  shape: BoxShape.circle,
                                ),
                                child: Center(
                                  child: Text(
                                    '$rank',
                                    style: TextStyle(
                                      color: isTop3
                                          ? Colors.white
                                          : Colors.grey.shade700,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                    ),
                                  ),
                                ),
                              ),

                              const SizedBox(width: 16),

                              // 기부자 정보
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      ranking['donorNickname'] ??
                                          ranking['donorHandle'],
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600,
                                        fontFamily: 'Roboto Mono',
                                      ),
                                    ),
                                    Text(
                                      '₩${(ranking['totalAmount'] as num).toStringAsFixed(0)}',
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: Colors.orange.shade600,
                                        fontWeight: FontWeight.bold,
                                        fontFamily: 'Roboto Mono',
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                  ),

                const SizedBox(height: 32),

                // 기부 기록 목록
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '📋 기부 기록',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'Roboto Mono',
                        color: Colors.grey[800],
                      ),
                    ),
                    Text(
                      '${_donationRecords.length}건',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey[600],
                        fontFamily: 'Roboto Mono',
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                if (_isLoading)
                  const Center(child: CircularProgressIndicator())
                else if (_donationRecords.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '아직 기부 기록이 없습니다.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.grey[600],
                        fontFamily: 'Roboto Mono',
                      ),
                    ),
                  )
                else
                  Column(
                    children: [
                      // 기부 기록 리스트
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.grey.shade300),
                        ),
                        child: Column(
                          children: _getCurrentPageRecords().map((record) {
                            final createdAt = DateTime.parse(
                              record['createdAt'],
                            );
                            final timeAgo = _getTimeAgo(createdAt);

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
                                      color: Colors.orange.shade200,
                                      shape: BoxShape.circle,
                                    ),
                                    child: Center(
                                      child: Text(
                                        (record['donorNickname'] ??
                                                record['donorHandle'])
                                            .substring(0, 1)
                                            .toUpperCase(),
                                        style: TextStyle(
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
                                          record['donorNickname'] ??
                                              record['donorHandle'],
                                          style: const TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w600,
                                            fontFamily: 'Roboto Mono',
                                          ),
                                        ),
                                        Text(
                                          timeAgo,
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: Colors.grey[600],
                                            fontFamily: 'Roboto Mono',
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),

                                  // 기부 금액
                                  Text(
                                    '₩${(record['amount'] as num).toStringAsFixed(0)}',
                                    style: TextStyle(
                                      fontSize: 16,
                                      color: Colors.orange.shade600,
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

                      const SizedBox(height: 16),

                      // 페이지네이션
                      if (_totalPages > 1)
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            // 이전 페이지
                            if (_currentPage > 1)
                              IconButton(
                                onPressed: () {
                                  setState(() {
                                    _currentPage--;
                                  });
                                },
                                icon: const Icon(Icons.chevron_left),
                              ),

                            // 페이지 번호들
                            ...List.generate(
                              _totalPages > _maxPages ? _maxPages : _totalPages,
                              (index) {
                                final pageNumber = index + 1;
                                return Container(
                                  margin: const EdgeInsets.symmetric(
                                    horizontal: 4,
                                  ),
                                  child: InkWell(
                                    onTap: () {
                                      setState(() {
                                        _currentPage = pageNumber;
                                      });
                                    },
                                    child: Container(
                                      width: 36,
                                      height: 36,
                                      decoration: BoxDecoration(
                                        color: _currentPage == pageNumber
                                            ? Colors.orange.shade500
                                            : Colors.transparent,
                                        borderRadius: BorderRadius.circular(18),
                                        border: Border.all(
                                          color: _currentPage == pageNumber
                                              ? Colors.orange.shade500
                                              : Colors.grey.shade300,
                                        ),
                                      ),
                                      child: Center(
                                        child: Text(
                                          '$pageNumber',
                                          style: TextStyle(
                                            color: _currentPage == pageNumber
                                                ? Colors.white
                                                : Colors.grey.shade700,
                                            fontWeight: FontWeight.bold,
                                            fontFamily: 'Roboto Mono',
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),

                            // 다음 페이지
                            if (_currentPage < _totalPages)
                              IconButton(
                                onPressed: () {
                                  setState(() {
                                    _currentPage++;
                                  });
                                },
                                icon: const Icon(Icons.chevron_right),
                              ),
                          ],
                        ),
                    ],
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
