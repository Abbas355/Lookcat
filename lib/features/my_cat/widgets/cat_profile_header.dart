import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:lookcat_flutter/core/widgets/chip_button.dart';

class CatProfileHeader extends StatelessWidget {
  final bool isLoading;
  final Map<String, dynamic>? catProfile;
  final bool isProfileCheckComplete;
  final bool isOwnCat;
  final bool canFollow;
  final bool isFollowing;
  final bool isPendingRequest;
  final bool isFollowLoading;
  final int followerCount;
  final VoidCallback? onFollow;
  final VoidCallback? onDonate;

  const CatProfileHeader({
    super.key,
    required this.isLoading,
    required this.catProfile,
    required this.isProfileCheckComplete,
    required this.isOwnCat,
    required this.canFollow,
    required this.isFollowing,
    required this.isPendingRequest,
    required this.isFollowLoading,
    required this.followerCount,
    this.onFollow,
    this.onDonate,
  });

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return Transform.translate(
        offset: const Offset(0, 0),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Container(
                    width: 88,
                    height: 88,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.grey[300],
                    ),
                  ),
                  Container(
                    width: 80,
                    height: 32,
                    decoration: BoxDecoration(
                      color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                width: 120,
                height: 24,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(height: 8),
              Container(
                width: 80,
                height: 16,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(height: 16),
              _CatStatsAndInfo(catProfile: catProfile),
              const SizedBox(height: 24),
            ],
          ),
        ),
      );
    }

    return Transform.translate(
      offset: const Offset(0, 0),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                CircleAvatar(
                  radius: 44,
                  backgroundColor: Colors.white,
                  child: ClipOval(
                    child: catProfile?['profile_img'] != null
                        ? CachedNetworkImage(
                            imageUrl: catProfile!['profile_img'],
                            width: 80,
                            height: 80,
                            fit: BoxFit.cover,
                            placeholder: (context, url) => Container(
                              width: 80,
                              height: 80,
                              color: Colors.grey[300],
                              child: const Center(
                                child: CircularProgressIndicator(
                                  color: Color(0xFF87E419),
                                  strokeWidth: 2,
                                ),
                              ),
                            ),
                            errorWidget: (context, url, error) => Container(
                              width: 80,
                              height: 80,
                              color: Colors.grey[300],
                              child: const Icon(
                                Icons.pets,
                                color: Colors.grey,
                                size: 40,
                              ),
                            ),
                          )
                        : Container(
                            width: 80,
                            height: 80,
                            color: Colors.grey[300],
                            child: const Icon(
                              Icons.pets,
                              color: Colors.grey,
                              size: 40,
                            ),
                          ),
                  ),
                ),
                Row(
                  children: [
                    if (isProfileCheckComplete && !isOwnCat) ...[
                      // 기부하기 버튼 (항상 표시)
                      ChipButton(
                        label: '기부하기',
                        color: Colors.orange,
                        onPressed: onDonate,
                      ),
                      const SizedBox(width: 12),
                      // 집사 신청 관련 버튼들
                      if (canFollow) ...[
                        if (!isFollowing && !isPendingRequest)
                          ChipButton(
                            label: isFollowLoading ? '신청 중...' : '집사 신청',
                            color: const Color(0xFF87E419),
                            onPressed: isFollowLoading ? null : onFollow,
                          )
                        else if (isPendingRequest)
                          const ChipButton(
                            label: '신청 대기 중',
                            color: Colors.orange,
                          )
                        else if (isFollowing)
                          ChipButton(
                            label: '집사 ${followerCount}명',
                            color: const Color(0xFF87E419),
                          ),
                      ],
                    ],
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              catProfile?['cat_name'] ?? '고양이',
              style: const TextStyle(
                color: Colors.black,
                fontSize: 24,
                fontWeight: FontWeight.bold,
                fontFamily: 'Roboto Mono',
              ),
            ),
            const SizedBox(height: 4),
            if (catProfile?['cat_handle'] != null) ...[
              Text(
                '@${catProfile!['cat_handle']}',
                style: TextStyle(
                  color: Colors.grey[600],
                  fontSize: 16,
                  fontFamily: 'Roboto Mono',
                ),
              ),
              const SizedBox(height: 8),
            ],
            Text(
              catProfile?['bio'] ?? '귀여운 고양이입니다 🐱\n매일 새로운 모험을 떠나요!',
              style: TextStyle(
                color: Colors.grey[600],
                fontSize: 14,
                fontFamily: 'Roboto Mono',
                height: 1.4,
              ),
            ),
            const SizedBox(height: 16),
            _CatStatsAndInfo(catProfile: catProfile),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

class _CatStatsAndInfo extends StatelessWidget {
  final Map<String, dynamic>? catProfile;

  const _CatStatsAndInfo({required this.catProfile});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 4,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.start,
            children: [
              _StatRow('출생지', catProfile?['hometown'] ?? '캣닢언덕'),
              const SizedBox(height: 8),
              _StatRow('나이', _calculateAge(catProfile?['birthday'])),
              const SizedBox(height: 8),
              _StatRow('집사', catProfile?['user_handle'] ?? '미상'),
              const SizedBox(height: 16),
              const _ActivityHeatmap(),
            ],
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          flex: 5,
          child: AspectRatio(
            aspectRatio: 1.0,
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                color: Colors.orange[100],
              ),
              child: const Center(
                child: Icon(Icons.home, size: 40, color: Colors.orange),
              ),
            ),
          ),
        ),
      ],
    );
  }

  String _calculateAge(String? birthday) {
    if (birthday == null || birthday.isEmpty) return '미상';
    try {
      final birthDate = DateTime.parse(birthday);
      final now = DateTime.now();
      final age = now.difference(birthDate).inDays ~/ 365;
      return '${age}살';
    } catch (e) {
      return '미상';
    }
  }
}

