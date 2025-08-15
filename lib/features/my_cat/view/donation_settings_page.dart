import 'package:flutter/material.dart';
import 'package:lookcat_flutter/services/graphql_service.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class DonationSettingsPage extends StatefulWidget {
  final String? catHandle;
  final String? catName;

  const DonationSettingsPage({super.key, this.catHandle, this.catName});

  @override
  State<DonationSettingsPage> createState() => _DonationSettingsPageState();
}

class _DonationSettingsPageState extends State<DonationSettingsPage> {
  double _donationAmount = 1000.0;
  final double _minAmount = 1000.0;
  final double _maxAmount = 10000.0;
  final double _stepAmount = 250.0;

  bool _isLoading = false;
  final GraphQLService _graphQLService = GraphQLService();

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
          '기부 설정',
          style: TextStyle(
            color: Colors.black,
            fontFamily: 'Roboto Mono',
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 고양이 정보
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.orange.shade50,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.orange.shade200),
              ),
              child: Row(
                children: [
                  Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      color: Colors.orange.shade200,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.pets,
                      color: Colors.white,
                      size: 30,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.catName ?? '고양이',
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            fontFamily: 'Roboto Mono',
                          ),
                        ),
                        if (widget.catHandle != null)
                          Text(
                            '@${widget.catHandle}',
                            style: TextStyle(
                              fontSize: 14,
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

            const SizedBox(height: 32),

            // 기부 금액 설정
            Text(
              '기부 금액 설정',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                fontFamily: 'Roboto Mono',
                color: Colors.grey[800],
              ),
            ),

            const SizedBox(height: 16),

            // 금액 표시
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.orange.shade100,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.orange.shade300),
              ),
              child: Column(
                children: [
                  Text(
                    '₩${_donationAmount.toInt()}',
                    style: TextStyle(
                      fontSize: 36,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'Roboto Mono',
                      color: Colors.orange.shade800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '기부하실 금액을 설정해주세요',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey[600],
                      fontFamily: 'Roboto Mono',
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // 슬라이더
            SliderTheme(
              data: SliderTheme.of(context).copyWith(
                activeTrackColor: Colors.orange.shade400,
                inactiveTrackColor: Colors.grey.shade300,
                thumbColor: Colors.orange.shade600,
                overlayColor: Colors.orange.shade200.withOpacity(0.3),
                valueIndicatorColor: Colors.orange.shade600,
                valueIndicatorTextStyle: const TextStyle(
                  color: Colors.white,
                  fontFamily: 'Roboto Mono',
                  fontSize: 14,
                ),
              ),
              child: Slider(
                value: _donationAmount,
                min: _minAmount,
                max: _maxAmount,
                divisions: ((_maxAmount - _minAmount) / _stepAmount).round(),
                label: '₩${_donationAmount.toInt()}',
                onChanged: (value) {
                  setState(() {
                    _donationAmount = value;
                  });
                },
              ),
            ),

            // 금액 범위 표시
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '₩${_minAmount.toInt()}',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[600],
                    fontFamily: 'Roboto Mono',
                  ),
                ),
                Text(
                  '₩${_maxAmount.toInt()}',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[600],
                    fontFamily: 'Roboto Mono',
                  ),
                ),
              ],
            ),

            const SizedBox(height: 32),

            // 기부 버튼
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _handleDonation,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.orange.shade500,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  elevation: 2,
                ),
                child: _isLoading
                    ? const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.favorite, size: 24),
                          const SizedBox(width: 8),
                          Text(
                            '기부하기',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              fontFamily: 'Roboto Mono',
                            ),
                          ),
                        ],
                      ),
              ),
            ),

            const SizedBox(height: 16),

            // 안내 문구
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.info_outline,
                    color: Colors.blue.shade600,
                    size: 20,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      '설정한 금액으로 ${widget.catName ?? '고양이'}에게 기부됩니다. 기부는 즉시 처리되며 취소할 수 없습니다.',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey[700],
                        fontFamily: 'Roboto Mono',
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _handleDonation() async {
    if (widget.catHandle == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('고양이 정보를 찾을 수 없습니다.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      // 현재 사용자 핸들 가져오기 (실제로는 인증된 사용자 정보에서 가져와야 함)
      final currentUserHandle = await const FlutterSecureStorage().read(
        key: 'userHandle',
      );
      if (currentUserHandle == null) {
        throw Exception('사용자 정보를 찾을 수 없습니다. 다시 로그인해주세요.');
      }

      // GraphQL API 호출
      final result = await _graphQLService.processDonation(
        donorHandle: currentUserHandle,
        recipientHandle: widget.catHandle!,
        targetType: 'cat', // 고양이 대상
        donationType: 'cash', // 현금 기부
        amount: _donationAmount,
        currency: 'KRW', // 기본값으로 KRW 사용
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('₩${_donationAmount.toInt()} 기부가 완료되었습니다!'),
            backgroundColor: Colors.green,
          ),
        );

        // 성공 후 이전 페이지로 돌아가기
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('기부 처리 중 오류가 발생했습니다: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }
}
