import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:graphql_flutter/graphql_flutter.dart';
import 'package:lookcat_flutter/services/graphql_service.dart';

class CreatePostPage extends StatefulWidget {
  const CreatePostPage({super.key});

  @override
  State<CreatePostPage> createState() => _CreatePostPageState();
}

class _CreatePostPageState extends State<CreatePostPage> {
  final TextEditingController _textController = TextEditingController();
  File? _image;
  bool _isPosting = false;
  String? _imageUrl;

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);

    if (pickedFile != null) {
      setState(() {
        _image = File(pickedFile.path);
      });
    }
  }

  void _post() async {
    if (_textController.text.isEmpty && _image == null) {
      return;
    }
    setState(() {
      _isPosting = true;
    });

    try {
      final post = await GraphQLService().createPost(
        content: _textController.text,
        imageUrl: _imageUrl, // 이미지 업로드 후 URL을 받아서 전달해야 함
      );

      if (mounted) {
        setState(() {
          _isPosting = false;
        });
        Navigator.of(context).pop();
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
    final bool canPost = _textController.text.isNotEmpty || _image != null;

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
                    if (_image != null) ...[
                      const SizedBox(height: 16),
                      Stack(
                        alignment: Alignment.topRight,
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Image.file(_image!),
                          ),
                          IconButton(
                            icon: const CircleAvatar(
                              backgroundColor: Colors.black54,
                              child: Icon(
                                Icons.close,
                                color: Colors.white,
                                size: 18,
                              ),
                            ),
                            onPressed: () {
                              setState(() {
                                _image = null;
                              });
                            },
                          ),
                        ],
                      ),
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
                  onTap: _pickImage,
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

  Widget _buildActionButton({
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return IconButton(
      icon: Icon(icon, color: const Color(0xFF87E419), size: 28),
      onPressed: onTap,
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
