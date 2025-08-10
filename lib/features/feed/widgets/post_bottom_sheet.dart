import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../models/post.dart';

class PostBottomSheet {
  Widget optionIcon(
    BuildContext context, {
    required Post post,
    required bool isOwnPost,
    void Function(String)? onDelete,
    void Function(String)? onReport,
    void Function(String)? onShare,
    required bool isOwnCatPost,
  }) {
    return IconButton(
      icon: const Icon(Icons.more_horiz, size: 20),
      color: Colors.grey[600],
      onPressed: () {
        _openOptionsSheet(
          context,
          post: post,
          isOwnPost: isOwnPost,
          isOwnCatPost: isOwnCatPost,
          onDelete: onDelete,
          onReport: onReport,
          onShare: onShare,
        );
      },
      splashRadius: 18,
      constraints: const BoxConstraints(),
      padding: const EdgeInsets.all(6),
    );
  }

  Future<void> _openOptionsSheet(
    BuildContext context, {
    required Post post,
    required bool isOwnPost,
    void Function(String)? onDelete,
    void Function(String)? onReport,
    void Function(String)? onShare,
    required bool isOwnCatPost,
  }) async {
    await showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          padding: const EdgeInsets.only(top: 8, bottom: 8),
          decoration: BoxDecoration(
            color:
                Theme.of(context).bottomSheetTheme.backgroundColor ??
                Theme.of(context).scaffoldBackgroundColor,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(16),
              topRight: Radius.circular(16),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _sheetHandle(context),
              _row(
                context,
                icon: Icons.link,
                text: '링크 복사',
                onTap: () async {
                  final link = 'https://lookcat.com/post/${post.postID}';
                  await Clipboard.setData(ClipboardData(text: link));
                  Navigator.pop(context);
                  ScaffoldMessenger.maybeOf(
                    context,
                  )?.showSnackBar(const SnackBar(content: Text('링크를 복사했어요')));
                },
                isPrimary: true,
              ),
              _row(
                context,
                icon: Icons.ios_share_outlined,
                text: '공유하기',
                onTap: () {
                  Navigator.pop(context);
                  final preview = post.content.length > 140
                      ? '${post.content.substring(0, 140)}…'
                      : post.content;
                  Share.share(
                    '$preview\nby ${post.nickname}\n(post: ${post.postID})',
                  );
                  onShare?.call(post.postID);
                },
                isPrimary: true,
              ),
              if (isOwnPost || isOwnCatPost)
                _row(
                  context,
                  icon: Icons.delete_outline,
                  text: '삭제하기',
                  onTap: () {
                    Navigator.pop(context);
                    onDelete?.call(post.postID);
                  },
                )
              else
                _row(
                  context,
                  icon: Icons.report_outlined,
                  text: '신고하기',
                  onTap: () {
                    Navigator.pop(context);
                    onReport?.call(post.postID);
                  },
                ),
            ],
          ),
        );
      },
    );
  }

  Future<void> openRepostSheet(
    BuildContext context, {
    required Post post,
    required void Function(String) onRepost,
  }) async {
    await showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          padding: const EdgeInsets.only(top: 8, bottom: 8),
          decoration: BoxDecoration(
            color:
                Theme.of(context).bottomSheetTheme.backgroundColor ??
                Theme.of(context).scaffoldBackgroundColor,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(16),
              topRight: Radius.circular(16),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _sheetHandle(context),
              _row(
                context,
                icon: Icons.repeat,
                text: '리포스트',
                onTap: () {
                  Navigator.pop(context);
                  onRepost(post.postID);
                },
                isPrimary: true,
              ),
              // 인용 리포스트는 백엔드 스키마가 필요하므로 보류
            ],
          ),
        );
      },
    );
  }

  Widget _sheetHandle(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      width: 36,
      height: 5,
      decoration: BoxDecoration(
        color: Theme.of(context).dividerColor,
        borderRadius: BorderRadius.circular(10),
      ),
    );
  }

  Widget _row(
    BuildContext context, {
    required IconData icon,
    required String text,
    required VoidCallback onTap,
    bool isPrimary = false,
  }) {
    return ListTile(
      leading: Icon(
        icon,
        color: isPrimary ? const Color(0xFF87E419) : Colors.grey[700],
      ),
      title: Text(
        text,
        style: TextStyle(
          color: isPrimary ? const Color(0xFF1F2937) : Colors.grey[800],
          fontWeight: FontWeight.w500,
          fontFamily: 'Roboto Mono',
        ),
      ),
      onTap: onTap,
    );
  }
}
