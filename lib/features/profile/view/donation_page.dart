import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:lookcat_flutter/services/graphql_service.dart';
import 'package:lookcat_flutter/features/profile/view/DonationFillSlider.dart';

class DonationPage extends StatefulWidget {
  final String? userHandle;
  final String? userName;

  const DonationPage({super.key, this.userHandle, this.userName});

  @override
  State<DonationPage> createState() => _DonationPageState();
}

class _DonationPageState extends State<DonationPage> {
  final GraphQLService _graphQLService = GraphQLService();

  List<Map<String, dynamic>> _donationRequests = [];
  bool _isLoading = false;

  // state
  final Map<String, double> _donationAmounts = {}; // requestId -> amount
  bool _isProcessing = false;

  // filters
  String _categoryFilter = '전체';

  @override
  void initState() {
    super.initState();
    _loadDonationRequests();
  }

  Future<void> _loadDonationRequests() async {
    if (widget.userHandle == null) return;

    setState(() => _isLoading = true);
    try {
      final requests = await _graphQLService.getUserDonationRequests(
        userHandle: widget.userHandle!,
        limit: 50,
        offset: 0,
      );

      final formatted = requests.map((r) {
        // GraphQL 응답 필드명을 기존 코드와 맞춤
        return {
          'req_handle': r['reqHandle'] ?? '',
          'userHandle': r['userHandle'] ?? '', // userHandle 필드 추가
          'title': r['title'] ?? '제목 없음',
          'description': r['description'] ?? '설명 없음',
          'goodsName': r['goodsName'] ?? '상품명 없음',
          'TargetAmount': (r['targetAmount'] ?? 0.0).toDouble(),
          'donatedAmount': (r['donatedAmount'] ?? 0.0).toDouble(),
          'createdAt': _parseDateTime(r['createdAt']),
          'category': _getCategoryFromGoodsName(r['goodsName'] ?? ''),
        };
      }).toList();

      setState(() {
        _donationRequests = formatted;
        for (final r in formatted) {
          _donationAmounts[r['req_handle'] as String] =
              _donationAmounts[r['req_handle']] ?? 0.0;
        }
      });
    } catch (e) {
      debugPrint('load error: $e');
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('기부 요청 목록 로드 실패: $e')));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // GraphQL 응답의 DateTime 파싱 헬퍼
  DateTime _parseDateTime(dynamic v) {
    if (v is DateTime) return v;
    if (v is String) {
      try {
        return DateTime.parse(v);
      } catch (_) {}
    }
    return DateTime.now();
  }

  // 상품명에서 카테고리 추출 (기존 더미 데이터와 동일한 카테고리 사용)
  String _getCategoryFromGoodsName(String goodsName) {
    final lowerName = goodsName.toLowerCase();
    if (lowerName.contains('사료') ||
        lowerName.contains('feed') ||
        lowerName.contains('food')) {
      return '사료';
    } else if (lowerName.contains('모래') ||
        lowerName.contains('sand') ||
        lowerName.contains('litter')) {
      return '모래';
    } else if (lowerName.contains('장난감') ||
        lowerName.contains('toy') ||
        lowerName.contains('play')) {
      return '장난감';
    } else if (lowerName.contains('의료') ||
        lowerName.contains('medical') ||
        lowerName.contains('medicine')) {
      return '의료';
    } else if (lowerName.contains('용품') ||
        lowerName.contains('supply') ||
        lowerName.contains('accessory')) {
      return '용품';
    } else {
      return '용품'; // 기본값
    }
  }

  // ---------- UI helpers ----------
  String _won(num n) {
    final s = n.toStringAsFixed(0);
    return '₩' +
        s.replaceAllMapped(
          RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
          (m) => '${m[1]},',
        );
  }

  IconData _categoryIcon(String c) {
    switch (c) {
      case '사료':
        return Icons.restaurant;
      case '모래':
        return Icons.beach_access;
      case '장난감':
        return Icons.toys;
      case '의료':
        return Icons.medical_services;
      case '용품':
        return Icons.pets;
      default:
        return Icons.shopping_bag;
    }
  }

