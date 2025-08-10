import 'package:flutter/material.dart';
import '../../../../services/graphql_service.dart' as gqls;

class UserAvatar extends StatelessWidget {
  final bool isAnonymous;
  final String? userHandle;
  final double size;

  const UserAvatar({
    super.key,
    required this.isAnonymous,
    required this.userHandle,
    this.size = 44,
  });

  @override
  Widget build(BuildContext context) {
    final double radius = size / 2;

    if (isAnonymous || userHandle == null || userHandle!.isEmpty) {
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF87E419), Color(0xFF6BC91A)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(radius),
        ),
        child: const Icon(Icons.person, color: Colors.white, size: 24),
      );
    }

    return FutureBuilder<String?>(
      future: gqls.GraphQLService().getProfileImageUrlByHandle(
        userHandle!.trim(),
      ),
      builder: (context, snapshot) {
        final String? url = snapshot.data;
        if (url == null || url.isEmpty) {
          return CircleAvatar(
            radius: radius,
            backgroundColor: Colors.grey[300],
            child: const Icon(Icons.person, color: Colors.white),
          );
        }
        return CircleAvatar(
          radius: radius,
          backgroundImage: NetworkImage(url),
          backgroundColor: Colors.transparent,
        );
      },
    );
  }
}
