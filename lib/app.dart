import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'screens/home_screen.dart';
import 'screens/employees_screen.dart';
import 'screens/visits_screen.dart';
import 'screens/documents_screen.dart';
import 'screens/reports_screen.dart';
import 'screens/alerts_screen.dart';
import 'screens/settings_screen.dart';

import 'widgets/app_header.dart';
import 'widgets/bottom_navigation.dart';
import 'widgets/side_menu.dart';

import 'providers/employee_provider.dart';
import 'providers/visit_provider.dart';
import 'providers/alert_provider.dart';

import 'services/notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // تهيئة الإشعارات على الأجهزة فقط
  if (!kIsWeb) {
    try {
      await NotificationService.instance.initialize();
    } catch (e) {
      debugPrint('Notification initialization failed: $e');
    }
  }

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<EmployeeProvider>(
          create: (_) => EmployeeProvider(),
        ),
        ChangeNotifierProvider<VisitProvider>(
          create: (_) => VisitProvider(),
        ),
        ChangeNotifierProvider<AlertProvider>(
          create: (context) => AlertProvider(
            context.read<EmployeeProvider>(),
            context.read<VisitProvider>(),
          ),
        ),
      ],
      child: const MainApp(),
    ),
  );
}

// ============================================================
// التطبيق الرئيسي
// ============================================================

class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'نظام إدارة الهويات',
      debugShowCheckedModeBanner: false,

      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],

      supportedLocales: const [
        Locale('ar', 'SA'),
        Locale('en', 'US'),
      ],

      locale: const Locale('ar', 'SA'),

      theme: ThemeData(
        fontFamily: 'Cairo',
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF1D4ED8),
          primary: const Color(0xFF1D4ED8),
        ),
      ),

      // فتح التطبيق مباشرة
      home: const App(),
    );
  }
}

// ============================================================
// إدارة التطبيق
// ============================================================

class App extends StatefulWidget {
  const App({super.key});

  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> with WidgetsBindingObserver {
  final GlobalKey<ScaffoldState> scaffoldKey =
      GlobalKey<ScaffoldState>();

  String currentPage = 'home';

  late final List<Widget> _mainPages;

  bool _isLocked = false;
  bool _loadingLock = true;

  @override
  void initState() {
    super.initState();

    _mainPages = [
      HomeScreen(
        onNavigate: navigate,
        isAdmin: false,
      ),
      const EmployeesScreen(),
      const VisitsScreen(),
      const DocumentsScreen(),
      const ReportsScreen(),
      AlertsScreen(
        onBack: () => navigate('home'),
      ),
    ];

    WidgetsBinding.instance.addObserver(this);

    // تحميل إعداد القفل فقط
    _loadLockState();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // ==========================================================
  // قفل التطبيق
  // ==========================================================

  Future<void> _loadLockState() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      final enabled = prefs.getBool('app_lock_enabled') ?? false;
      final pin = prefs.getString('app_lock_pin') ?? '';

      if (!mounted) return;

      setState(() {
        _isLocked = enabled && pin.isNotEmpty;
        _loadingLock = false;
      });
    } catch (e) {
      debugPrint('Lock loading failed: $e');

      if (!mounted) return;

      setState(() {
        _isLocked = false;
        _loadingLock = false;
      });
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      _refreshLockForBackground();
    }
  }

  Future<void> _refreshLockForBackground() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      final enabled = prefs.getBool('app_lock_enabled') ?? false;
      final pin = prefs.getString('app_lock_pin') ?? '';

      if (!mounted) return;