  String _timeAgo(DateTime t) {
    final d = DateTime.now().difference(t);
    if (d.inDays > 0) return '${d.inDays}일 전';
    if (d.inHours > 0) return '${d.inHours}시간 전';
    if (d.inMinutes > 0) return '${d.inMinutes}분 전';
    return '방금 전';
  }

  double _totalAmount() => _donationAmounts.values.fold(0.0, (a, b) => a + b);

  // 남은 기부 가능액 (goal - received - setAmount)
  double _remainingFor(Map<String, dynamic> r) {
    final goal = (r['TargetAmount'] as num).toDouble();
    final received = (r['donatedAmount'] as num).toDouble();
    final setAmt = _donationAmounts[r['req_handle']] ?? 0.0;
    return (goal - received - setAmt).clamp(0, goal);
  }

  void _addQuick(String id, double add, Map<String, dynamic> r) {
    final remain = _remainingFor(r);
    if (remain <= 0) return;
    setState(() {
      final cur = _donationAmounts[id] ?? 0.0;
      _donationAmounts[id] = (cur + add).clamp(0, remain + cur);
    });
  }

  void _setExactAmount(String id, double amount, Map<String, dynamic> r) {
    final goalLeft =
        (r['TargetAmount'] as num).toDouble() -
        (r['donatedAmount'] as num).toDouble();
    setState(() {
      _donationAmounts[id] = amount.clamp(0, goalLeft);
    });
  }

