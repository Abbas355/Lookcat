import 'package:flutter/material.dart';
import 'package:lookcat_flutter/core/session/user_session.dart';
import '../models/post.dart';
import 'post_bottom_sheet.dart';

class PostHeader extends StatelessWidget {
  final Post post;
  final Color textColor;
  final Color? secondaryTextColor;
  final bool? isOwnPostFlag;
  final void Function(String)? onDelete;
  final void Function(String)? onReport;
  final void Function(String)? onShare;
  final VoidCallback onProfileTap;

  const PostHeader({
    super.key,
    required this.post,
    required this.textColor,
    required this.secondaryTextColor,
    required this.isOwnPostFlag,
    required this.onDelete,
    required this.onReport,
    required this.onShare,
    required this.onProfileTap,
  });

  @override
  Widget build(BuildContext context) {
    final session = UserSession.instance;
    final isOwnByUser =
        session.currentUserHandle != null &&
        session.currentUserHandle == post.userHandle;
    final isOwnedCat = session.ownedCatHandles.contains(post.userHandle);
    final canDelete = (isOwnByUser || isOwnedCat || (isOwnPostFlag ?? false));

    return GestureDetector(
      onTap: onProfileTap,
      child: Row(
        children: [
          Expanded(
            child: RichText(
              overflow: TextOverflow.ellipsis,
              text: TextSpan(
                style: DefaultTextStyle.of(context).style,
                children: [
                  TextSpan(
                    text: post.nickname,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      color: textColor,
                      fontFamily: 'Roboto Mono',
                    ),
                  ),
                  TextSpan(
                    text: ' ${post.userHandle}',
                    style: TextStyle(
                      fontSize: 15,
                      color: secondaryTextColor,
                      fontFamily: 'Roboto Mono',
                    ),
                  ),
                  TextSpan(
                    text: ' · ${post.timeAgo}',
                    style: TextStyle(
                      fontSize: 15,
                      color: secondaryTextColor,
                      fontFamily: 'Roboto Mono',
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          if (isOwnPostFlag != null)
            PostBottomSheet().optionIcon(
              context,
              post: post,
              isOwnPost: canDelete,
              isOwnCatPost: isOwnedCat,
              onDelete: onDelete,
              onReport: onReport,
              onShare: onShare,
            ),
        ],
      ),
    );
  }
}
