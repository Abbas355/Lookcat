import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'package:lookcat_flutter/services/media_api_service.dart';
import 'package:lookcat_flutter/services/graphql_service.dart';

class CreateCatPostPage extends StatefulWidget {
  final String? catHandle;
  final String? catName;

  const CreateCatPostPage({super.key, this.catHandle, this.catName});

  @override
  State<CreateCatPostPage> createState() => _CreateCatPostPageState();
}

class _CreateCatPostPageState extends State<CreateCatPostPage> {
  final TextEditingController _textController = TextEditingController();
  final ImagePicker _picker = ImagePicker();
  List<File> _selectedImages = [];
  bool _isPosting = false;
  final int _maxImages = 4;
  final int _maxCharacters = 280;
  final MediaApiService _mediaService = MediaApiService();

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  Future<void> _pickImages() async {
    if (_selectedImages.length >= _maxImages) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('최대 $_maxImages장까지만 선택할 수 있습니다'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    try {
      final List<XFile> images = await _picker.pickMultiImage();

      if (images.isNotEmpty) {
        final List<File> newImages = [];
        for (final XFile image in images) {
          if (_selectedImages.length + newImages.length < _maxImages) {
            newImages.add(File(image.path));
          }
        }

        setState(() {
          _selectedImages.addAll(newImages);
        });
      }
    } catch (e) {
      print('이미지 선택 오류: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('이미지를 선택하는데 실패했습니다'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _removeImage(int index) {
    setState(() {
      _selectedImages.removeAt(index);
    });
  }

  Future<void> _publishPost() async {
    if (_textController.text.trim().isEmpty && _selectedImages.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('내용이나 이미지를 추가해주세요'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    setState(() {
      _isPosting = true;
    });

    try {
      // 1) 이미지 업로드 (선택된 경우)
      List<String> mediaHandles = [];
      if (_selectedImages.isNotEmpty) {
        mediaHandles = await _mediaService.uploadMultipleFiles(
          _selectedImages,
          "feed",
          "cat_post",
        );
      }

      // 2) GraphQL addPost 호출 (userType: cat)
      await GraphQLService().createPost(
        content: _textController.text.trim(),
        media: mediaHandles.isNotEmpty ? mediaHandles : null,
        userType: "cat",
        authorHandle: widget.catHandle, // cat 핸들을 작성 주체로 전달
      );

      if (mounted) {
        Navigator.of(context).pop(true); // 성공적으로 게시했음을 알림
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('게시물이 성공적으로 업로드되었습니다!'),
            backgroundColor: Color(0xFF87E419),
          ),
        );
      }
    } catch (e) {
      print('게시물 업로드 오류: $e');
      if (mounted) {
        setState(() {
          _isPosting = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('게시물 업로드에 실패했습니다: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  bool get _canPost {
    return (_textController.text.trim().isNotEmpty ||
            _selectedImages.isNotEmpty) &&
        !_isPosting;
  }

  @override
  Widget build(BuildContext context) {
    final remainingCharacters = _maxCharacters - _textController.text.length;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.black),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          '${widget.catName ?? '고양이'}의 새 게시물',
          style: const TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.bold,
            fontSize: 18,
            fontFamily: 'Roboto Mono',
          ),
        ),
        centerTitle: false,
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: ElevatedButton(
              onPressed: _canPost ? _publishPost : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: _canPost
                    ? const Color(0xFF87E419)
                    : Colors.grey[300],
                foregroundColor: _canPost ? Colors.black : Colors.grey[600],
                elevation: 0,
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 8,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
              child: _isPosting
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.black),
                      ),
                    )
                  : const Text(
                      '게시',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontFamily: 'Roboto Mono',
                      ),
                    ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 텍스트 입력 영역
                  TextField(
                    controller: _textController,
                    maxLines: null,
                    maxLength: _maxCharacters,
                    decoration: InputDecoration(
                      hintText: '${widget.catName ?? '고양이'}의 오늘은 어땠나요? 🐱',
                      hintStyle: TextStyle(
                        color: Colors.grey[500],
                        fontSize: 16,
                        fontFamily: 'Roboto Mono',
                      ),
                      border: InputBorder.none,
                      counterText: '', // 기본 카운터 숨김
                    ),
                    style: const TextStyle(
                      fontSize: 16,
                      fontFamily: 'Roboto Mono',
                      height: 1.5,
                    ),
                    onChanged: (text) {
                      setState(() {}); // 게시 버튼 상태 업데이트
                    },
                  ),

                  const SizedBox(height: 16),

                  // 이미지 미리보기
                  if (_selectedImages.isNotEmpty) ...[
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: _selectedImages.length == 1 ? 1 : 2,
                        crossAxisSpacing: 8,
                        mainAxisSpacing: 8,
                        childAspectRatio: 1.0,
                      ),
                      itemCount: _selectedImages.length,
                      itemBuilder: (context, index) {
                        return Stack(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Image.file(
                                _selectedImages[index],
                                width: double.infinity,
                                height: double.infinity,
                                fit: BoxFit.cover,
                              ),
                            ),
                            Positioned(
                              top: 8,
                              right: 8,
                              child: GestureDetector(
                                onTap: () => _removeImage(index),
                                child: Container(
                                  padding: const EdgeInsets.all(4),
                                  decoration: const BoxDecoration(
                                    color: Colors.black54,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.close,
                                    color: Colors.white,
                                    size: 16,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 16),
                  ],
                ],
              ),
            ),
          ),

          // 하단 툴바
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: Colors.grey[200]!)),
            ),
            child: Row(
              children: [
                // 이미지 추가 버튼
                IconButton(
                  onPressed: _selectedImages.length < _maxImages
                      ? _pickImages
                      : null,
                  icon: Icon(
                    Icons.photo_library,
                    color: _selectedImages.length < _maxImages
                        ? const Color(0xFF87E419)
                        : Colors.grey[400],
                  ),
                  tooltip: '사진 추가',
                ),

                const Spacer(),

                // 글자 수 카운터
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: remainingCharacters < 20
                        ? Colors.red[50]
                        : Colors.grey[100],
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    remainingCharacters.toString(),
                    style: TextStyle(
                      color: remainingCharacters < 0
                          ? Colors.red
                          : remainingCharacters < 20
                          ? Colors.orange
                          : Colors.grey[600],
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'Roboto Mono',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
