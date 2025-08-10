import 'package:flutter/material.dart';
import 'package:lookcat_flutter/services/graphql_service.dart';

class CareSubmitPage extends StatefulWidget {
  final String catHandle;
  const CareSubmitPage({super.key, required this.catHandle});

  @override
  State<CareSubmitPage> createState() => _CareSubmitPageState();
}

class _CareSubmitPageState extends State<CareSubmitPage> {
  final _descCtrl = TextEditingController();
  final _mediaCtrl = TextEditingController();
  bool _submitting = false;
  final _api = GraphQLService();

  @override
  void dispose() {
    _descCtrl.dispose();
    _mediaCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting) return;
    setState(() => _submitting = true);
    try {
      final mediaUrls = _mediaCtrl.text
          .split(',')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();
      if (mediaUrls.isEmpty) {
        throw Exception('미디어 URL을 하나 이상 입력하세요');
      }
      await _api.submitCare(
        catHandle: widget.catHandle,
        mediaUrls: mediaUrls,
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
        title: const Text('케어 인증 업로드', style: TextStyle(color: Colors.black)),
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
            const Text('미디어 URL들 (쉼표로 구분)'),
            const SizedBox(height: 8),
            TextField(
              controller: _mediaCtrl,
              minLines: 2,
              maxLines: 4,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                hintText: 'https://...jpg, https://...mp4',
              ),
            ),
            const SizedBox(height: 16),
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