  Future<void> _openAmountSheet(Map<String, dynamic> r) async {
    final id = r['req_handle'] as String;
    final controller = TextEditingController(
      text: (_donationAmounts[id] ?? 0).toStringAsFixed(0),
    );
    final remainTotal =
        (r['TargetAmount'] as num).toDouble() -
        (r['donatedAmount'] as num).toDouble();

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.only(
            left: 16,
            right: 16,
            top: 16,
            bottom: 16 + MediaQuery.of(ctx).viewInsets.bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Text(
                r['goodsName'],
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  fontFamily: 'Roboto Mono',
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '남은 금액 ${_won(remainTotal)}',
                style: TextStyle(
                  color: Colors.grey.shade600,
                  fontFamily: 'Roboto Mono',
                ),
              ),
              const SizedBox(height: 16),

              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: controller,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        prefixText: '₩',
                        labelText: '기부 금액',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  ElevatedButton(
                    onPressed: () {
                      final v =
                          double.tryParse(
                            controller.text.replaceAll(',', ''),
                          ) ??
                          0;
                      _setExactAmount(id, v, r);
                      Navigator.pop(ctx);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green.shade600,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 16,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      '적용',
                      style: TextStyle(fontFamily: 'Roboto Mono'),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final a in [1000, 5000, 10000, 20000])
                    OutlinedButton(
                      onPressed: () {
                        _addQuick(id, a.toDouble(), r);
                        controller.text = (_donationAmounts[id] ?? 0)
                            .toStringAsFixed(0);
                      },
                      style: OutlinedButton.styleFrom(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        '+${_won(a)}',
                        style: const TextStyle(fontFamily: 'Roboto Mono'),
                      ),
                    ),
                  OutlinedButton(
                    onPressed: () {
                      _setExactAmount(id, remainTotal.toDouble(), r);
                      controller.text = (_donationAmounts[id] ?? 0)
                          .toStringAsFixed(0);
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      backgroundColor: Colors.green.shade600,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(
                      '남은 금액 채우기',
                      style: const TextStyle(fontFamily: 'Roboto Mono'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
    setState(() {}); // 갱신
  }

  Future<void> _processDonations() async {
    final total = _totalAmount();
    if (total <= 0) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('기부할 금액을 설정해주세요.')));
      return;
    }

    setState(() => _isProcessing = true);
    try {
      // 현재 로그인된 사용자 정보 가져오기
      final currentUser = await _graphQLService.getCurrentUserInfo();
      if (currentUser == null) {
        throw Exception('로그인된 사용자 정보를 가져올 수 없습니다.');
      }

      final donorHandle = currentUser['handle'] as String?;
      if (donorHandle == null || donorHandle.isEmpty) {
        throw Exception('사용자 핸들을 가져올 수 없습니다.');
      }

      // 각 기부 요청에 대해 개별적으로 기부 처리
      for (final request in _donationRequests) {
        final amount = _donationAmounts[request['req_handle']] ?? 0.0;
        if (amount <= 0) continue;

        try {
          await _graphQLService.processDonation(
            donorHandle: donorHandle,
            recipientHandle: request['userHandle'] ?? widget.userHandle ?? '',
            targetType: 'donation_request',
            donationType: 'money',
            amount: amount,
            currency: 'KRW',
            itemHandle: request['req_handle'],
            itemAmount: amount,
          );
        } catch (e) {
          debugPrint('기부 처리 실패 (${request['req_handle']}): $e');
          // 개별 기부 실패는 로그만 남기고 계속 진행
        }
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('총 ${_won(total)} 기부가 완료되었습니다!'),
          backgroundColor: Colors.green.shade600,
        ),
      );

      // 기부 완료 후 금액 초기화
      for (final r in _donationRequests) {
        _donationAmounts[r['req_handle']] = 0.0;
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('기부 처리 중 오류가 발생했습니다: $e')));
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  // ----------------- build -----------------
  @override
  Widget build(BuildContext context) {
    final categories = [
      '전체',
      ...{for (final r in _donationRequests) (r['category'] as String)},
    ].toList();

    final filtered = _donationRequests.where((r) {
      final cOk = _categoryFilter == '전체' || r['category'] == _categoryFilter;
      return cOk;
    }).toList();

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
          '기부하기',
          style: TextStyle(
            color: Colors.black,
            fontFamily: 'Roboto Mono',
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
      ),
      body: RefreshIndicator(
        onRefresh: _loadDonationRequests,
        child: _isLoading
            ? ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: const [
                  SizedBox(height: 160),
                  Center(child: CircularProgressIndicator()),
                  SizedBox(height: 160),
                ],
              )
            : Column(
                children: [
                  // 헤더
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
                    decoration: BoxDecoration(
                      color: Colors.green.shade50,
                      border: Border(
                        bottom: BorderSide(color: Colors.grey.shade200),
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: Colors.green.shade300,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.favorite,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${widget.userName ?? '사용자'}님을 돕기',
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  fontFamily: 'Roboto Mono',
                                ),
                              ),
                              Text(
                                '필요한 물품을 기부로 채워주세요',
                                style: TextStyle(
                                  color: Colors.grey.shade700,
                                  fontFamily: 'Roboto Mono',
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  // 필터
                  Container(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                    alignment: Alignment.centerLeft,
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        for (final c in categories)
                          ChoiceChip(
                            label: Text(
                              c,
                              style: const TextStyle(fontFamily: 'Roboto Mono'),
                            ),
                            selected: _categoryFilter == c,
                            onSelected: (_) =>
                                setState(() => _categoryFilter = c),
                          ),
                      ],
                    ),
                  ),

                  // 목록
                  Expanded(
                    child: filtered.isEmpty
                        ? _emptyState()
                        : ListView.separated(
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                            itemCount: filtered.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 12),
                            itemBuilder: (context, i) {
                              final r = filtered[i];
                              return _DonationCard(
                                data: r,
                                setAmount:
                                    _donationAmounts[r['req_handle']] ?? 0,
                                onQuickAdd: (v) =>
                                    _addQuick(r['req_handle'], v, r),
                                onOpenSheet: () => _openAmountSheet(r),
                                onChangedAmount: (v) => setState(() {
                                  _donationAmounts[r['req_handle']] = v;
                                }),
                                timeAgo: _timeAgo(r['createdAt']),
                                won: _won,
                                categoryIcon: _categoryIcon(r['category']),
                              );
                            },
                          ),
                  ),

                  _summaryBar(),
                ],
              ),
      ),
    );
  }

