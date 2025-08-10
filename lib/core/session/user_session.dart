import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:lookcat_flutter/services/graphql_service.dart';

class UserSession {
  UserSession._internal();
  static final UserSession instance = UserSession._internal();

  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  String? _currentUserHandle;
  Set<String> _ownedCatHandles = <String>{};
  bool _loaded = false;
  DateTime? _ownedCatsLastFetchedAt;

  bool get isLoaded => _loaded;
  String? get currentUserHandle => _currentUserHandle;
  Set<String> get ownedCatHandles => _ownedCatHandles;

  Future<void> ensureInitialized() async {
    if (_loaded) return;
    await refreshFromStorage();
  }

  Future<void> refreshFromStorage() async {
    try {
      _currentUserHandle = await _storage.read(key: 'userHandle');
      final userCatRaw = await _storage.read(key: 'userCat');
      _ownedCatHandles = _parseCatHandles(userCatRaw);
      final fetchedAt = await _storage.read(key: 'userCat_lastFetched');
      if (fetchedAt != null) {
        _ownedCatsLastFetchedAt = DateTime.tryParse(fetchedAt);
      }
      _loaded = true;
    } catch (e) {
      if (kDebugMode) {
        print('UserSession refreshFromStorage error: $e');
      }
      _loaded = true;
    }
  }

  void updateOwnedCats(Set<String> handles) {
    _ownedCatHandles = handles;
  }

  void updateCurrentUser(String? handle) {
    _currentUserHandle = handle;
  }

  bool isOwnHandle(String handle, String? userType) {
    if (_currentUserHandle != null && _currentUserHandle == handle) {
      return true;
    }
    // userType가 제공되지 않아도 소유 고양이 핸들이면 내 소유로 간주
    if (_ownedCatHandles.contains(handle)) {
      return true;
    }
    return false;
  }

  Future<void> refreshOwnedCatsFromNetwork() async {
    if (_currentUserHandle == null || _currentUserHandle!.isEmpty) {
      // 저장소에서 다시 시도
      _currentUserHandle = await _storage.read(key: 'userHandle');
      if (_currentUserHandle == null || _currentUserHandle!.isEmpty) return;
    }

    final service = GraphQLService();
    try {
      final cats = await service.getCatUsersByUserHandle(
        userHandle: _currentUserHandle!,
      );
      final handles = cats
          .map((e) => e['cat_handle']?.toString() ?? '')
          .where((e) => e.isNotEmpty)
          .toSet();
      _ownedCatHandles = handles;
      _ownedCatsLastFetchedAt = DateTime.now();
      await _storage.write(key: 'userCat', value: jsonEncode(handles.toList()));
      await _storage.write(
        key: 'userCat_lastFetched',
        value: _ownedCatsLastFetchedAt!.toIso8601String(),
      );
    } catch (e) {
      if (kDebugMode) {
        print('refreshOwnedCatsFromNetwork failed: $e');
      }
    }
  }

  Future<void> refreshOwnedCatsIfStale(Duration maxAge) async {
    final now = DateTime.now();
    if (_ownedCatsLastFetchedAt == null ||
        now.difference(_ownedCatsLastFetchedAt!) > maxAge) {
      await refreshOwnedCatsFromNetwork();
    }
  }

  void reset() {
    _currentUserHandle = null;
    _ownedCatHandles.clear();
    _ownedCatsLastFetchedAt = null;
    _loaded = false;
  }

  Set<String> _parseCatHandles(String? raw) {
    if (raw == null || raw.trim().isEmpty) return <String>{};
    final text = raw.trim();
    // JSON 배열인 경우
    if (text.startsWith('[')) {
      try {
        final dynamic decoded = jsonDecode(text);
        if (decoded is List) {
          return decoded.map((e) => e.toString()).toSet();
        }
      } catch (_) {
        // fallthrough
      }
    }
    // 콤마 구분 문자열인 경우
    if (text.contains(',')) {
      return text
          .split(',')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toSet();
    }
    // 단일 문자열
    return {text};
  }
}
