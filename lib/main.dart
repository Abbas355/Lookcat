import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:ui';
import 'package:firebase_core/firebase_core.dart';
import 'package:graphql_flutter/graphql_flutter.dart';
import 'core/constants/endpoints.dart';
import 'core/session/user_session.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'widgets/cat_carousel.dart';
import 'features/auth/view/signup_page.dart';
import 'features/notification/services/push_notification_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Firebase 초기화
  try {
    await Firebase.initializeApp();
    print('✅ Firebase 초기화 성공');
  } catch (e) {
    print('❌ Firebase 초기화 실패: $e');
  }

  // 전역 오류 처리 추가
  FlutterError.onError = (FlutterErrorDetails details) {
    FlutterError.presentError(details);
    print('Flutter Error: ${details.exception}');
    print('Stack Trace: ${details.stack}');
  };

  // 비동기 오류 처리
  PlatformDispatcher.instance.onError = (error, stack) {
    print('Platform Error: $error');
    print('Stack Trace: $stack');
    return true;
  };

  runApp(const MyApp());
}

// Global navigator for navigation from services (e.g., push handlers)
final GlobalKey<NavigatorState> appNavigatorKey = GlobalKey<NavigatorState>();

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  late ValueNotifier<GraphQLClient> client;
  bool _isInitialized = false;

  @override
  void initState() {
    super.initState();
    _initializeApp();
  }

  Future<void> _initializeApp() async {
    // GraphQL 클라이언트 설정
    final HttpLink httpLink = HttpLink(Endpoints.graphqlUrl);
    const _secureStorage = FlutterSecureStorage();

    // Auth 링크 설정 - 실제 저장된 토큰 사용
    final AuthLink authLink = AuthLink(
      getToken: () async {
        try {
          final token = await _secureStorage.read(key: 'jwt_token');
          if (token != null && token.isNotEmpty) {
            print('토큰 로드 성공: ${token.substring(0, 10)}...');
            return 'Bearer $token';
          } else {
            print('저장된 토큰이 없습니다');
            return null;
          }
        } catch (e) {
          print('토큰 가져오기 실패: $e');
          return null;
        }
      },
    );

    final Link link = Link.from([authLink, httpLink]);

    client = ValueNotifier(
      GraphQLClient(
        link: link,
        cache: GraphQLCache(store: InMemoryStore()),
      ),
    );

    // 푸시 알림 서비스 초기화 (로그인 이후 토큰 등록은 별도 수행)
    try {
      await PushNotificationService().initialize(client.value);
      print('✅ 푸시 알림 서비스 초기화 성공');
    } catch (e) {
      print('❌ 푸시 알림 서비스 초기화 실패: $e');
    }

    // UserSession 초기화 (보안 저장소에서 1회 로드)
    try {
      await UserSession.instance.ensureInitialized();
      // 앱 시작 시 1회 소유 고양이 목록 동기화 (세션/스토리지 모두 반영)
      await UserSession.instance.refreshOwnedCatsFromNetwork();
    } catch (e) {
      print('UserSession 초기화 실패: $e');
    }

    setState(() {
      _isInitialized = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_isInitialized) {
      return MaterialApp(
        home: Scaffold(
          body: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF87E419)),
                ),
                SizedBox(height: 20),
                Text('LookCat 초기화 중...'),
              ],
            ),
          ),
        ),
      );
    }

    return GraphQLProvider(
      client: client,
      child: MaterialApp(
        title: 'LookCat',
        navigatorKey: appNavigatorKey,
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF6366F1),
            brightness: Brightness.light,
          ),
          useMaterial3: true,
          fontFamily: 'HelveticaNeue',
          appBarTheme: const AppBarTheme(
            elevation: 0,
            centerTitle: true,
            backgroundColor: Colors.transparent,
            foregroundColor: Color(0xFF1F2937),
          ),
        ),
        home: const MainLoginPage(),
      ),
    );
  }
}

class MainLoginPage extends StatelessWidget {
  const MainLoginPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            children: [
              // 상단 고양이 캐러셀 영역
              const Expanded(flex: 5, child: CatCarousel()),

              // 텍스트 영역
              Expanded(
                flex: 3,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text(
                      'LookCat',
                      style: TextStyle(
                        fontSize: 40,
                        fontWeight: FontWeight.w700,
                        color: Colors.black87,
                        fontFamily: 'Roboto Mono',
                      ),
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'Share moments with your\nfeline friends',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w500,
                        color: Colors.black87,
                        fontFamily: 'Roboto Mono',
                        height: 1.2,
                      ),
                    ),
                  ],
                ),
              ),

              // 버튼 영역
              Expanded(
                flex: 4,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.start,
                  children: [
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        _buildSmallIconButton(context, Icons.pets),
                        const SizedBox(width: 12),
                        _buildSmallIconButton(context, Icons.favorite),
                        const SizedBox(width: 12),
                        Expanded(
                          child: GestureDetector(
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (context) => const SignUpPage(),
                                ),
                              );
                            },
                            child: Container(
                              height: 47,
                              decoration: BoxDecoration(
                                color: const Color(0xFF87E419),
                                borderRadius: BorderRadius.circular(4),
                                border: Border.all(
                                  color: Colors.black,
                                  width: 1,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.8),
                                    offset: const Offset(2, 2),
                                    blurRadius: 0,
                                  ),
                                ],
                              ),
                              child: const Center(
                                child: Text(
                                  'Join now',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w500,
                                    color: Colors.black87,
                                    fontFamily: 'Roboto Mono',
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    // Apple 로그인 버튼
                    Container(
                      width: double.infinity,
                      height: 47,
                      decoration: BoxDecoration(
                        color: Colors.black,
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: Colors.black, width: 1),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.8),
                            offset: const Offset(2, 2),
                            blurRadius: 0,
                          ),
                        ],
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.apple, color: Colors.white, size: 27),
                          SizedBox(width: 8),
                          Text(
                            'Join with Apple',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w500,
                              color: Colors.white,
                              fontFamily: 'Roboto Mono',
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    // Kakao 로그인 버튼
                    Container(
                      width: double.infinity,
                      height: 47,
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEE500),
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: Colors.black, width: 1),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.8),
                            offset: const Offset(2, 2),
                            blurRadius: 0,
                          ),
                        ],
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.chat_bubble,
                            color: Colors.black87,
                            size: 27,
                          ),
                          SizedBox(width: 8),
                          Text(
                            'Join with Kakao Talk',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w500,
                              color: Colors.black87,
                              fontFamily: 'Roboto Mono',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSmallIconButton(BuildContext context, IconData icon) {
    return Container(
      width: 47,
      height: 47,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: Colors.black87, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.8),
            offset: const Offset(2, 2),
            blurRadius: 0,
          ),
        ],
      ),
      child: Icon(icon, color: Colors.black87, size: 24),
    );
  }
}
