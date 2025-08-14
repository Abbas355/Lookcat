// no-op: production URL fixed

class Endpoints {
  static const String _prodBase = 'https://lookcat.com';
  static const String _graphqlPath = '/hpdf/query';

  static String get graphqlUrl {
    // 요청: 개발/릴리즈 무관하게 프로덕션 URL 고정 사용
    return '$_prodBase$_graphqlPath';
  }
}
