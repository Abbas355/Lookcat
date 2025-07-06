import 'package:flutter/material.dart';

class AnimatedDefaultBottomNavigation extends StatefulWidget {
  final int currentIndex;
  final Function(int) onTap;
  final bool isVisible;

  const AnimatedDefaultBottomNavigation({
    super.key,
    required this.currentIndex,
    required this.onTap,
    required this.isVisible,
  });

  @override
  State<AnimatedDefaultBottomNavigation> createState() =>
      _AnimatedDefaultBottomNavigationState();
}

class _AnimatedDefaultBottomNavigationState
    extends State<AnimatedDefaultBottomNavigation>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _slideAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _slideAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );

    // 초기 상태 설정
    if (widget.isVisible) {
      _animationController.value = 1.0;
      print('Default nav: Initial animation value set to 1.0');
    }
  }

  @override
  void didUpdateWidget(AnimatedDefaultBottomNavigation oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isVisible != oldWidget.isVisible) {
      print('Default nav: Animation visibility changed: ${widget.isVisible}');
      if (widget.isVisible) {
        _animationController.forward();
        print('Default nav: Animation forward started');
      } else {
        _animationController.reverse();
        print('Default nav: Animation reverse started');
      }
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _slideAnimation,
      builder: (context, child) {
        return Transform.translate(
          offset: Offset(0, 80 * (1 - _slideAnimation.value)),
          child: Opacity(
            opacity: _slideAnimation.value,
            child: BottomNavigationBar(
              type: BottomNavigationBarType.fixed,
              backgroundColor: Colors.white,
              selectedItemColor: const Color(0xFF1F2937),
              unselectedItemColor: Colors.grey[600],
              selectedLabelStyle: const TextStyle(
                fontFamily: 'Roboto Mono',
                fontWeight: FontWeight.w600,
                fontSize: 12,
              ),
              unselectedLabelStyle: const TextStyle(
                fontFamily: 'Roboto Mono',
                fontWeight: FontWeight.w500,
                fontSize: 12,
              ),
              currentIndex: widget.currentIndex,
              onTap: widget.onTap,
              items: const [
                BottomNavigationBarItem(
                  icon: Icon(Icons.home_outlined),
                  activeIcon: Icon(Icons.home),
                  label: 'Feed',
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.forum_outlined),
                  activeIcon: Icon(Icons.forum),
                  label: 'Community',
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.notifications_outlined),
                  activeIcon: Icon(Icons.notifications),
                  label: 'Notification',
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.person_outline),
                  activeIcon: Icon(Icons.person),
                  label: 'My',
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
