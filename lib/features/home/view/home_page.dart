import 'package:flutter/material.dart';
import 'package:lookcat_flutter/features/community/view/community_page.dart';
import 'package:lookcat_flutter/features/feed/view/feed_page.dart';
import 'package:lookcat_flutter/features/notification/view/notification_page.dart';
import 'package:lookcat_flutter/features/profile/view/my_section_page.dart';
import 'package:lookcat_flutter/features/home/widgets/bottom_navigation.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  _HomePageState createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _currentIndex = 0;

  final List<Widget> _pages = [
    const FeedPage(),
    const CommunityPage(),
    const NotificationPage(),
    const MySectionPage(),
  ];

  void _onTabTapped(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: _pages,
      ),
      bottomNavigationBar: BottomNavigation(
        currentIndex: _currentIndex,
        onTap: _onTabTapped,
      ),
    );
  }
} 