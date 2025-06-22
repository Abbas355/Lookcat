import 'package:flutter/material.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  bool _notificationsEnabled = true;
  bool _darkModeEnabled = false;
  bool _autoPlayVideos = true;
  String _selectedLanguage = '한국어';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text(
          '설정',
          style: TextStyle(
            color: Color(0xFF1F2937),
            fontFamily: 'Roboto Mono',
            fontWeight: FontWeight.w700,
            fontSize: 24,
          ),
        ),
        centerTitle: true,
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF1F2937)),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 16),
        children: [
          // 계정 설정
          _buildSectionHeader('계정'),
          _buildSettingTile(
            icon: Icons.person,
            title: '프로필 편집',
            subtitle: '프로필 정보를 수정하세요',
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('프로필 편집 기능은 준비 중입니다.'),
                  backgroundColor: Color(0xFF87E419),
                ),
              );
            },
          ),
          _buildSettingTile(
            icon: Icons.lock,
            title: '비밀번호 변경',
            subtitle: '계정 보안을 위해 비밀번호를 변경하세요',
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('비밀번호 변경 기능은 준비 중입니다.'),
                  backgroundColor: Color(0xFF87E419),
                ),
              );
            },
          ),
          
          const SizedBox(height: 16),
          
          // 알림 설정
          _buildSectionHeader('알림'),
          _buildSwitchTile(
            icon: Icons.notifications,
            title: '푸시 알림',
            subtitle: '새 포스트, 댓글, 좋아요 알림',
            value: _notificationsEnabled,
            onChanged: (value) {
              setState(() {
                _notificationsEnabled = value;
              });
            },
          ),
          _buildSwitchTile(
            icon: Icons.video_library,
            title: '자동 재생',
            subtitle: '동영상 자동 재생 설정',
            value: _autoPlayVideos,
            onChanged: (value) {
              setState(() {
                _autoPlayVideos = value;
              });
            },
          ),
          
          const SizedBox(height: 16),
          
          // 앱 설정
          _buildSectionHeader('앱'),
          _buildSwitchTile(
            icon: Icons.dark_mode,
            title: '다크 모드',
            subtitle: '어두운 테마로 변경',
            value: _darkModeEnabled,
            onChanged: (value) {
              setState(() {
                _darkModeEnabled = value;
              });
            },
          ),
          _buildSettingTile(
            icon: Icons.language,
            title: '언어',
            subtitle: _selectedLanguage,
            onTap: () {
              _showLanguageDialog();
            },
          ),
          
          const SizedBox(height: 16),
          
          // 지원
          _buildSectionHeader('지원'),
          _buildSettingTile(
            icon: Icons.help,
            title: '도움말',
            subtitle: '자주 묻는 질문과 가이드',
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('도움말 기능은 준비 중입니다.'),
                  backgroundColor: Color(0xFF87E419),
                ),
              );
            },
          ),
          _buildSettingTile(
            icon: Icons.info,
            title: '앱 정보',
            subtitle: '버전 1.0.0',
            onTap: () {
              _showAppInfoDialog();
            },
          ),
          
          const SizedBox(height: 16),
          
          // 계정 관리
          _buildSectionHeader('계정 관리'),
          _buildSettingTile(
            icon: Icons.logout,
            title: '로그아웃',
            subtitle: '현재 계정에서 로그아웃',
            onTap: () {
              _showLogoutDialog();
            },
            textColor: Colors.red,
          ),
          
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: Color(0xFF87E419),
          fontFamily: 'Roboto Mono',
        ),
      ),
    );
  }

  Widget _buildSettingTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    Color? textColor,
  }) {
    return ListTile(
      leading: Icon(
        icon,
        color: textColor ?? const Color(0xFF1F2937),
        size: 24,
      ),
      title: Text(
        title,
        style: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w500,
          color: textColor ?? const Color(0xFF1F2937),
          fontFamily: 'Roboto Mono',
        ),
      ),
      subtitle: Text(
        subtitle,
        style: TextStyle(
          fontSize: 14,
          color: textColor?.withOpacity(0.7) ?? Colors.grey[600],
          fontFamily: 'Roboto Mono',
        ),
      ),
      trailing: const Icon(
        Icons.chevron_right,
        color: Colors.grey,
      ),
      onTap: onTap,
    );
  }

  Widget _buildSwitchTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return ListTile(
      leading: Icon(
        icon,
        color: const Color(0xFF1F2937),
        size: 24,
      ),
      title: Text(
        title,
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w500,
          color: Color(0xFF1F2937),
          fontFamily: 'Roboto Mono',
        ),
      ),
      subtitle: Text(
        subtitle,
        style: TextStyle(
          fontSize: 14,
          color: Colors.grey[600],
          fontFamily: 'Roboto Mono',
        ),
      ),
      trailing: Switch(
        value: value,
        onChanged: onChanged,
        activeColor: const Color(0xFF87E419),
      ),
    );
  }

  void _showLanguageDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text(
          '언어 선택',
          style: TextStyle(
            fontFamily: 'Roboto Mono',
            fontWeight: FontWeight.w600,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildLanguageOption('한국어'),
            _buildLanguageOption('English'),
            _buildLanguageOption('日本語'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text(
              '취소',
              style: TextStyle(
                color: Color(0xFF87E419),
                fontFamily: 'Roboto Mono',
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLanguageOption(String language) {
    return ListTile(
      title: Text(
        language,
        style: const TextStyle(
          fontFamily: 'Roboto Mono',
        ),
      ),
      trailing: _selectedLanguage == language
          ? const Icon(
              Icons.check,
              color: Color(0xFF87E419),
            )
          : null,
      onTap: () {
        setState(() {
          _selectedLanguage = language;
        });
        Navigator.of(context).pop();
      },
    );
  }

  void _showAppInfoDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text(
          '앱 정보',
          style: TextStyle(
            fontFamily: 'Roboto Mono',
            fontWeight: FontWeight.w600,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: const [
            Text(
              'LookCat',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                fontFamily: 'Roboto Mono',
              ),
            ),
            SizedBox(height: 8),
            Text(
              '버전: 1.0.0\n고양이 애호가들을 위한 소셜 네트워크',
              style: TextStyle(
                fontFamily: 'Roboto Mono',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text(
              '확인',
              style: TextStyle(
                color: Color(0xFF87E419),
                fontFamily: 'Roboto Mono',
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showLogoutDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text(
          '로그아웃',
          style: TextStyle(
            fontFamily: 'Roboto Mono',
            fontWeight: FontWeight.w600,
          ),
        ),
        content: const Text(
          '정말 로그아웃하시겠습니까?',
          style: TextStyle(
            fontFamily: 'Roboto Mono',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text(
              '취소',
              style: TextStyle(
                color: Colors.grey,
                fontFamily: 'Roboto Mono',
              ),
            ),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              // TODO: 로그아웃 로직 구현
              Navigator.of(context).pushNamedAndRemoveUntil(
                '/', // 메인 로그인 페이지로 이동
                (route) => false,
              );
            },
            child: const Text(
              '로그아웃',
              style: TextStyle(
                color: Colors.red,
                fontFamily: 'Roboto Mono',
              ),
            ),
          ),
        ],
      ),
    );
  }
} 