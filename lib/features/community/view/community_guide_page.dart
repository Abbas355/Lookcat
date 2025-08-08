import 'package:flutter/material.dart';

class CommunityGuidePage extends StatelessWidget {
  const CommunityGuidePage({super.key});

  Widget _section(String title, List<String> points) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          ...points.map(
            (p) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('• '),
                  Expanded(child: Text(p)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('커뮤니티 이용 가이드')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _section('커뮤니티 기본 원칙', [
              '상호 존중: 모든 사용자를 존중하는 말과 태도를 지켜주세요.',
              '개인정보 보호: 본인/타인의 개인정보를 공개하지 마세요.',
              '불법/유해 콘텐츠 금지: 불법, 음란, 혐오 표현은 금지됩니다.',
            ]),
            _section('게시글 작성', [
              '카테고리에 맞는 글을 작성해주세요.',
              '중복/도배성 게시물은 삭제될 수 있어요.',
              '사진/영상은 저작권을 준수하고, 타인의 권리를 침해하지 않도록 주의해주세요.',
            ]),
            _section('댓글과 반응', [
              '건설적인 피드백을 남겨주세요.',
              '부적절한 댓글은 신고 기능으로 알려주세요.',
              '작성자는 본인 게시글만 수정/삭제할 수 있어요.',
            ]),
            _section('북마크와 검색', [
              '마음에 드는 글은 북마크에 저장하고, 북마크 함에서 모아볼 수 있습니다.',
              '검색 기능으로 제목/내용에서 키워드를 빠르게 찾아보세요.',
            ]),
            _section('운영 정책', [
              '운영정책 위반 시 게시물 삭제 및 계정 제한이 이루어질 수 있습니다.',
              '자세한 문의는 고객센터로 연락 주세요.',
            ]),
          ],
        ),
      ),
    );
  }
}
