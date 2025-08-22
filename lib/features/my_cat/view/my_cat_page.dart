import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:image_picker/image_picker.dart';
import '../../../services/graphql_service.dart';
import '../../../services/media_api_service.dart';
import 'package:lookcat_flutter/core/session/user_session.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'cat_profile_page.dart';
import '../../care/view/care_submit_page.dart';

// 고양이 마을 enum
enum CatHometown {
  catnipHill,
  tunaAlley,
  tofuStreet,
  cloudGarden,
  catTown,
  catStreet,
}

extension CatHometownExtension on CatHometown {
  String get displayName {
    switch (this) {
      case CatHometown.catnipHill:
        return '캣닢언덕 (Catnip Hill)';
      case CatHometown.tunaAlley:
        return '참치정 (Tuna Alley)';
      case CatHometown.tofuStreet:
        return '두부길 (Tofu Street)';
      case CatHometown.cloudGarden:
        return '구름정원 (Cloud Garden)';
      case CatHometown.catTown:
        return '냥냥타운 (Cat Town)';
      case CatHometown.catStreet:
        return '고양시 (Cat Street)';
    }
  }
}

// 고양이 정보 모델
class Cat {
  final String? catHandle;
  final String name;
  final String? catId;
  final String? bio;
  final CatHometown hometown;
  final DateTime birthday;
  final String? userHandle;
  final XFile? image; // 로컬 이미지 (등록 시 사용)
  final String? profileImg; // 서버 이미지 URL (표시용)

  Cat({
    required this.name,
    required this.hometown,
    required this.birthday,
    this.image,
    this.catHandle,
    this.catId,
    this.bio,
    this.userHandle,
    this.profileImg,
  });

  // GraphQL 데이터로부터 Cat 객체 생성
  factory Cat.fromGraphQL(Map<String, dynamic> data) {
    return Cat(
      catHandle: data['cat_handle'],
      name: data['cat_name'] ?? '',
      catId: data['cat_id'],
      bio: data['bio'],
      userHandle: data['user_handle'],
      hometown: _parseHometown(data['hometown'] ?? ''),
      birthday: _parseBirthday(data['birthday']),
    );
  }

  // hometown 문자열을 CatVillage enum으로 변환
  static CatHometown _parseHometown(String hometown) {
    switch (hometown.toLowerCase()) {
      case 'catnip hill':
      case 'catniphill':
      case 'catnipHill':
        return CatHometown.catnipHill;
      case 'tuna alley':
      case 'tunaalley':
      case 'tunaAlley':
        return CatHometown.tunaAlley;
      case 'tofu street':
      case 'tofustreet':
      case 'tofuStreet':
        return CatHometown.tofuStreet;
      case 'cloud garden':
      case 'cloudgarden':
      case 'cloudGarden':
        return CatHometown.cloudGarden;
      case 'cat town':
      case 'cattown':
      case 'catTown':
        return CatHometown.catTown;
      case 'cat street':
      case 'catstreet':
      case 'catStreet':
        return CatHometown.catStreet;
      default:
        return CatHometown.catnipHill; // 기본값
    }
  }

  // birthday 문자열을 DateTime으로 변환
  static DateTime _parseBirthday(String? birthdayStr) {
    if (birthdayStr == null || birthdayStr.isEmpty) {
      return DateTime.now();
    }
    try {
      return DateTime.parse(birthdayStr);
    } catch (e) {
      return DateTime.now();
    }
  }
}

class MyCatPage extends StatefulWidget {
  const MyCatPage({super.key});

  @override
  MyCatPageState createState() => MyCatPageState();
}

