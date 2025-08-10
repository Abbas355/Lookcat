import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:graphql_flutter/graphql_flutter.dart';
import 'package:lookcat_flutter/services/graphql_service.dart';
import 'package:lookcat_flutter/services/media_api_service.dart';
import 'package:lookcat_flutter/features/feed/models/post.dart';

class CreatePostPage extends StatefulWidget {
  const CreatePostPage({super.key});

  @override
  State<CreatePostPage> createState() => _CreatePostPageState();
}

class _CreatePostPageState extends State<CreatePostPage> {
  final TextEditingController _textController = TextEditingController();
  final MediaApiService _mediaService = MediaApiService();
  final List<File> _selectedFiles = [];
  final List<String> _uploadedMedia = [];
  bool _isPosting = false;
  bool _isUploading = false;

  static const int maxFileCount = 5; // 최대 파일 갯수 제한

  Future<void> _pickImages() async {
    // 파일 갯수 제한 확인
    if (_selectedFiles.length >= maxFileCount) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('최대 $maxFileCount개까지 선택할 수 있습니다.'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    final picker = ImagePicker();
    final pickedFiles = await picker.pickMultiImage(
      maxWidth: 1920,
      maxHeight: 1080,
      imageQuality: 85,
    );

    if (pickedFiles.isNotEmpty) {
      // 선택 가능한 파일 갯수 계산
      final availableSlots = maxFileCount - _selectedFiles.length;
      final filesToAdd = pickedFiles.take(availableSlots).toList();

      setState(() {
        _selectedFiles.addAll(
          filesToAdd.map((pickedFile) => File(pickedFile.path)),
        );
      });

      // 제한에 도달했을 때 알림
      if (pickedFiles.length > availableSlots) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '파일 갯수 제한으로 ${pickedFiles.length - availableSlots}개 파일이 제외되었습니다.',
            ),
            backgroundColor: Colors.orange,
          ),
        );
      }
    }
  }

  Future<void> _pickVideo() async {
    // 파일 갯수 제한 확인
    if (_selectedFiles.length >= maxFileCount) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('최대 $maxFileCount개까지 선택할 수 있습니다.'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    final picker = ImagePicker();
    final pickedFile = await picker.pickVideo(
      source: ImageSource.gallery,
      maxDuration: const Duration(minutes: 10), // 최대 10분
    );

    if (pickedFile != null) {
      setState(() {
        _selectedFiles.add(File(pickedFile.path));
      });
    }
  }

  Future<void> _uploadFiles() async {
    if (_selectedFiles.isEmpty) return;

    setState(() {
      _isUploading = true;
    });

    try {
      // 서버의 다중 파일 업로드 API 사용
      final results = await _mediaService.uploadMultipleFiles(
        _selectedFiles,
        "feed",
        "dummy",
      );
      setState(() {
        _uploadedMedia.addAll(results);
        _isUploading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('미디어가 성공적으로 업로드되었습니다!'),
          backgroundColor: Color(0xFF87E419),
        ),
      );
    } catch (e) {
      setState(() {
        _isUploading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('미디어 업로드 실패: $e'), backgroundColor: Colors.red),
      );
    }
  }

  void _post() async {
    if (_textController.text.isEmpty && _selectedFiles.isEmpty) {
      return;
    }

    // 파일이 있지만 아직 업로드되지 않은 경우
    if (_selectedFiles.isNotEmpty && _uploadedMedia.isEmpty) {
      await _uploadFiles();
      if (_uploadedMedia.isEmpty) {
        return; // 업로드 실패 시 포스트 생성 중단
      }
    }

    setState(() {
      _isPosting = true;
    });

    try {
      final post = await GraphQLService().createPost(
        content: _textController.text,
        media: _uploadedMedia.isNotEmpty ? _uploadedMedia : null,
        userType: "user",
      );

      if (mounted) {
        setState(() {
          _isPosting = false;
        });
        Navigator.of(context).pop(true);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('게시물이 성공적으로 작성되었습니다!'),
            backgroundColor: Color(0xFF87E419),
          ),
        );
      }
    } catch (e) {
      setState(() {
        _isPosting = false;
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('게시물 등록 실패: $e')));
    }
  }

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool canPost =
        _textController.text.isNotEmpty || _selectedFiles.isNotEmpty;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.black),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: ElevatedButton(
              onPressed: canPost && !_isPosting ? _post : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF87E419),
                disabledBackgroundColor: Colors.grey[300],
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                elevation: 0,
              ),
              child: _isPosting
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  : const Text(
                      'Post',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'Roboto Mono',
                      ),
                    ),
            ),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const CircleAvatar(
                          radius: 20,
                          backgroundImage: NetworkImage(
                            'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=200&q=80',
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextField(
                            controller: _textController,
                            maxLines: null, // Allows for multiline input
                            keyboardType: TextInputType.multiline,
                            decoration: const InputDecoration(
                              hintText: '무슨 일이 일어나고 있나요?',
                              border: InputBorder.none,
                            ),
                            style: const TextStyle(fontSize: 18, height: 1.4),
                            onChanged: (text) => setState(() {}),
                          ),
                        ),
                      ],
                    ),
                    if (_selectedFiles.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      _buildMediaPreview(),
                    ],
                  ],
                ),
              ),
            ),
            const Divider(),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildActionButton(
                  icon: Icons.photo_library,
                  onTap: _selectedFiles.length >= maxFileCount
                      ? null
                      : _pickImages,
                  isDisabled: _selectedFiles.length >= maxFileCount,
                ),
                _buildActionButton(
                  icon: Icons.videocam,
                  onTap: _selectedFiles.length >= maxFileCount
                      ? null
                      : _pickVideo,
                  isDisabled: _selectedFiles.length >= maxFileCount,
                ),
                _buildActionButton(icon: Icons.gif_box_outlined, onTap: () {}),
                _buildActionButton(icon: Icons.poll_outlined, onTap: () {}),
                _buildActionButton(
                  icon: Icons.location_on_outlined,
                  onTap: () {},
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMediaPreview() {
    if (_selectedFiles.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 파일 갯수 표시
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.grey[100],
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            children: [
              Icon(Icons.photo_library, size: 16, color: Colors.grey[600]),
              const SizedBox(width: 8),
              Text(
                '${_selectedFiles.length}/$maxFileCount 파일 선택됨',
                style: TextStyle(
                  color: Colors.grey[600],
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const Spacer(),
              if (_selectedFiles.length >= maxFileCount)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.orange,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: const Text(
                    '최대',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
            ],
          ),
        ),

        const SizedBox(height: 8),

        // 업로드 상태 표시
        if (_isUploading)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.black54,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Center(
              child: Column(
                children: [
                  CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                  SizedBox(height: 8),
                  Text(
                    '업로드 중...',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),

        // 업로드 완료 표시
        if (_uploadedMedia.isNotEmpty && !_isUploading)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFF87E419),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.check_circle, color: Colors.white, size: 16),
                SizedBox(width: 4),
                Text(
                  '업로드 완료',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),

        const SizedBox(height: 8),

        // 미디어 그리드
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: _selectedFiles.length == 1 ? 1 : 2,
            crossAxisSpacing: 8,
            mainAxisSpacing: 8,
            childAspectRatio: 1,
          ),
          itemCount: _selectedFiles.length,
          itemBuilder: (context, index) {
            final file = _selectedFiles[index];
            final isVideo = _isVideoFile(file);

            return Stack(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: isVideo
                      ? _buildVideoPreview(file)
                      : Image.file(
                          file,
                          width: double.infinity,
                          height: double.infinity,
                          fit: BoxFit.cover,
                        ),
                ),
                // 삭제 버튼
                Positioned(
                  top: 4,
                  right: 4,
                  child: GestureDetector(
                    onTap: () {
                      setState(() {
                        _selectedFiles.removeAt(index);
                        if (_uploadedMedia.length > index) {
                          _uploadedMedia.removeAt(index);
                        }
                      });
                    },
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
                // 비디오 아이콘
                if (isVideo)
                  Positioned(
                    top: 4,
                    left: 4,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(
                        color: Colors.black54,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.play_arrow,
                        color: Colors.white,
                        size: 16,
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }

  bool _isVideoFile(File file) {
    final extension = file.path.split('.').last.toLowerCase();
    return [
      'mp4',
      'mov',
      'avi',
      'mkv',
      'wmv',
      'flv',
      'webm',
    ].contains(extension);
  }

  Widget _buildVideoPreview(File videoFile) {
    return Container(
      width: double.infinity,
      height: double.infinity,
      color: Colors.black,
      child: const Center(
        child: Icon(Icons.play_circle_outline, color: Colors.white, size: 48),
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required VoidCallback? onTap,
    bool isDisabled = false,
  }) {
    return IconButton(
      icon: Icon(
        icon,
        color: isDisabled ? Colors.grey[400] : const Color(0xFF87E419),
        size: 28,
      ),
      onPressed: isDisabled ? null : onTap,
    );
  }
}

/*
class GraphQLService {
  static final HttpLink httpLink = HttpLink('https://lookcat.com/hpdf/query');

  static final GraphQLClient client = GraphQLClient(
    link: httpLink,
    cache: GraphQLCache(),
  );

  Future<Map<String, dynamic>?> createPost({
    required String content,
    String? imageUrl,
  }) async {
    const String mutation = r'''
      mutation CreatePost($content: String!, $imageUrl: String) {
        createPost(content: $content, imageUrl: $imageUrl) {
          id
          content
          imageUrl
          createdAt
        }
      }
    ''';

    final options = MutationOptions(
      document: gql(mutation),
      variables: {'content': content, 'imageUrl': imageUrl},
      fetchPolicy: FetchPolicy.noCache,
      onError: (error) => print('GraphQL Error: $error'),
    );

    print('Posting...1');
    final result = await client.mutate(options);
    print(result);
    if (result.hasException) {
      throw Exception(result.exception.toString());
    }
    return result.data?['createPost'];
  }
}*/