class _StatRow extends StatelessWidget {
  final String label;
  final String value;

  const _StatRow(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 50,
          child: Text(
            label,
            style: TextStyle(
              color: Colors.grey[600],
              fontSize: 14,
              fontFamily: 'Roboto Mono',
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              color: Colors.black,
              fontSize: 14,
              fontWeight: FontWeight.bold,
              fontFamily: 'Roboto Mono',
            ),
          ),
        ),
      ],
    );
  }
}

class _ActivityHeatmap extends StatelessWidget {
  const _ActivityHeatmap();

  @override
  Widget build(BuildContext context) {
    const int weeks = 20;
    const int daysPerWeek = 7;

    final List<List<int>> weeklyData = List.generate(
      weeks,
      (_) =>
          List.generate(daysPerWeek, (_) => (DateTime.now().millisecond % 5)),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '활동',
          style: TextStyle(
            color: Colors.grey[600],
            fontSize: 12,
            fontFamily: 'Roboto Mono',
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 60,
          child: Column(
            children: List.generate(daysPerWeek, (dayIndex) {
              return Expanded(
                child: Row(
                  children: List.generate(weeks, (weekIndex) {
                    final activity = weeklyData[weekIndex][dayIndex];
                    return Expanded(
                      child: Container(
                        margin: const EdgeInsets.all(0.5),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(1),
                          color: _getActivityColor(activity),
                        ),
                      ),
                    );
                  }),
                ),
              );
            }),
          ),
        ),
      ],
    );
  }

  Color _getActivityColor(int level) {
    switch (level) {
      case 0:
        return Colors.grey[200]!;
      case 1:
        return const Color(0xFF87E419).withOpacity(0.3);
      case 2:
        return const Color(0xFF87E419).withOpacity(0.5);
      case 3:
        return const Color(0xFF87E419).withOpacity(0.7);
      case 4:
        return const Color(0xFF87E419);
      default:
        return Colors.grey[200]!;
    }
  }
}
