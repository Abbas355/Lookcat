import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:image_picker/image_picker.dart';
import '../../../services/graphql_service.dart';

// 고양이 마을 enum
enum CatVillage {
  catnipHill,
  tunaAlley,
  tofuStreet,
  cloudGarden,
  catTown,
  catStreet,
}

extension CatVillageExtension on CatVillage {
  String get displayName {
    switch (this) {
      case CatVillage.catnipHill:
        return '캣닢언덕 (Catnip Hill)';
      case CatVillage.tunaAlley:
        return '참치정 (Tuna Alley)';
      case CatVillage.tofuStreet:
        return '두부길 (Tofu Street)';
      case CatVillage.cloudGarden:
        return '구름정원 (Cloud Garden)';
      case CatVillage.catTown:
        return '냥냥타운 (Cat Town)';
      case CatVillage.catStreet:
        return '고양시 (Cat Street)';
    }
  }
}

// 고양이 정보 모델
class Cat {
  final String name;
  final CatVillage village;
  final DateTime birthday;
  final XFile? image;

  Cat({
    required this.name,
    required this.village,
    required this.birthday,
    this.image,
  });
}

class MyCatPage extends StatefulWidget {
  const MyCatPage({super.key});

  @override
  MyCatPageState createState() => MyCatPageState();
}

class MyCatPageState extends State<MyCatPage> {
  final List<Cat> _cats = [];
  final GraphQLService _graphQLService = GraphQLService();

  void showAddCatBottomSheet() {
    String? name;
    CatVillage? village = CatVillage.catnipHill;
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
                    DropdownButtonFormField<CatVillage>(
                      value: village,
                      decoration: const InputDecoration(
                        labelText: '고양이 마을',
                        border: OutlineInputBorder(),
                      ),
                      items: CatVillage.values
                          .map(
                            (v) => DropdownMenuItem(
                              value: v,
                              child: Text(v.displayName),
                            ),
                          )
                          .toList(),
                      onChanged: (v) => setState(() => village = v),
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
                                    village != null) {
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
                                      hometown: village!.name,
                                      birthday: birthday!.toIso8601String(),
                                      profileImg:
                                          image?.path, // 실제 업로드 필요시 별도 처리
                                    );
                                    setState(() {
                                      _cats.add(
                                        Cat(
                                          name: name!,
                                          village: village!,
                                          birthday: birthday!,
                                          image: image,
                                        ),
                                      );
                                    });
                                    Navigator.pop(context);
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

  @override
  Widget build(BuildContext context) {
    return _cats.isEmpty
        ? const Center(child: Text('아직 등록된 고양이가 없어요!'))
        : ListView.builder(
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
                child: ListTile(
                  leading: cat.image == null
                      ? const CircleAvatar(child: Icon(Icons.pets))
                      : CircleAvatar(
                          backgroundImage: FileImage(File(cat.image!.path)),
                        ),
                  title: Text(
                    cat.name,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                    '${cat.village.displayName} | ${cat.birthday.year}-${cat.birthday.month}-${cat.birthday.day}',
                  ),
                ),
              );
            },
          );
  }
}
