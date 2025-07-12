import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'package:lookcat_flutter/services/media_api_service.dart';
import 'package:lookcat_flutter/services/graphql_service.dart';

class UserProfileEditPage extends StatefulWidget {
  final Map<String, dynamic>? initialProfile;
  const UserProfileEditPage({Key? key, this.initialProfile}) : super(key: key);

  @override
  State<UserProfileEditPage> createState() => _UserProfileEditPageState();
}

class _UserProfileEditPageState extends State<UserProfileEditPage> {
  late TextEditingController _nameController;
  late TextEditingController _nicknameController;
  late TextEditingController _userIdController;
  late TextEditingController _bioController;
  late TextEditingController _locationController;
  late TextEditingController _websiteController;
  DateTime? _birthDate;
  String? _profileImg;
  String? _profileImgHandle;
  File? _pickedImageFile;
  bool _isUploading = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(
      text: widget.initialProfile?['nickname'] ?? '',
    );
    _nicknameController = TextEditingController(
      text: widget.initialProfile?['nickname'] ?? '',
    );
    _userIdController = TextEditingController(
      text: widget.initialProfile?['userId'] ?? '',
    );
    _bioController = TextEditingController(
      text: widget.initialProfile?['bio'] ?? '',
    );
    _locationController = TextEditingController(
      text: widget.initialProfile?['location'] ?? '',
    );
    _websiteController = TextEditingController(
      text: widget.initialProfile?['website'] ?? '',
    );
    _profileImg = widget.initialProfile?['profileImg'];
  }

  @override
  void dispose() {
    _nameController.dispose();
    _nicknameController.dispose();
    _userIdController.dispose();
    _bioController.dispose();
    _locationController.dispose();
    _websiteController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery);
    if (picked != null) {
      setState(() {
        _pickedImageFile = File(picked.path);
      });
      _showImageConfirmDialog();
    }
  }

  void _showImageConfirmDialog() {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: Colors.grey[900],
          title: const Text('이미지 업로드', style: TextStyle(color: Colors.white)),
          content: _pickedImageFile != null
              ? Image.file(_pickedImageFile!, height: 120)
              : const SizedBox.shrink(),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('취소', style: TextStyle(color: Colors.grey)),
            ),
            TextButton(
              onPressed: () => _uploadProfileImage("header"),
              child: const Text(
                'OK',
                style: TextStyle(color: Colors.blueAccent),
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _uploadProfileImage(String usedFor) async {
    if (_pickedImageFile == null) return;
    setState(() {
      _isUploading = true;
    });
    try {
      final mediaService = MediaApiService();
      final img_handle = await mediaService.uploadMultipleFiles(
        [_pickedImageFile!],
        "profile",
        usedFor,
      );
      print("img_handle: $img_handle");
      final img_url = await mediaService.getSignedUrl(
        img_handle[0],
        "profile",
        usedFor,
      );
      if (img_handle.isNotEmpty) {
        setState(() {
          _profileImgHandle = img_handle[0];
          _profileImg = img_url; // url만 저장!
          _pickedImageFile = null;
        });
        Navigator.of(context).pop();
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('프로필 이미지가 업로드되었습니다.')));
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('업로드 실패: $e')));
    } finally {
      setState(() {
        _isUploading = false;
      });
    }
  }

  Future<void> _pickBirthDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _birthDate ?? DateTime(2000, 1, 1),
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(data: ThemeData.dark(), child: child!);
      },
    );
    if (picked != null) {
      setState(() {
        _birthDate = picked;
      });
    }
  }

  // _profileImgUrl getter 제거

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        elevation: 0,
        leading: TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text(
            'Cancel',
            style: TextStyle(color: Colors.white, fontSize: 16),
          ),
        ),
        title: const Text(
          'Edit profile',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        actions: [
          TextButton(
            onPressed: () async {
              try {
                await GraphQLService().updateProfile(
                  headerImg: _profileImgHandle, // 업로드 후 받은 hash 또는 url
                  profileImg: _profileImgHandle, // 필요시 분리
                  nickname: _nicknameController.text,
                  userId: _userIdController.text,
                  bio: _bioController.text,
                );
                Navigator.of(context).pop();
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(const SnackBar(content: Text('프로필이 저장되었습니다.')));
              } catch (e) {
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(SnackBar(content: Text('저장 실패: $e')));
              }
            },
            child: const Text(
              'Save',
              style: TextStyle(color: Colors.grey, fontSize: 16),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          Container(
            height: 160,
            color: Colors.grey[900],
            child: Stack(
              children: [
                Center(
                  child: GestureDetector(
                    onTap: _pickImage,
                    child: CircleAvatar(
                      radius: 44,
                      backgroundColor: Colors.black,
                      backgroundImage: _pickedImageFile != null
                          ? FileImage(_pickedImageFile!)
                          : (_profileImg != null && _profileImg!.isNotEmpty
                                    ? CachedNetworkImageProvider(_profileImg!)
                                    : null)
                                as ImageProvider<Object>?,
                      child:
                          (_profileImg == null || _profileImg!.isEmpty) &&
                              _pickedImageFile == null
                          ? const Icon(
                              Icons.camera_alt,
                              color: Colors.white,
                              size: 44,
                            )
                          : null,
                    ),
                  ),
                ),
                Positioned(
                  left: 32,
                  top: 32,
                  child: GestureDetector(
                    onTap: _pickImage,
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.7),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.add_a_photo,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                  ),
                ),
                if (_isUploading)
                  const Center(
                    child: CircularProgressIndicator(color: Colors.blueAccent),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _buildEditField('닉네임', _nicknameController, hint: '닉네임을 입력하세요'),
          _buildEditField('User ID', _userIdController, hint: '아이디를 입력하세요'),
          _buildEditField('Name', _nameController),
          _buildEditField(
            'Bio',
            _bioController,
            hint: 'Add a bio to your profile',
          ),
          _buildEditField(
            'Location',
            _locationController,
            hint: 'Add your location',
          ),
          _buildEditField(
            'Website',
            _websiteController,
            hint: 'Add your website',
          ),
          _buildBirthDateField(),
          const Divider(color: Colors.grey, height: 32),
          _buildListTile('Edit professional profile'),
          _buildListTile('Edit expanded bio'),
          _buildListTile(
            'Tips',
            trailing: const Text('Off', style: TextStyle(color: Colors.grey)),
          ),
        ],
      ),
    );
  }

  Widget _buildEditField(
    String label,
    TextEditingController controller, {
    String? hint,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
          TextField(
            controller: controller,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: const TextStyle(color: Colors.grey),
              border: InputBorder.none,
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(vertical: 8),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBirthDateField() {
    return ListTile(
      title: const Text(
        'Birth date',
        style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
      ),
      subtitle: GestureDetector(
        onTap: _pickBirthDate,
        child: Text(
          _birthDate != null
              ? '${_birthDate!.year}년 ${_birthDate!.month}월 ${_birthDate!.day}일'
              : 'Add your birth date',
          style: const TextStyle(color: Colors.blueAccent, fontSize: 16),
        ),
      ),
      trailing: const Icon(Icons.keyboard_arrow_down, color: Colors.white),
    );
  }

  Widget _buildListTile(String title, {Widget? trailing}) {
    return ListTile(
      title: Text(title, style: const TextStyle(color: Colors.white)),
      trailing: trailing,
      onTap: () {},
    );
  }
}
