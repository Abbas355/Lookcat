import 'package:flutter/foundation.dart';

class Endpoints {
  static const String _devBase = 'http://10.0.2.2:1574';
  static const String _prodBase = 'https://lookcat.com';
  static const String _graphqlPath = '/hpdf/query';

  static String get graphqlUrl {
    final base = kReleaseMode ? _prodBase : _devBase;
    return '$base$_graphqlPath';
  }
}
