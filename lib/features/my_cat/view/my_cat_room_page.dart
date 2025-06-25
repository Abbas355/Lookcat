import 'package:flutter/material.dart';

class MyCatRoomPage extends StatelessWidget {
  const MyCatRoomPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        elevation: 1,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        title: const Row(
          children: [
            Icon(Icons.pets, size: 24),
            SizedBox(width: 8),
            Text(
              'My Cat Room',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Cat Room Image
          Image.asset(
            'assets/images/my_cat_room.png',
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) {
              return Container(
                height: 250,
                color: Colors.grey[200],
                child: const Center(
                  child: Text('Image not found.'),
                ),
              );
            },
          ),
          // Content Area
          Expanded(
            child: Container(
              color: const Color(0xFFFFFBEA), // Light yellow color
              child: const Center(
                child: Text(
                  '꾸미기 기능이 여기에 추가됩니다.',
                  style: TextStyle(fontSize: 16, color: Colors.black54),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
} 