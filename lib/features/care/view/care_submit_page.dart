import 'package:flutter/material.dart';
import 'package:lookcat_flutter/services/graphql_service.dart';
import 'package:lookcat_flutter/services/media_api_service.dart';
import 'package:camera/camera.dart';
import 'dart:io';

class CareSubmitPage extends StatefulWidget {
  final String catHandle;
  const CareSubmitPage({super.key, required this.catHandle});

  @override
  State<CareSubmitPage> createState() => _CareSubmitPageState();
}

class _CareSubmitPageState extends State<CareSubmitPage> {
  final _descCtrl = TextEditingController();
  bool _submitting = false;
  final _api = GraphQLService();
  final _mediaApi = MediaApiService();

  CameraController? _cameraController;
  List<CameraDescription>? _cameras;
  bool _isRecording = false;
  final List<File> _selectedMedia = [];
  final List<String> _mediaUrls = [];

  @override
  void initState() {
    super.initState();
    _initializeCamera();
  }

  @override
  void dispose() {
    _descCtrl.dispose();
    _cameraController?.dispose();
    super.dispose();
  }

  Future<void> _initializeCamera() async {
    try {
      _cameras = await availableCameras();
      if (_cameras != null && _cameras!.isNotEmpty) {
        _cameraController = CameraController(
          _cameras![0],
          ResolutionPreset.medium,
          enableAudio: true,
        );
        await _cameraController!.initialize();
        if (mounted) setState(() {});
      }
    } catch (e) {
      print('카메라 초기화 실패: $e');
    }
  }

  // 카메라 관련 메서드들
  Future<void> _takePhoto() async {
    if (_cameraController == null || !_cameraController!.value.isInitialized) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('카메라가 준비되지 않았습니다')));
      return;
    }

    try {
      final XFile photo = await _cameraController!.takePicture();
      setState(() {
        _selectedMedia.add(File(photo.path));
        _mediaUrls.add(photo.path);
      });
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('사진 촬영 실패: $e')));
    }
  }

  Future<void> _startVideoRecording() async {
    if (_cameraController == null || !_cameraController!.value.isInitialized) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('카메라가 준비되지 않았습니다')));
      return;
    }

    if (_cameraController!.value.isRecordingVideo) {
      return;
    }

    try {
      await _cameraController!.startVideoRecording();
      setState(() => _isRecording = true);
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('비디오 녹화 시작 실패: $e')));
    }
  }

  Future<void> _stopVideoRecording() async {
    if (_cameraController == null ||
        !_cameraController!.value.isRecordingVideo) {
      return;
    }

    try {
      final XFile video = await _cameraController!.stopVideoRecording();
      setState(() {
        _isRecording = false;
        _selectedMedia.add(File(video.path));
        _mediaUrls.add(video.path);
      });
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('비디오 녹화 중지 실패: $e')));
    }
  }

  void _removeMedia(int index) {
    setState(() {
      _selectedMedia.removeAt(index);
      _mediaUrls.removeAt(index);
    });
  }

  void _showCamera() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => Scaffold(
          appBar: AppBar(
            title: const Text('케어 인증 촬영'),
            backgroundColor: Colors.white,
            iconTheme: const IconThemeData(color: Colors.black),
            elevation: 0,
          ),
          body: _cameraController == null
              ? const Center(child: CircularProgressIndicator())
              : Stack(
                  children: [
                    CameraPreview(_cameraController!),
                    Positioned(
                      bottom: 50,
                      left: 0,
                      right: 0,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          // 사진 촬영 버튼
                          FloatingActionButton(
                            onPressed: _takePhoto,
                            backgroundColor: const Color(0xFF87E419),
                            child: const Icon(
                              Icons.camera,
                              color: Colors.black,
                            ),
                          ),
                          // 비디오 녹화 버튼
                          FloatingActionButton(
                            onPressed: _isRecording
                                ? _stopVideoRecording
                                : _startVideoRecording,
                            backgroundColor: _isRecording
                                ? Colors.red
                                : const Color(0xFF87E419),
                            child: Icon(
                              _isRecording ? Icons.stop : Icons.videocam,
                              color: Colors.black,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (_isRecording)
                      Positioned(
                        top: 50,
                        left: 0,
                        right: 0,
                        child: Center(
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.red,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: const Text(
                              '녹화 중...',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
        ),
      ),
    );
  }

  Future<void> _submit() async {
    if (_submitting) return;
    setState(() => _submitting = true);
    try {
      if (_selectedMedia.isEmpty) {
        throw Exception('미디어 파일을 하나 이상 촬영하세요');
      }

      // 1. 미디어 파일들을 업로드해서 핸들들 얻기
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('미디어 파일을 업로드하는 중...')));

      final mediaHandles = await _mediaApi.uploadMultipleFiles(
        _selectedMedia,
        'care_verification', // 미디어 타입: 케어 인증용
        'care_verification', // 사용 용도: 케어 인증
      );

      if (mediaHandles.isEmpty) {
        throw Exception('미디어 업로드에 실패했습니다');
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('미디어 업로드 완료. 인증을 제출하는 중...')),
      );

      // 2. GraphQL로 케어 인증 제출 (핸들들 사용)
      await _api.submitCare(
        catHandle: widget.catHandle,
        mediaUrls: mediaHandles, // 업로드된 미디어 핸들들
        description: _descCtrl.text.trim().isEmpty
            ? null
            : _descCtrl.text.trim(),
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('케어 인증이 제출되었습니다. 검증을 기다려주세요.')),
      );
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('제출 실패: $e'), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('케어 인증 촬영', style: TextStyle(color: Colors.black)),
        backgroundColor: Colors.white,
        iconTheme: const IconThemeData(color: Colors.black),
        elevation: 0,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '고양이: @${widget.catHandle}',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            const Text('케어 활동 촬영'),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              height: 200,
              child: ElevatedButton.icon(
                onPressed: _showCamera,
                icon: const Icon(Icons.camera_alt),
                label: const Text('인앱 카메라로 촬영하기'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF87E419),
                  foregroundColor: Colors.black,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            if (_selectedMedia.isNotEmpty) ...[
              const Text('선택된 미디어'),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: List.generate(_selectedMedia.length, (index) {
                  final file = _selectedMedia[index];
                  final isVideo =
                      file.path.endsWith('.mp4') || file.path.endsWith('.mov');
                  return Stack(
                    children: [
                      Container(
                        width: 100,
                        height: 100,
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: isVideo
                            ? const Icon(Icons.videocam, size: 40)
                            : Image.file(file, fit: BoxFit.cover),
                      ),
                      Positioned(
                        top: -8,
                        right: -8,
                        child: IconButton(
                          onPressed: () => _removeMedia(index),
                          icon: const Icon(
                            Icons.close,
                            color: Colors.red,
                            size: 20,
                          ),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                        ),
                      ),
                    ],
                  );
                }),
              ),
              const SizedBox(height: 16),
            ],
            const Text('설명 (선택)'),
            const SizedBox(height: 8),
            TextField(
              controller: _descCtrl,
              minLines: 2,
              maxLines: 4,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                hintText: '밥 먹기/놀기/화장실 등 케어 내용을 적어주세요',
              ),
            ),
            const Spacer(),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _submitting ? null : _submit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF87E419),
                ),
                child: Text(
                  _submitting ? '제출 중...' : '제출하기',
                  style: const TextStyle(
                    color: Colors.black,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
