import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'package:lookcat_flutter/services/media_api_service.dart';
import 'package:lookcat_flutter/services/graphql_service.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class CatProfileEditPage extends StatefulWidget {
  final String? catHandle;
  final Map<String, dynamic>? catProfile;

  const CatProfileEditPage({super.key, this.catHandle, this.catProfile});

  @override
  State<CatProfileEditPage> createState() => _CatProfileEditPageState();
}

class _CatProfileEditPageState extends State<CatProfileEditPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _catHandleController = TextEditingController();
  final _bioController = TextEditingController();
  final _hometownController = TextEditingController();
  DateTime? _selectedBirthday;
  String? _profileImageUrl;
  String? _profileImgHandle;
  bool _isLoading = false;
  bool _isUploading = false;
  File? _pickedImageFile;
  final ImagePicker _picker = ImagePicker();
  final GraphQLService _graphQLService = GraphQLService();
  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeFormData();
    });
  }

  void _initializeFormData() async {
    if (widget.catProfile != null) {
      _nameController.text = widget.catProfile!['cat_name'] ?? '';
      _bioController.text = widget.catProfile!['bio'] ?? '';
      _hometownController.text = widget.catProfile!['hometown'] ?? '';
      _catHandleController.text = widget.catProfile!['cat_handle'] ?? '';

      // 프로필 이미지 핸들을 URL로 변환
      final profileImgHandle = widget.catProfile!['profile_img'];
      if (profileImgHandle != null && profileImgHandle.toString().isNotEmpty) {
        try {
          final mediaService = MediaApiService();
          final profileImgUrl = await mediaService.getSignedUrl(
            profileImgHandle.toString(),
            "profile",
            "cat_profile",
          );
          if (mounted) {
            setState(() {
              _profileImageUrl = profileImgUrl;
              _profileImgHandle = profileImgHandle.toString(); // 핸들도 저장
            });
          }
        } catch (e) {
          print('프로필 이미지 URL 변환 오류: $e');
        }
      }

      if (widget.catProfile!['birthday'] != null) {
        try {
          _selectedBirthday = DateTime.parse(widget.catProfile!['birthday']);
        } catch (e) {
          print('생일 파싱 오류: $e');
        }
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _bioController.dispose();
    _hometownController.dispose();
    _catHandleController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    showModalBottomSheet(
      context: context,
      builder: (BuildContext context) {
        return SafeArea(
          child: Wrap(
            children: <Widget>[
              ListTile(
                leading: const Icon(Icons.photo_library),
                title: const Text('갤러리에서 선택'),
                onTap: () async {
                  final XFile? image = await _picker.pickImage(
                    source: ImageSource.gallery,
                    maxWidth: 1080,
                    maxHeight: 1080,
                    imageQuality: 85,
                  );
                  if (image != null) {
                    setState(() {
                      _pickedImageFile = File(image.path);
                    });
                    Navigator.of(context).pop();
                    _uploadProfileImage();
                  }
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo_camera),
                title: const Text('카메라로 촬영'),
                onTap: () async {
                  final XFile? image = await _picker.pickImage(
                    source: ImageSource.camera,
                    maxWidth: 1080,
                    maxHeight: 1080,
                    imageQuality: 85,
                  );
                  if (image != null) {
                    setState(() {
                      _pickedImageFile = File(image.path);
                    });
                    Navigator.of(context).pop();
                    _uploadProfileImage();
                  }
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _uploadProfileImage() async {
    if (_pickedImageFile == null) return;

    setState(() {
      _isUploading = true;
    });

    try {
      final mediaService = MediaApiService();
      final imgHandle = await mediaService.uploadMultipleFiles(
        [_pickedImageFile!],
        "profile",
        "cat_profile",
      );

      print("imgHandle: $imgHandle");

      final imgUrl = await mediaService.getSignedUrl(
        imgHandle[0],
        "profile",
        "cat_profile",
      );

      if (imgHandle.isNotEmpty) {
        setState(() {
          _profileImgHandle = imgHandle[0];
          _profileImageUrl = imgUrl; // URL만 저장
          _pickedImageFile = null;
        });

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

  Future<void> _selectBirthday() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate:
          _selectedBirthday ??
          DateTime.now().subtract(const Duration(days: 365)),
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );

    if (picked != null && picked != _selectedBirthday) {
      setState(() {
        _selectedBirthday = picked;
      });
    }
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      // 현재 로그인한 사용자 핸들 가져오기
      final currentUserHandle = await _secureStorage.read(key: 'userHandle');
      if (currentUserHandle == null) {
        throw Exception('사용자 정보를 찾을 수 없습니다. 다시 로그인해주세요.');
      }

      // 필수 값들 검증
      if (_nameController.text.trim().isEmpty) {
        throw Exception('고양이 이름을 입력해주세요.');
      }

      if (_hometownController.text.trim().isEmpty) {
        throw Exception('출생지를 입력해주세요.');
      }

      if (_selectedBirthday == null) {
        throw Exception('생일을 선택해주세요.');
      }

      // GraphQL API 호출
      final result = await _graphQLService.updateCatProfile(
        userHandle: currentUserHandle,
        catHandle: widget.catHandle, // 편집 중인 고양이의 핸들 (새 고양이면 null)
        catName: _nameController.text.trim(),
        hometown: _hometownController.text.trim(),
        birthday: _selectedBirthday!.toIso8601String(),
        profileImg: _profileImgHandle, // 이미지 핸들 (업로드된 경우에만)
        bio: _bioController.text.trim().isNotEmpty
            ? _bioController.text.trim()
            : null,
        catId: widget.catProfile?['cat_id'], // 기존 고양이 ID (있는 경우)
      );

      print('고양이 프로필 업데이트 결과: $result');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('프로필이 성공적으로 업데이트되었습니다'),
            backgroundColor: Color(0xFF87E419),
          ),
        );
        Navigator.of(context).pop(true); // 성공 시 true 반환
      }
    } catch (e) {
      print('프로필 업데이트 에러: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('프로필 업데이트에 실패했습니다: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.black),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text(
          '프로필 편집',
          style: TextStyle(
            color: Colors.black,
            fontSize: 18,
            fontWeight: FontWeight.bold,
            fontFamily: 'Roboto Mono',
          ),
        ),
        actions: [
          if (_isLoading)
            const Padding(
              padding: EdgeInsets.all(16.0),
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Color(0xFF87E419),
                ),
              ),
            )
          else
            TextButton(
              onPressed: _saveProfile,
              child: const Text(
                '저장',
                style: TextStyle(
                  color: Color(0xFF87E419),
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'Roboto Mono',
                ),
              ),
            ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 프로필 사진 섹션
              Center(
                child: Column(
                  children: [
                    GestureDetector(
                      onTap: _isUploading ? null : _pickImage,
                      child: Container(
                        width: 120,
                        height: 120,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.grey[200],
                          border: Border.all(color: Colors.grey[300]!),
                        ),
                        child: ClipOval(
                          child: _isUploading
                              ? Container(
                                  color: Colors.grey[300],
                                  child: const Center(
                                    child: CircularProgressIndicator(
                                      color: Color(0xFF87E419),
                                      strokeWidth: 2,
                                    ),
                                  ),
                                )
                              : _pickedImageFile != null
                              ? Image.file(
                                  _pickedImageFile!,
                                  width: 120,
                                  height: 120,
                                  fit: BoxFit.cover,
                                )
                              : _profileImageUrl != null
                              ? CachedNetworkImage(
                                  imageUrl: _profileImageUrl!,
                                  width: 120,
                                  height: 120,
                                  fit: BoxFit.cover,
                                  placeholder: (context, url) => Container(
                                    color: Colors.grey[300],
                                    child: const Center(
                                      child: CircularProgressIndicator(
                                        color: Color(0xFF87E419),
                                        strokeWidth: 2,
                                      ),
                                    ),
                                  ),
                                  errorWidget: (context, url, error) =>
                                      Container(
                                        color: Colors.grey[300],
                                        child: const Icon(
                                          Icons.camera_alt,
                                          color: Colors.grey,
                                          size: 40,
                                        ),
                                      ),
                                )
                              : const Icon(
                                  Icons.camera_alt,
                                  color: Colors.grey,
                                  size: 40,
                                ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _isUploading ? '업로드 중...' : '사진 변경',
                      style: TextStyle(
                        color: _isUploading
                            ? Colors.grey
                            : const Color(0xFF87E419),
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'Roboto Mono',
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),

              // 이름
              _buildSectionTitle('고양이 이름'),
              const SizedBox(height: 8),
              TextFormField(
                controller: _nameController,
                decoration: _buildInputDecoration('고양이 이름을 입력하세요'),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return '고양이 이름은 필수입니다';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 24),
              // 고양이 아이디
              _buildSectionTitle('고양이 아이디'),
              const SizedBox(height: 8),
              TextFormField(
                controller: _catHandleController,
                decoration: _buildInputDecoration('고양이 아이디를 입력하세요'),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return '고양이 아이디는 필수입니다';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 24),
              // 소개
              _buildSectionTitle('소개'),
              const SizedBox(height: 8),
              TextFormField(
                controller: _bioController,
                maxLines: 3,
                decoration: _buildInputDecoration('고양이에 대해 소개해주세요'),
              ),
              const SizedBox(height: 24),

              // 출생지
              _buildSectionTitle('출생지'),
              const SizedBox(height: 8),
              TextFormField(
                controller: _hometownController,
                decoration: _buildInputDecoration('출생지를 입력하세요'),
              ),
              const SizedBox(height: 24),

              // 생일
              _buildSectionTitle('생일'),
              const SizedBox(height: 8),
              GestureDetector(
                onTap: _selectBirthday,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey[300]!),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        _selectedBirthday != null
                            ? '${_selectedBirthday!.year}년 ${_selectedBirthday!.month}월 ${_selectedBirthday!.day}일'
                            : '생일을 선택하세요',
                        style: TextStyle(
                          color: _selectedBirthday != null
                              ? Colors.black
                              : Colors.grey[600],
                          fontSize: 16,
                          fontFamily: 'Roboto Mono',
                        ),
                      ),
                      const Icon(Icons.calendar_today, color: Colors.grey),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.bold,
        color: Colors.black,
        fontFamily: 'Roboto Mono',
      ),
    );
  }

  InputDecoration _buildInputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(color: Colors.grey[600], fontFamily: 'Roboto Mono'),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: Colors.grey[300]!),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: Colors.grey[300]!),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: Color(0xFF87E419), width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: Colors.red),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    );
  }
}
