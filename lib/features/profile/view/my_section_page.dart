import 'package:flutter/material.dart';
import 'package:lookcat_flutter/features/camera/view/camera_page.dart';
import 'package:lookcat_flutter/features/my_cat/view/my_cat_page.dart';
import 'package:lookcat_flutter/features/profile/view/user_profile_page.dart';
import 'package:lookcat_flutter/features/profile/widgets/animated_bottom_navigation.dart';
import 'package:lookcat_flutter/features/mailbox/view/mailbox_page.dart';
import 'package:lookcat_flutter/features/house/view/house_page.dart';
import 'package:lookcat_flutter/features/home/view/home_page.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MySectionPage extends StatefulWidget {
  const MySectionPage({super.key});

  @override
  State<MySectionPage> createState() => _MySectionPageState();
}

class _MySectionPageState extends State<MySectionPage> {
  int _currentIndex = 0; // Default to 'My Cat' tab
  bool _isBottomNavVisible = true;
  double _lastScrollOffset = 0.0;
  bool _isScrolling = false;
  List<Widget>? _pages;
  static const String _lastTabKey = 'my_section_last_tab';
  String? _userHandle;
  final GlobalKey<MyCatPageState> _myCatPageKey = GlobalKey<MyCatPageState>();

  @override
  void initState() {
    super.initState();
    _loadUserHandle();
  }

  Future<void> _loadUserHandle() async {
    _userHandle = await FlutterSecureStorage().read(key: 'userHandle');
    print('userHandle1: $_userHandle');
    if (mounted) {
      setState(() {
        // UserProfilePage를 다시 생성하여 userHandle 전달
        _pages = [
          const MyCatPage(),
          const MailboxPage(),
          const HousePage(),
          UserProfilePage(
            userHandle: _userHandle,
            isEmbedded: true,
            onScroll: _onProfileScroll,
          ),
        ];
      });
      _loadLastTab();
    }
  }

  Future<void> _loadLastTab() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final lastTab = prefs.getInt(_lastTabKey);
      if (lastTab != null &&
          lastTab >= 0 &&
          _pages != null &&
          lastTab < _pages!.length) {
        setState(() {
          _currentIndex = lastTab;
        });
        print('마지막 탭 복원: $_currentIndex');
      } else {
        print('마지막 탭 없음, 기본값 사용: $_currentIndex');
      }
    } catch (e) {
      print('마지막 탭 로드 실패: $e');
    }
  }

  Future<void> _saveLastTab() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_lastTabKey, _currentIndex);
      print('마지막 탭 저장: $_currentIndex');
    } catch (e) {
      print('마지막 탭 저장 실패: $e');
    }
  }

  void _onTabTapped(int index) {
    setState(() {
      _currentIndex = index;
    });
    _saveLastTab(); // 탭 변경 시 저장
  }

  void _onBackPressed() {
    // Feed 탭으로 이동하기 위해 HomePage로 직접 이동
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (context) => const HomePage()),
      (route) => false, // 모든 이전 라우트 제거
    );
  }

  void _onProfileScroll(double offset) {
    if (_isScrolling) return; // 중복 스크롤 이벤트 방지

    _isScrolling = true;
    Future.delayed(const Duration(milliseconds: 50), () {
      _isScrolling = false;
    });

    final delta = offset - _lastScrollOffset;

    // 디버그 로그 추가
    print(
      'Profile Scroll: offset=$offset, delta=$delta, isVisible=$_isBottomNavVisible',
    );

    // 스크롤 방향 감지 (임계값 설정)
    if (delta > 10 && _isBottomNavVisible) {
      // 아래로 스크롤 - 하단바 숨김
      print('Hiding bottom nav in profile');
      setState(() {
        _isBottomNavVisible = false;
      });
    } else if (delta < -10 && !_isBottomNavVisible) {
      // 위로 스크롤 - 하단바 표시
      print('Showing bottom nav in profile');
      setState(() {
        _isBottomNavVisible = true;
      });
    }
    _lastScrollOffset = offset;
  }

  @override
  Widget build(BuildContext context) {
    // _pages가 아직 초기화되지 않은 경우 로딩 표시
    if (_pages == null) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(color: Color(0xFF87E419)),
        ),
      );
    }

    return Scaffold(
      extendBody: true, // 하단바가 사라질 때 콘텐츠가 확장되도록 설정
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF1F2937)),
          onPressed: _onBackPressed,
        ),
        title: const Text(
          'My Section',
          style: TextStyle(
            color: Color(0xFF1F2937),
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
      ),
      body: IndexedStack(
        index: _currentIndex,
        children: [
          MyCatPage(key: _myCatPageKey),
          ...(_pages?.sublist(1) ?? []),
        ],
      ),
      bottomNavigationBar: _isBottomNavVisible
          ? AnimatedBottomNavigation(
              currentIndex: _currentIndex,
              onTap: _onTabTapped,
              isVisible: _isBottomNavVisible,
            )
          : null, // 하단바가 사라질 때 null로 설정
      floatingActionButton: _currentIndex == 0
          ? FloatingActionButton(
              onPressed: () =>
                  _myCatPageKey.currentState?.showAddCatBottomSheet(),
              backgroundColor: Colors.orange.shade400,
              child: const Icon(Icons.pets, color: Colors.white),
              tooltip: '고양이 등록',
            )
          : null,
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
    );
  }
}
