
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'package:window_manager/legacy.dart';

import 'app.dart';
import 'providers/employee_provider.dart';
import 'providers/visit_provider.dart';
import 'providers/alert_provider.dart';
import 'services/notification_service.dart';
import 'services/windows_notification_task.dart' as windows_task;

Future<void> main(List<String> args) async {
  WidgetsFlutterBinding.ensureInitialized();

  final isWindows =
      !kIsWeb && defaultTargetPlatform == TargetPlatform.windows;

  // مهمة الإشعارات الخلفية
  if (isWindows && args.contains('--notification-worker')) {
    try {
      await windowManager.ensureInitialized();
      await windowManager.hide();

      await NotificationService.instance.initialize();
      await NotificationService.instance.runWindowsDailyNotificationCheck();
    } catch (e, stackTrace) {
      debugPrint('Windows notification worker failed: $e');
      debugPrintStack(stackTrace: stackTrace);
    } finally {
      windows_task.exitWindowsWorkerProcess();
    }
    return;
  }

  // تهيئة مدير النافذة فقط قبل تشغيل التطبيق
  if (isWindows) {
    await windowManager.ensureInitialized();
  }

  // تشغيل الواجهة مباشرة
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

  // ضبط النافذة بعد بدء تشغيل الواجهة
  if (isWindows) {
    const windowOptions = WindowOptions(
      size: Size(700, 850),
      minimumSize: Size(700, 850),
      maximumSize: Size(700, 850),
      center: true,
      title: 'نظام إدارة الهويات',
    );

    unawaited(
      windowManager.waitUntilReadyToShow(
        windowOptions,
        () async {
          await windowManager.show();
          await windowManager.focus();
        },
      ),
    );
  }

  // تهيئة الإشعارات والمزامنة بعد أول إطار للواجهة
  WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!kIsWeb) {
      unawaited(_initializeNotifications(isWindows));
    }
  });
}

Future<void> _initializeNotifications(bool isWindows) async {
  try {
    await NotificationService.instance.initialize();

    if (isWindows) {
      await NotificationService.instance.configureWindowsDailyTask();
      await NotificationService.instance.syncStoredData();
      await NotificationService.instance.runWindowsDailyNotificationCheck();
    }
  } catch (e, stackTrace) {
    debugPrint('Notification initialization failed: $e');
    debugPrintStack(stackTrace: stackTrace);
  }
}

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

      home: const App(),
    );
  }
}