  Widget _emptyState() => Center(
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.inbox_outlined, size: 80, color: Colors.grey.shade400),
        const SizedBox(height: 16),
        Text(
          '표시할 요청이 없습니다',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.grey.shade600,
            fontFamily: 'Roboto Mono',
          ),
        ),
        const SizedBox(height: 6),
        Text(
          '필터를 바꾸거나 새로고침 해보세요',
          style: TextStyle(
            color: Colors.grey.shade500,
            fontFamily: 'Roboto Mono',
          ),
        ),
      ],
    ),
  );

  Widget _summaryBar() {
    final total = _totalAmount();
    final count = _donationAmounts.values.where((v) => v > 0).length;
    final enabled = total > 0 && !_isProcessing;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Colors.grey.shade200)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 8,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '총 기부 금액',
                  style: TextStyle(
                    color: Colors.grey.shade600,
                    fontFamily: 'Roboto Mono',
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _won(total),
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.green.shade700,
                    fontFamily: 'Roboto Mono',
                  ),
                ),
                if (count > 0)
                  Text(
                    '$count개 품목 선택됨',
                    style: TextStyle(
                      color: Colors.grey.shade600,
                      fontFamily: 'Roboto Mono',
                      fontSize: 12,
                    ),
                  ),
              ],
            ),
          ),
          SizedBox(
            height: 52,
            child: ElevatedButton(
              onPressed: enabled ? _processDonations : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green.shade600,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 22),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                elevation: enabled ? 3 : 0,
              ),
              child: _isProcessing
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation(Colors.white),
                      ),
                    )
                  : const Text(
                      '기부하기',
                      style: TextStyle(
                        fontFamily: 'Roboto Mono',
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

// ------------------ Card widget ------------------
class _DonationCard extends StatelessWidget {
  final Map<String, dynamic> data;
  final double setAmount;
  final void Function(double) onQuickAdd;
  final VoidCallback onOpenSheet;
  final ValueChanged<double> onChangedAmount; // NEW
  final String timeAgo;
  final String Function(num) won;
  final IconData categoryIcon;

  const _DonationCard({
    required this.data,
    required this.setAmount,
    required this.onQuickAdd,
    required this.onOpenSheet,
    required this.onChangedAmount, // NEW
    required this.timeAgo,
    required this.won,
    required this.categoryIcon,
  });

  @override
  Widget build(BuildContext context) {
    final price = (data['TargetAmount'] as num).toDouble();
    final donated = (data['donatedAmount'] as num).toDouble();
    final categoryColor = Colors.blue.shade400; // 카테고리 기반 고정 색상

    return Card(
      elevation: 2,
      shadowColor: Colors.black.withOpacity(0.05),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // top row
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: categoryColor.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(categoryIcon, color: categoryColor),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        data['title'],
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          fontFamily: 'Roboto Mono',
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.grey.shade200,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              data['category'],
                              style: const TextStyle(
                                fontSize: 12,
                                fontFamily: 'Roboto Mono',
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Icon(
                            Icons.access_time,
                            size: 14,
                            color: Colors.grey.shade500,
                          ),
                          const SizedBox(width: 2),
                          Text(
                            timeAgo,
                            style: TextStyle(
                              color: Colors.grey.shade600,
                              fontSize: 12,
                              fontFamily: 'Roboto Mono',
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                // price
                Text(
                  won(price),
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontFamily: 'Roboto Mono',
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            // >>> 커스텀 원웨이 슬라이더 적용 <<<
            DonationFillSlider(
              goal: price,
              received: donated,
              value: setAmount,
              step: 1000,
              onChanged: onChangedAmount,
            ),

            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '받은 금액 ${won(donated)}',
                  style: TextStyle(
                    color: Colors.grey.shade600,
                    fontSize: 12,
                    fontFamily: 'Roboto Mono',
                  ),
                ),
                Text(
                  '설정 금액 ${won(setAmount)}',
                  style: TextStyle(
                    color: Colors.green.shade700,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    fontFamily: 'Roboto Mono',
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),
            // quick add row
            Row(
              children: [
                for (final v in const [1000.0, 5000.0])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: OutlinedButton(
                      onPressed: () => onQuickAdd(v),
                      style: OutlinedButton.styleFrom(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                      ),
                      child: Text(
                        '+${v == 1000 ? "1천" : "5천"}',
                        style: const TextStyle(fontFamily: 'Roboto Mono'),
                      ),
                    ),
                  ),
                const Spacer(),
                TextButton.icon(
                  onPressed: onOpenSheet,
                  icon: const Icon(Icons.tune, size: 18),
                  label: const Text(
                    '상세/직접입력',
                    style: TextStyle(fontFamily: 'Roboto Mono'),
                  ),
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.blue.shade700,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
