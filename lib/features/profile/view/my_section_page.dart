import 'package:flutter/material.dart';
import 'package:lookcat_flutter/features/camera/view/camera_page.dart';
import 'package:lookcat_flutter/features/my_cat/view/my_cat_page.dart';
import 'package:lookcat_flutter/features/profile/view/profile_page.dart';

class MySectionPage extends StatefulWidget {
  const MySectionPage({super.key});

  @override
  State<MySectionPage> createState() => _MySectionPageState();
}

class _MySectionPageState extends State<MySectionPage> {
  int _currentIndex = 2; // Default to 'Me' tab

  // 'Home' is a placeholder for now.
  final List<Widget> _pages = [
    const Center(child: Text('My Section Home')), 
    const CameraPage(),
    const ProfilePage(), 
    const MyCatPage(),
  ];

  void _onTabTapped(int index) {
    if (index == 0) {
      // Special handling for 'Home' tab if it should exit the section
      // For now, it just switches the view.
    }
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
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: _onTabTapped,
        type: BottomNavigationBarType.fixed,
        backgroundColor: Colors.white,
        showSelectedLabels: true,
        showUnselectedLabels: true,
        selectedItemColor: const Color(0xFF1F2937),
        unselectedItemColor: Colors.grey[600],
        selectedLabelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
        unselectedLabelStyle: const TextStyle(fontSize: 12),
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.camera_alt),
            label: 'Camera',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person),
            label: 'Me',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.pets),
            label: 'My Cat',
          ),
        ],
      ),
    );
  }
} 