      setState(() {
        _isLocked = enabled && pin.isNotEmpty;
      });
    } catch (e) {
      debugPrint('Lock refresh failed: $e');
    }
  }

  Future<bool> _verifyPin(String pin) async {
    final prefs = await SharedPreferences.getInstance();

    final savedPin = prefs.getString('app_lock_pin') ?? '';

    if (pin == savedPin && savedPin.isNotEmpty) {
      if (mounted) {
        setState(() {
          _isLocked = false;
        });
      }

      return true;
    }

    return false;
  }

  void _handleLockStateChanged(bool enabled) {
    if (!mounted) return;

    setState(() {
      if (!enabled) {
        _isLocked = false;
      }
    });
  }

  // ==========================================================
  // التنقل
  // ==========================================================

  void navigate(String page) {
    if (!mounted) return;

    final scaffold = scaffoldKey.currentState;

    if (scaffold != null && scaffold.isEndDrawerOpen) {
      scaffold.closeEndDrawer();
    }

    if (currentPage == page) return;

    setState(() {
      currentPage = page;
    });
  }

  int getCurrentIndex() {
    switch (currentPage) {
      case 'employees':
        return 1;
      case 'visits':
        return 2;
      case 'documents':
        return 3;
      case 'reports':
        return 4;
      case 'alerts':
        return 5;
      case 'home':
      default:
        return 0;
    }
  }

  int getBottomNavigationIndex() {
    switch (currentPage) {
      case 'employees':
        return 1;
      case 'visits':
        return 2;
      case 'documents':
        return 3;
      case 'reports':
        return 4;
      case 'alerts':
        return 0;
      case 'home':
      default:
        return 0;
    }
  }

  bool get _isMainPage =>
      currentPage == 'home' ||
      currentPage == 'employees' ||
      currentPage == 'visits' ||
      currentPage == 'documents' ||
      currentPage == 'reports' ||
      currentPage == 'alerts';

  // ==========================================================
  // الصفحات
  // ==========================================================

  Widget _buildPage() {
    if (!_isMainPage) {
      return SettingsScreen(
        selectedPage: currentPage,
        onBack: () => navigate('home'),
        onLockStateChanged: _handleLockStateChanged,

        // لا يوجد اشتراك أو فترة تجريبية
        onSubscriptionDeactivated: () {
          if (!mounted) return;

          setState(() {
            currentPage = 'home';
          });
        },
      );
    }

    return IndexedStack(
      index: getCurrentIndex(),
      children: _mainPages,
    );
  }

  // ==========================================================
  // واجهة التطبيق
  // ==========================================================

  @override
  Widget build(BuildContext context) {
    if (_loadingLock) {
      return const Material(
        color: Color(0xffF7F9FC),
        child: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    return Stack(
      children: [
        Scaffold(
          key: scaffoldKey,

          endDrawer: SideMenu(
            onNavigate: navigate,
            isAdmin: false,
            onAdminLogout: () {},
          ),

          body: SafeArea(
            child: Column(
              children: [
                AppHeader(
                  alertCount:
                      context.watch<AlertProvider>().alertCount,
                  onMenuTap: () {
                    scaffoldKey.currentState?.openEndDrawer();
                  },
                ),

                Expanded(
                  child: _buildPage(),
                ),

                if (_isMainPage)
                  SizedBox(
                    height: 64,
                    child: BottomNavigation(
                      currentIndex: getBottomNavigationIndex(),
                      onTap: (index) {
                        const pages = [
                          'home',
                          'employees',
                          'visits',
                          'documents',
                          'reports',
                        ];

                        if (index < 0 ||
                            index >= pages.length) {
                          return;
                        }

                        navigate(pages[index]);
                      },
                    ),
                  ),
              ],
            ),
          ),
        ),

        // قفل التطبيق اختياري
        if (_isLocked)
          AppLockScreen(
            onUnlock: _verifyPin,
            onBackToHome: () {
              setState(() {
                currentPage = 'home';
                _isLocked = false;
              });
            },
          ),
      ],
    );
  }
}

// ============================================================
// شاشة قفل التطبيق - اختيارية
// ============================================================

class AppLockScreen extends StatefulWidget {
  final Future<bool> Function(String pin) onUnlock;
  final VoidCallback? onBackToHome;

  const AppLockScreen({
    super.key,
    required this.onUnlock,
    this.onBackToHome,
  });

  @override
  State<AppLockScreen> createState() => _AppLockScreenState();
}

class _AppLockScreenState extends State<AppLockScreen> {
  final TextEditingController _pinController =
      TextEditingController();

  bool _checking = false;
  String? _error;

  @override
  void dispose() {
    _pinController.dispose();
    super.dispose();
  }

  Future<void> _unlock() async {
    final pin = _pinController.text.trim();

    if (pin.isEmpty) {
      setState(() {
        _error = 'أدخل الرقم السري';
      });
      return;
    }

    setState(() {
      _checking = true;
      _error = null;
    });

    final success = await widget.onUnlock(pin);

    if (!mounted) return;

    setState(() {
      _checking = false;
    });

    if (!success) {
      setState(() {
        _error = 'الرقم السري غير صحيح';
      });

      _pinController.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Material(
        color: const Color(0xffF7F9FC),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 380),
                child: Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(
                      color: const Color(0xffE5E7EB),
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.lock_outline_rounded,
                        size: 55,
                        color: Color(0xff2864D7),
                      ),

                      const SizedBox(height: 18),

                      const Text(
                        'التطبيق مقفل',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      const SizedBox(height: 10),

                      const Text(
                        'أدخل الرقم السري للمتابعة',
                        textAlign: TextAlign.center,
                      ),

                      const SizedBox(height: 22),

                      TextField(
                        controller: _pinController,
                        obscureText: true,
                        keyboardType: TextInputType.number,
                        textAlign: TextAlign.center,
                        maxLength: 20,
                        onSubmitted: (_) => _unlock(),
                        decoration: const InputDecoration(
                          hintText: 'الرقم السري',
                          counterText: '',
                          border: OutlineInputBorder(),
                        ),
                      ),

                      if (_error != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          _error!,
                          style: const TextStyle(
                            color: Colors.red,
                          ),
                        ),
                      ],

                      const SizedBox(height: 16),

                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: ElevatedButton(
                          onPressed: _checking ? null : _unlock,
                          child: _checking
                              ? const CircularProgressIndicator()
                              : const Text('فتح التطبيق'),
                        ),
                      ),

                      const SizedBox(height: 12),

                      TextButton(
                        onPressed: widget.onBackToHome,
                        child: const Text('الرئيسية'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}