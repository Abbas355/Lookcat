import 'package:flutter/material.dart';
import 'package:lookcat_flutter/features/community/view/community_page.dart';
import 'package:lookcat_flutter/features/feed/view/feed_page.dart';
import 'package:lookcat_flutter/features/notification/view/notification_page.dart';
import 'package:lookcat_flutter/features/profile/view/my_section_page.dart';
import 'package:lookcat_flutter/features/home/widgets/animated_bottom_navigation.dart';
import 'package:lookcat_flutter/features/notification/services/push_notification_service.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  _HomePageState createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _currentIndex = 0;
  bool _isBottomNavVisible = true;
  double _lastScrollOffset = 0.0;

  final List<Widget> _pages = [
    const FeedPage(),
    const CommunityPage(),
    const NotificationPage(),
    const Center(
      child: Text('My Section Placeholder'),
    ), // Placeholder for My section
  ];

  void _onTabTapped(int index) {
    if (index == 3) {
      // Navigate to My Section page
      Navigator.of(
        context,
      ).push(MaterialPageRoute(builder: (context) => const MySectionPage()));
    } else {
      setState(() {
        _currentIndex = index;
      });
    }
  }

  @override
  void initState() {
    super.initState();
    // 로그인 완료 후 홈 진입 시점에서 한 번 더 등록 시도 (토큰 레이스 대비)
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await PushNotificationService().registerIfLoggedIn();
    });
  }

  void _onScroll(double offset) {
    final delta = offset - _lastScrollOffset;

    // 디버그 로그 추가
    print(
      'Scroll: offset=$offset, delta=$delta, isVisible=$_isBottomNavVisible',
    );

    // 스크롤 방향 감지 (임계값 설정)
    if (delta > 5 && _isBottomNavVisible) {
      // 아래로 스크롤 - 하단바 숨김
      print('Hiding bottom nav');
      setState(() {
        _isBottomNavVisible = false;
      });
    } else if (delta < -5 && !_isBottomNavVisible) {
      // 위로 스크롤 - 하단바 표시
      print('Showing bottom nav');
      setState(() {
        _isBottomNavVisible = true;
      });
    }
    _lastScrollOffset = offset;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true, // 하단바가 사라질 때 콘텐츠가 확장되도록 설정
      body: NotificationListener<ScrollNotification>(
        onNotification: (ScrollNotification scrollInfo) {
          _onScroll(scrollInfo.metrics.pixels);
          return false;
        },
        child: IndexedStack(index: _currentIndex, children: _pages),
      ),
      bottomNavigationBar: _isBottomNavVisible
          ? AnimatedDefaultBottomNavigation(
              currentIndex: _currentIndex,
              onTap: _onTabTapped,
              isVisible: _isBottomNavVisible,
            )
          : null, // 하단바가 사라질 때 null로 설정
    );
  }
}
