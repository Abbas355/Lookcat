import 'package:flutter/material.dart';

class CatProfileAppBar extends StatelessWidget {
  final bool isEmbedded;
  final bool isProfileCheckComplete;
  final bool isOwnCat;
  final bool canFollow;
  final bool isFollowing;
  final bool isPendingRequest;
  final bool isFollowLoading;
  final VoidCallback? onEditProfile;
  final VoidCallback? onCareCertification;
  final VoidCallback? onFollow;
  final VoidCallback? onCancelRequest;
  final VoidCallback? onUnfollow;
  final VoidCallback? onBack;
  final VoidCallback? onDonationSettings;

  const CatProfileAppBar({
    super.key,
    required this.isEmbedded,
    required this.isProfileCheckComplete,
    required this.isOwnCat,
    required this.canFollow,
    required this.isFollowing,
    required this.isPendingRequest,
    required this.isFollowLoading,
    this.onEditProfile,
    this.onCareCertification,
    this.onFollow,
    this.onCancelRequest,
    this.onUnfollow,
    this.onBack,
    this.onDonationSettings,
  });

  @override
  Widget build(BuildContext context) {
    return SliverAppBar(
      backgroundColor: Colors.white,
      expandedHeight: 140.0,
      floating: false,
      pinned: true,
      elevation: 0,
      automaticallyImplyLeading: !isEmbedded,
      leading: isEmbedded
          ? null
          : IconButton(
              icon: const Icon(Icons.arrow_back, color: Colors.black),
              onPressed: onBack ?? () => Navigator.of(context).pop(),
            ),
      actions: [
        if (isProfileCheckComplete)
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_horiz, color: Colors.black),
            padding: EdgeInsets.zero,
            splashRadius: 24,
            onSelected: (String value) {
              if (value == 'edit_profile') {
                onEditProfile?.call();
              } else if (value == 'care_certification') {
                onCareCertification?.call();
              } else if (value == 'donation_settings') {
                onDonationSettings?.call();
              } else if (value == 'follow') {
                onFollow?.call();
              } else if (value == 'cancel_request') {
                onCancelRequest?.call();
              } else if (value == 'unfollow') {
                onUnfollow?.call();
              }
            },
            itemBuilder: (BuildContext context) => [
              if (isOwnCat) ...[
                const PopupMenuItem<String>(
                  value: 'edit_profile',
                  child: Row(
                    children: [
                      Icon(Icons.edit, size: 20, color: Colors.black54),
                      SizedBox(width: 8),
                      Text(
                        '프로필 수정',
                        style: TextStyle(fontFamily: 'Roboto Mono'),
                      ),
                    ],
                  ),
                ),
                const PopupMenuItem<String>(
                  value: 'care_certification',
                  child: Row(
                    children: [
                      Icon(Icons.verified, size: 20, color: Color(0xFF87E419)),
                      SizedBox(width: 8),
                      Text(
                        '케어 인증하기',
                        style: TextStyle(fontFamily: 'Roboto Mono'),
                      ),
                    ],
                  ),
                ),
                const PopupMenuItem<String>(
                  value: 'donation_settings',
                  child: Row(
                    children: [
                      Icon(
                        Icons.monetization_on,
                        size: 20,
                        color: Colors.orange,
                      ),
                      SizedBox(width: 8),
                      Text(
                        '모금 현황',
                        style: TextStyle(fontFamily: 'Roboto Mono'),
                      ),
                    ],
                  ),
                ),
              ],
              if (!isOwnCat && canFollow && !isFollowing && !isPendingRequest)
                PopupMenuItem<String>(
                  value: 'follow',
                  child: Row(
                    children: [
                      const Icon(
                        Icons.favorite_border,
                        size: 20,
                        color: Colors.black54,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        isFollowLoading ? '신청 중...' : '집사 신청',
                        style: const TextStyle(fontFamily: 'Roboto Mono'),
                      ),
                    ],
                  ),
                ),
              if (!isOwnCat && isPendingRequest)
                const PopupMenuItem<String>(
                  value: 'cancel_request',
                  child: Row(
                    children: [
                      Icon(Icons.pending, size: 20, color: Colors.orange),
                      SizedBox(width: 8),
                      Text(
                        '신청 취소',
                        style: TextStyle(fontFamily: 'Roboto Mono'),
                      ),
                    ],
                  ),
                ),
              if (!isOwnCat && isFollowing)
                const PopupMenuItem<String>(
                  value: 'unfollow',
                  child: Row(
                    children: [
                      Icon(Icons.favorite, size: 20, color: Colors.red),
                      SizedBox(width: 8),
                      Text('언팔로우', style: TextStyle(fontFamily: 'Roboto Mono')),
                    ],
                  ),
                ),
            ],
          ),
      ],
      flexibleSpace: FlexibleSpaceBar(
        background: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFFFFE0B2), Color(0xFFFFCC80)],
            ),
          ),
          child: Container(
            decoration: BoxDecoration(color: Colors.black.withOpacity(0.1)),
          ),
        ),
      ),
    );
  }
}