class MyCatPageState extends State<MyCatPage> {
  final List<Cat> _cats = [];
  final GraphQLService _graphQLService = GraphQLService();
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadCats();
  }

  // 서버에서 고양이 목록 로드
  Future<void> _loadCats() async {
    try {
      setState(() => _isLoading = true);

      final userHandle = await const FlutterSecureStorage().read(
        key: 'userHandle',
      );
      if (userHandle == null) {
        throw Exception('유저 정보를 불러올 수 없습니다. 다시 로그인해주세요.');
      }

      final catsData = await _graphQLService.getCatUsersByUserHandle(
        userHandle: userHandle,
      );

      // 고양이 목록을 생성하고 프로필 이미지 URL을 변환
      List<Cat> cats = [];
      final mediaService = MediaApiService();

      for (var data in catsData) {
        String? profileImgUrl;

        // profile_img 핸들이 있으면 URL로 변환
        if (data['profile_img'] != null &&
            data['profile_img'].toString().isNotEmpty) {
          try {
            profileImgUrl = await mediaService.getSignedUrl(
              data['profile_img'].toString(),
              "profile",
              "cat_profile",
            );
            print('고양이 ${data['cat_name']} 프로필 이미지 URL: $profileImgUrl');
          } catch (e) {
            print('프로필 이미지 URL 변환 오류: $e');
            profileImgUrl = null;
          }
        }

        // Cat 객체 생성 (URL 포함)
        final cat = Cat(
          catHandle: data['cat_handle'],
          name: data['cat_name'] ?? '',
          catId: data['cat_id'],
          bio: data['bio'],
          userHandle: data['user_handle'],
          hometown: Cat._parseHometown(data['hometown'] ?? ''),
          birthday: Cat._parseBirthday(data['birthday']),
          profileImg: profileImgUrl,
        );
        cats.add(cat);
      }

      setState(() {
        _cats.clear();
        _cats.addAll(cats);
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('고양이 목록 로드 실패: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void showAddCatBottomSheet() {
    String? name;
    CatHometown? hometown = CatHometown.catnipHill;
    DateTime? birthday;
    XFile? image;
    final picker = ImagePicker();
    bool isLoading = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
            left: 24,
            right: 24,
            top: 24,
          ),
          child: StatefulBuilder(
            builder: (context, setState) {
              return SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        margin: const EdgeInsets.only(bottom: 16),
                        decoration: BoxDecoration(
                          color: Colors.grey[300],
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const Text(
                      '고양이 등록',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 20),
                    TextField(
                      decoration: const InputDecoration(
                        labelText: '고양이 이름',
                        border: OutlineInputBorder(),
                      ),
                      onChanged: (value) => name = value,
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<CatHometown>(
                      value: hometown,
                      decoration: const InputDecoration(
                        labelText: '고양이 마을',
                        border: OutlineInputBorder(),
                      ),
                      items: CatHometown.values
                          .map(
                            (v) => DropdownMenuItem(
                              value: v,
                              child: Text(v.displayName),
                            ),
                          )
                          .toList(),
                      onChanged: (v) => setState(() => hometown = v),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            birthday == null
                                ? '생일을 선택해 주세요'
                                : '${birthday!.year}-${birthday!.month}-${birthday!.day}',
                            style: const TextStyle(fontSize: 16),
                          ),
                        ),
                        ElevatedButton(
                          onPressed: () async {
                            final picked = await showDatePicker(
                              context: context,
                              initialDate: DateTime.now(),
                              firstDate: DateTime(2000),
                              lastDate: DateTime.now(),
                            );
                            if (picked != null)
                              setState(() => birthday = picked);
                          },
                          child: const Text('생일 선택'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        image == null
                            ? const CircleAvatar(
                                radius: 28,
                                child: Icon(Icons.pets, size: 32),
                              )
                            : CircleAvatar(
                                radius: 28,
                                backgroundImage: FileImage(File(image!.path)),
                              ),
                        const SizedBox(width: 16),
                        ElevatedButton.icon(
                          onPressed: () async {
                            final picked = await picker.pickImage(
                              source: ImageSource.gallery,
                            );
                            if (picked != null) setState(() => image = picked);
                          },
                          icon: const Icon(Icons.photo_camera),
                          label: const Text('사진 등록'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.orange.shade400,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 16),
                        ),
                        onPressed: isLoading
                            ? null
                            : () async {
                                if (name != null &&
                                    name!.isNotEmpty &&
                                    birthday != null &&
                                    hometown != null) {
                                  setState(() => isLoading = true);
                                  try {
                                    // 현재 로그인 유저 정보에서 handle 가져오기
                                    final currentUserHandle =
                                        await FlutterSecureStorage().read(
                                          key: 'userHandle',
                                        );
                                    if (currentUserHandle == null) {
                                      throw Exception('유저 정보를 불러올 수 없습니다.');
                                    }
                                    await _graphQLService.updateCatProfile(
                                      userHandle: currentUserHandle,
                                      catName: name!,
                                      hometown: hometown!.name,
                                      birthday: birthday!.toIso8601String(),
                                      profileImg:
                                          image?.path, // 실제 업로드 필요시 별도 처리
                                    );
                                    Navigator.pop(context);
                                    // 등록 후 목록 새로고침
                                    await _loadCats();
                                    // 세션의 소유 고양이 목록을 최신으로 동기화
                                    await UserSession.instance
                                        .refreshOwnedCatsFromNetwork();
                                    // 성공 메시지 표시
                                    if (mounted) {
                                      ScaffoldMessenger.of(
                                        context,
                                      ).showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            '${name} 고양이가 등록되었습니다!',
                                          ),
                                          backgroundColor: Colors.green,
                                        ),
                                      );
                                    }
                                  } catch (e) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(content: Text('등록 실패: $e')),
                                    );
                                  } finally {
                                    setState(() => isLoading = false);
                                  }
                                }
                              },
                        child: isLoading
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Text(
                                '고양이 등록',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildCatAvatar(Cat cat) {
    // 우선순위: 서버 프로필 이미지 > 로컬 이미지 > 기본 아이콘
    if (cat.profileImg != null && cat.profileImg!.isNotEmpty) {
      return CircleAvatar(
        child: ClipOval(
          child: CachedNetworkImage(
            imageUrl: cat.profileImg!,
            width: 40,
            height: 40,
            fit: BoxFit.cover,
            placeholder: (context, url) => Container(
              width: 40,
              height: 40,
              color: Colors.grey[300],
              child: const Center(
                child: CircularProgressIndicator(
                  color: Color(0xFF87E419),
                  strokeWidth: 2,
                ),
              ),
            ),
            errorWidget: (context, url, error) => const Icon(Icons.pets),
          ),
        ),
      );
    } else if (cat.image != null) {
      return CircleAvatar(backgroundImage: FileImage(File(cat.image!.path)));
    } else {
      return const CircleAvatar(child: Icon(Icons.pets));
    }
  }

  @override
  Widget build(BuildContext context) {
    return _isLoading
        ? const Center(child: CircularProgressIndicator())
        : _cats.isEmpty
        ? const Center(child: Text('아직 등록된 고양이가 없어요!'))
        : RefreshIndicator(
            onRefresh: _loadCats,
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _cats.length,
              itemBuilder: (context, index) {
                final cat = _cats[index];
                return Card(
                  margin: const EdgeInsets.symmetric(vertical: 8),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  elevation: 4,
                  child: GestureDetector(
                    onTap: () {
                      if (cat.catHandle != null && cat.catHandle!.isNotEmpty) {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => CatProfilePage(
                              catHandle: cat.catHandle!,
                              userHandle: cat.userHandle,
                            ),
                          ),
                        );
                      } else {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('고양이 프로필을 불러올 수 없습니다.'),
                            backgroundColor: Colors.red,
                          ),
                        );
                      }
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          _buildCatAvatar(cat),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  cat.name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${cat.hometown.displayName} | ${cat.birthday.year}-${cat.birthday.month}-${cat.birthday.day}',
                                  style: TextStyle(
                                    color: Colors.grey[600],
                                    fontSize: 14,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (cat.catHandle != null &&
                              cat.catHandle!.isNotEmpty) ...[
                            ElevatedButton.icon(
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => CareSubmitPage(
                                      catHandle: cat.catHandle!,
                                    ),
                                  ),
                                );
                              },
                              icon: const Icon(
                                Icons.verified,
                                color: Colors.white,
                                size: 18,
                              ),
                              label: const Text(
                                '케어 인증',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF87E419),
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                elevation: 2,
                              ),
                            ),
                            const SizedBox(width: 8),
                            PopupMenuButton<String>(
                              onSelected: (value) {
                                switch (value) {
                                  case 'profile':
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) => CatProfilePage(
                                          catHandle: cat.catHandle!,
                                          userHandle: cat.userHandle,
                                        ),
                                      ),
                                    );
                                    break;
                                }
                              },
                              itemBuilder: (context) => [
                                const PopupMenuItem(
                                  value: 'profile',
                                  child: Row(
                                    children: [
                                      Icon(Icons.person, color: Colors.blue),
                                      SizedBox(width: 8),
                                      Text('프로필 보기'),
                                    ],
                                  ),
                                ),
                              ],
                              icon: const Icon(Icons.more_vert),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          );
  }
}
