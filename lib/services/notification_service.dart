
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import 'windows_notification_task.dart' as windows_task;

enum NotificationType {
  employee,
  visit,
  document,
  insurance,
}

class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;

  bool get _isWindows =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.windows;

  // ============================================================
  // Notification Details
  // ============================================================

  NotificationDetails _platformNotificationDetails({bool test = false}) {
    if (_isWindows) {
      return const NotificationDetails(
        windows: WindowsNotificationDetails(),
      );
    }

    return NotificationDetails(
      android: AndroidNotificationDetails(
        test ? 'expiry_test' : 'expiry_reminders',
        test ? 'اختبار تنبيهات الاستحقاق' : 'تنبيهات الاستحقاق',
        channelDescription: test
            ? 'إشعارات اختبار نظام إدارة الهويات'
            : 'تنبيهات انتهاء الهويات والزيارات والوثائق والتأمين',
        importance: test ? Importance.max : Importance.high,
        priority: Priority.high,
        icon: '@mipmap/ic_launcher',
        enableVibration: true,
      ),
    );
  }

  // ============================================================
  // Initialization
  // ============================================================

  Future<void> initialize() async {
    if (_initialized) return;

    tz.initializeTimeZones();

    try {
      final timezoneInfo = await FlutterTimezone.getLocalTimezone();

      tz.setLocalLocation(
        tz.getLocation(timezoneInfo.identifier),
      );
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Timezone initialization failed: $e');
      }
    }

    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );

    final windowsSettings = _isWindows
        ? const WindowsInitializationSettings(
            appName: 'نظام إدارة الهويات',
            appUserModelId: 'EmployeeIdManager.Desktop',
            guid: '73d02f3d-4570-499b-af23-9a9072f6bf88',
          )
        : null;

    final initializationSettings = InitializationSettings(
      android: androidSettings,
      windows: windowsSettings,
    );

    await _notifications.initialize(
      settings: initializationSettings,
      onDidReceiveNotificationResponse: _onNotificationTap,
    );

    final androidImplementation =
        _notifications.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();

    await androidImplementation?.requestNotificationsPermission();

    _initialized = true;
  }

  void _onNotificationTap(NotificationResponse response) {
    if (kDebugMode) {
      debugPrint('Notification clicked: ${response.payload}');
    }
  }

  // ============================================================
  // Helpers
  // ============================================================

  int _notificationId(
    NotificationType type,
    String itemId,
    int daysBefore,
  ) {
    final key = '${type.name}_${itemId}_$daysBefore';

    int hash = 0;

    for (final character in key.codeUnits) {
      hash = ((hash * 31) + character) & 0x7fffffff;
    }

    return hash;
  }

  DateTime? _parseDate(String value) {
    final normalized = value.trim().replaceAll('/', '-');

    if (normalized.isEmpty) return null;

    final direct = DateTime.tryParse(normalized);

    if (direct != null) {
      return DateTime(direct.year, direct.month, direct.day);
    }

    final parts = normalized.split('-');

    if (parts.length != 3) return null;

    final a = int.tryParse(parts[0]);
    final b = int.tryParse(parts[1]);
    final c = int.tryParse(parts[2]);

    if (a == null || b == null || c == null) return null;

    if (a > 31) {
      return DateTime.tryParse(
        '${a.toString().padLeft(4, '0')}-'
        '${b.toString().padLeft(2, '0')}-'
        '${c.toString().padLeft(2, '0')}',
      );
    }

    return DateTime.tryParse(
      '${c.toString().padLeft(4, '0')}-'
      '${b.toString().padLeft(2, '0')}-'
      '${a.toString().padLeft(2, '0')}',
    );
  }

  Future<bool> _notificationsEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool('notifications_enabled') ?? true;
  }

  String _titleForType(NotificationType type) {
    switch (type) {
      case NotificationType.employee:
        return 'تنبيه انتهاء الهوية';
      case NotificationType.visit:
        return 'تنبيه موعد الزيارة';
      case NotificationType.document:
        return 'تنبيه انتهاء الوثيقة';
      case NotificationType.insurance:
        return 'تنبيه انتهاء التأمين';
    }
  }

  String _expiredTitleForType(NotificationType type) {
    switch (type) {
      case NotificationType.employee:
        return 'انتهت الهوية';
      case NotificationType.visit:
        return 'انتهى موعد الزيارة';
      case NotificationType.document:
        return 'انتهت الوثيقة';
      case NotificationType.insurance:
        return 'انتهى التأمين';
    }
  }

  String _bodyForType({
    required NotificationType type,
    required String itemName,
    required int daysBefore,
  }) {
    final remaining = daysBefore == 90
        ? 'خلال 3 أشهر'
        : daysBefore == 30
            ? 'خلال 30 يومًا'
            : daysBefore == 15
                ? 'خلال 15 يومًا'
                : daysBefore == 7
                    ? 'خلال أسبوع'
                    : daysBefore == 3
                        ? 'خلال 3 أيام'
                        : daysBefore == 1
                            ? 'غدًا'
                            : 'اليوم';

    switch (type) {
      case NotificationType.employee:
        return 'هوية $itemName ستنتهي $remaining.';
      case NotificationType.visit:
        return 'موعد زيارة $itemName سيكون $remaining.';
      case NotificationType.document:
        return 'وثيقة $itemName ستنتهي $remaining.';
      case NotificationType.insurance:
        return 'تأمين $itemName سينتهي $remaining.';
    }
  }

  String _expiredDailyBodyForType({
    required NotificationType type,
    required String itemName,
  }) {
    switch (type) {
      case NotificationType.employee:
        return 'هوية $itemName منتهية. سيستمر التذكير يوميًا حتى يتم التجديد.';
      case NotificationType.visit:
        return 'موعد زيارة $itemName منتهٍ. سيستمر التذكير يوميًا حتى يتم التحديث.';
      case NotificationType.document:
        return 'وثيقة $itemName منتهية. سيستمر التذكير يوميًا حتى يتم التجديد.';
      case NotificationType.insurance:
        return 'تأمين $itemName منتهٍ. سيستمر التذكير يوميًا حتى يتم التجديد.';
    }
  }

  // ============================================================
  // Schedule Notification
  // ============================================================

  Future<void> scheduleNotification({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledDate,
    String? payload,
  }) async {
    await initialize();

    final now = tz.TZDateTime.now(tz.local);

    var localDate = tz.TZDateTime(
      tz.local,
      scheduledDate.year,
      scheduledDate.month,
      scheduledDate.day,
      scheduledDate.hour,
      scheduledDate.minute,
    );

    final today = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
    );

    final scheduledDay = tz.TZDateTime(
      tz.local,
      localDate.year,
      localDate.month,
      localDate.day,
    );

    if (scheduledDay.isBefore(today)) {
      return;
    }

    if (!localDate.isAfter(now)) {
      localDate = now.add(const Duration(seconds: 5));
    }

    await _notifications.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: localDate,
      notificationDetails: _platformNotificationDetails(),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      payload: payload,
    );

    if (kDebugMode) {
      try {
        final pending =
            await _notifications.pendingNotificationRequests();

        final found = pending.any((item) => item.id == id);

        debugPrint(
          'NOTIFICATION SCHEDULED => id=$id '
          '| pending=$found '
          '| date=$localDate '
          '| payload=$payload '
          '| total=${pending.length}',
        );
      } catch (e) {
        debugPrint('NOTIFICATION PENDING CHECK ERROR => $e');
      }
    }
  }

  // ============================================================
  // Daily Expired Reminder - Android
  // ============================================================

  Future<void> _scheduleDailyExpiredReminder({
    required NotificationType type,
    required String itemId,
    required String itemName,
    required DateTime expiryDate,
  }) async {
    await initialize();

    if (_isWindows) return;

    final now = tz.TZDateTime.now(tz.local);

    final expiryDay = tz.TZDateTime(
      tz.local,
      expiryDate.year,
      expiryDate.month,
      expiryDate.day,
      9,
      0,
    );

    tz.TZDateTime firstReminder;

    if (expiryDay.isAfter(now)) {
      firstReminder = tz.TZDateTime(
        tz.local,
        expiryDate.year,
        expiryDate.month,
        expiryDate.day + 1,
        9,
        0,
      );
    } else {
      final tomorrow = now.add(const Duration(days: 1));

      firstReminder = tz.TZDateTime(
        tz.local,
        tomorrow.year,
        tomorrow.month,
        tomorrow.day,
        9,
        0,
      );
    }

    final cleanName =
        itemName.trim().isEmpty ? 'العنصر' : itemName.trim();

    const androidDetails = AndroidNotificationDetails(
      'expiry_reminders',
      'تنبيهات الاستحقاق',
      channelDescription:
          'تنبيهات انتهاء الهويات والزيارات والوثائق والتأمين',
      importance: Importance.high,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
      enableVibration: true,
    );

    await _notifications.zonedSchedule(
      id: _notificationId(type, itemId, -1),
      title: _expiredTitleForType(type),
      body: _expiredDailyBodyForType(
        type: type,
        itemName: cleanName,
      ),
      scheduledDate: firstReminder,
      notificationDetails: const NotificationDetails(
        android: androidDetails,
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
      payload: '${type.name}:$itemId',
    );
  }

  // ============================================================
  // Schedule Item Reminders
  // ============================================================

  Future<void> scheduleItemReminders({
    required NotificationType type,
    required String itemId,
    required String itemName,
    required DateTime expiryDate,
    List<int> daysBefore = const [30, 15, 7, 3, 1],
  }) async {
    await initialize();

    await cancelItemNotifications(
      type: type,
      itemId: itemId,
    );

    if (!await _notificationsEnabled()) {
      return;
    }

    // ويندوز يعتمد على الفحص اليومي لجميع أنواع السجلات.
    // أندرويد يستمر باستخدام الجدولة المعتادة.
    if (_isWindows) {
      return;
    }

    final cleanName =
        itemName.trim().isEmpty ? 'العنصر' : itemName.trim();

    for (final days in daysBefore) {
      final target = DateTime(
        expiryDate.year,
        expiryDate.month,
        expiryDate.day,
      ).subtract(Duration(days: days));

      final notificationDate = DateTime(
        target.year,
        target.month,
        target.day,
        9,
        0,
      );

      await scheduleNotification(
        id: _notificationId(type, itemId, days),
        title: _titleForType(type),
        body: _bodyForType(
          type: type,
          itemName: cleanName,
          daysBefore: days,
        ),
        scheduledDate: notificationDate,
        payload: '${type.name}:$itemId',
      );
    }

    final expiry = DateTime(
      expiryDate.year,
      expiryDate.month,
      expiryDate.day,
      9,
      0,
    );

    await scheduleNotification(
      id: _notificationId(type, itemId, 0),
      title: _expiredTitleForType(type),
      body: '$cleanName انتهى اليوم.',
      scheduledDate: expiry,
      payload: '${type.name}:$itemId',
    );

    await _scheduleDailyExpiredReminder(
      type: type,
      itemId: itemId,
      itemName: cleanName,
      expiryDate: expiryDate,
    );
  }

  // ============================================================
  // Employee
  // ============================================================

  Future<void> scheduleEmployee({
    required String employeeId,
    required String employeeName,
    required DateTime identityExpiry,
  }) async {
    await scheduleItemReminders(
      type: NotificationType.employee,
      itemId: employeeId,
      itemName: employeeName,
      expiryDate: identityExpiry,
      daysBefore: const [30, 15, 7],
    );

    if (_isWindows) {
      await runWindowsDailyNotificationCheck();
    } else {
      await showEmployeeExpiryAlertIfNeeded(
        employeeId: employeeId,
        employeeName: employeeName,
        identityExpiry: identityExpiry,
      );
    }
  }

  Future<void> showEmployeeExpiryAlertIfNeeded({
    required String employeeId,
    required String employeeName,
    required DateTime identityExpiry,
  }) async {
    await initialize();

    if (!await _notificationsEnabled()) return;
    if (employeeId.trim().isEmpty) return;

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final expiryDay = DateTime(
      identityExpiry.year,
      identityExpiry.month,
      identityExpiry.day,
    );

    final daysRemaining = expiryDay.difference(today).inDays;

    final prefs = await SharedPreferences.getInstance();
    final alertWindow = prefs.getInt('notification_days') ?? 30;

    if (daysRemaining < 0 || daysRemaining > alertWindow) return;

    final expiryKey =
        '${identityExpiry.year}-'
        '${identityExpiry.month.toString().padLeft(2, '0')}-'
        '${identityExpiry.day.toString().padLeft(2, '0')}';

    final markerKey =
        'expiry_alert_shown_employee_${employeeId}_$expiryKey';

    if (prefs.getBool(markerKey) ?? false) return;

    final cleanName =
        employeeName.trim().isEmpty ? 'الموظف' : employeeName.trim();

    final body = daysRemaining == 0
        ? 'هوية $cleanName تنتهي اليوم.'
        : daysRemaining == 1
            ? 'هوية $cleanName ستنتهي غدًا.'
            : 'هوية $cleanName ستنتهي خلال $daysRemaining يومًا.';

    final id = _notificationId(
      NotificationType.employee,
      employeeId,
      1000 + daysRemaining,
    );

    await _notifications.show(
      id: id,
      title: 'تنبيه انتهاء الهوية',
      body: body,
      notificationDetails: _platformNotificationDetails(),
      payload: '${NotificationType.employee.name}:$employeeId',
    );

    await prefs.setBool(markerKey, true);

    if (kDebugMode) {
      debugPrint(
        'IMMEDIATE EMPLOYEE ALERT => $cleanName '
        '| days=$daysRemaining | id=$id',
      );
    }
  }

  // ============================================================
  // Family Visits
  // ============================================================

  Future<void> scheduleVisit({
    required String visitId,
    required String visitName,
    required DateTime visitDate,
  }) async {
    await scheduleItemReminders(
      type: NotificationType.visit,
      itemId: visitId,
      itemName: visitName,
      expiryDate: visitDate,
      daysBefore: const [7, 3, 1],
    );

    if (_isWindows) {
      await runWindowsDailyNotificationCheck();
    }
  }

  // ============================================================
  // Insurance
  // ============================================================

  Future<void> scheduleInsurance({
    required String insuranceId,
    required String insuranceName,
    required DateTime expiryDate,
  }) async {
    await scheduleItemReminders(
      type: NotificationType.insurance,
      itemId: insuranceId,
      itemName: insuranceName,
      expiryDate: expiryDate,
      daysBefore: const [90, 30, 15, 7, 3, 1],
    );

    if (_isWindows) {
      await runWindowsDailyNotificationCheck();
    }
  }

  // ============================================================
  // Documents
  // ============================================================

  Future<void> scheduleDocument({
    required String documentId,
    required String documentName,
    required DateTime expiryDate,
  }) async {
    await scheduleItemReminders(
      type: NotificationType.document,
      itemId: documentId,
      itemName: documentName,
      expiryDate: expiryDate,
    );

    if (_isWindows) {
      await runWindowsDailyNotificationCheck();
    }
  }

  // ============================================================
  // Cancel Notifications
  // ============================================================

  Future<void> cancelItemNotifications({
    required NotificationType type,
    required String itemId,
  }) async {
    await initialize();

    // أضفنا 90 حتى يتم إلغاء تنبيه الثلاثة أشهر عند تعديل السجل.
    for (final days in const [90, 30, 15, 7, 3, 1, 0, -1]) {
      await _notifications.cancel(
        id: _notificationId(type, itemId, days),
      );
    }

    try {
      final pending =
          await _notifications.pendingNotificationRequests();

      final expectedPayload = '${type.name}:$itemId';

      for (final notification in pending) {
        if (notification.payload == expectedPayload) {
          await _notifications.cancel(id: notification.id);
        }
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Notification payload cancellation error: $e');
      }
    }
  }

  Future<void> rescheduleItem({
    required NotificationType type,
    required String itemId,
    required String itemName,
    required DateTime expiryDate,
  }) async {
    await cancelItemNotifications(
      type: type,
      itemId: itemId,
    );

    await scheduleItemReminders(
      type: type,
      itemId: itemId,
      itemName: itemName,
      expiryDate: expiryDate,
    );
  }

  Future<void> cancelAll() async {
    await initialize();
    await _notifications.cancelAll();
  }

  // ============================================================
  // Current Identity Alerts
  // ============================================================

  Future<int> showCurrentIdentityExpiryAlerts({
    int withinDays = 30,
  }) async {
    await initialize();

    final prefs = await SharedPreferences.getInstance();

    if (!(prefs.getBool('notifications_enabled') ?? true)) {
      return 0;
    }

    final employees =
        prefs.getStringList('saved_employees') ?? const <String>[];

    final now = DateTime.now();
    int shownCount = 0;

    for (final raw in employees) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is! Map) continue;

        final id = decoded['id']?.toString().trim() ?? '';
        final name = decoded['name']?.toString().trim() ?? 'الموظف';

        final expiry =
            _parseDate(decoded['expiryDate']?.toString() ?? '');

        if (expiry == null || id.isEmpty) continue;

        final today = DateTime(now.year, now.month, now.day);

        final expiryDay =
            DateTime(expiry.year, expiry.month, expiry.day);

        final daysRemaining = expiryDay.difference(today).inDays;

        if (daysRemaining > withinDays) continue;

        final notificationId = _notificationId(
          NotificationType.employee,
          id,
          900,
        );

        final String title;
        final String body;

        if (daysRemaining < 0) {
          title = 'انتهت الهوية';
          body = 'هوية $name منتهية منذ ${daysRemaining.abs()} يوم.';
        } else if (daysRemaining == 0) {
          title = 'انتهت الهوية اليوم';
          body = 'هوية $name تنتهي اليوم.';
        } else if (daysRemaining == 1) {
          title = 'تنبيه انتهاء الهوية';
          body = 'هوية $name ستنتهي غدًا.';
        } else {
          title = 'تنبيه انتهاء الهوية';
          body = 'هوية $name ستنتهي خلال $daysRemaining يومًا.';
        }

        await _notifications.show(
          id: notificationId,
          title: title,
          body: body,
          notificationDetails: _platformNotificationDetails(test: true),
          payload: '${NotificationType.employee.name}:$id',
        );

        shownCount++;
      } catch (e) {
        if (kDebugMode) {
          debugPrint('Current identity alert error: $e');
        }
      }
    }

    if (kDebugMode) {
      debugPrint(
        'CURRENT IDENTITY ALERT TEST => shown=$shownCount '
        '| totalEmployees=${employees.length} '
        '| withinDays=$withinDays',
      );
    }

    return shownCount;
  }

  // ============================================================
  // Test Notification
  // ============================================================

  Future<void> showTestNotification() async {
    await initialize();

    await _notifications.show(
      id: 999999,
      title: 'نظام إدارة الهويات',
      body: 'الإشعارات تعمل بشكل صحيح.',
      notificationDetails: _platformNotificationDetails(test: true),
    );
  }

  Future<List<PendingNotificationRequest>> pendingNotifications() async {
    await initialize();
    return _notifications.pendingNotificationRequests();
  }

  Future<void> scheduleDebugScheduledNotification({
    int minutesFromNow = 1,
  }) async {
    await initialize();

    final scheduled =
        DateTime.now().add(Duration(minutes: minutesFromNow));

    await scheduleNotification(
      id: 999998,
      title: 'اختبار الإشعار المجدول',
      body: 'إذا ظهر هذا الإشعار فجدولة الإشعارات تعمل بشكل صحيح.',
      scheduledDate: scheduled,
      payload: 'debug_scheduled_notification',
    );

    if (kDebugMode) {
      try {
        final pending =
            await _notifications.pendingNotificationRequests();

        final found = pending.any((item) => item.id == 999998);

        debugPrint(
          'SCHEDULE TEST => foundInPending=$found '
          '| pendingCount=${pending.length}',
        );
      } catch (e) {
        debugPrint('SCHEDULE TEST ERROR => $e');
      }
    }
  }

  Future<int> debugPendingNotificationCount() async {
    await initialize();

    final pending =
        await _notifications.pendingNotificationRequests();

    if (kDebugMode) {
      debugPrint('PENDING NOTIFICATIONS => ${pending.length}');

      for (final item in pending.take(30)) {
        debugPrint(
          'PENDING => id=${item.id} '
          '| title=${item.title} '
          '| payload=${item.payload}',
        );
      }
    }

    return pending.length;
  }

  // ============================================================
  // Sync Stored Data
  // ============================================================

  Future<void> syncStoredData() async {
    await initialize();

    final prefs = await SharedPreferences.getInstance();

    if (!(prefs.getBool('notifications_enabled') ?? true)) {
      await cancelAll();
      return;
    }

    // Employees
    final employees =
        prefs.getStringList('saved_employees') ?? const <String>[];

    for (final raw in employees) {
      try {
        final map = jsonDecode(raw);

        if (map is! Map) continue;

        final expiry =
            _parseDate(map['expiryDate']?.toString() ?? '');

        if (expiry == null) continue;

        await scheduleEmployee(
          employeeId: map['id']?.toString() ?? '',
          employeeName: map['name']?.toString() ?? 'الموظف',
          identityExpiry: expiry,
        );
      } catch (e) {
        if (kDebugMode) {
          debugPrint('Employee notification sync error: $e');
        }
      }
    }

    // Family visits and insurance
    final visits =
        prefs.getStringList('saved_visits') ?? const <String>[];

    for (final raw in visits) {
      try {
        final map = jsonDecode(raw);

        if (map is! Map) continue;

        final id = map['id']?.toString() ?? '';
        final name = map['visitorName']?.toString() ?? 'الزائر';

        final expiry =
            _parseDate(map['expiryDate']?.toString() ?? '');

        if (expiry != null && id.trim().isNotEmpty) {
          await scheduleVisit(
            visitId: id,
            visitName: name,
            visitDate: expiry,
          );
        }

        final insurance = _parseDate(
          map['insuranceExpiryDate']?.toString() ?? '',
        );

        if (insurance != null && id.trim().isNotEmpty) {
          await scheduleInsurance(
            insuranceId: id,
            insuranceName: name,
            expiryDate: insurance,
          );
        }
      } catch (e) {
        if (kDebugMode) {
          debugPrint('Visit notification sync error: $e');
        }
      }
    }

    // Documents
    final rawDocuments =
        prefs.getString('employee_id_app_documents_v2');

    if (rawDocuments != null && rawDocuments.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawDocuments);

        if (decoded is List) {
          for (final item in decoded) {
            if (item is! Map) continue;

            final expiry = _parseDate(
              item['expiry']?.toString() ?? '',
            );

            if (expiry == null) continue;

            final id = item['id']?.toString() ??
                item['number']?.toString() ??
                item['name']?.toString() ??
                '';

            await scheduleDocument(
              documentId: id,
              documentName: item['name']?.toString() ?? 'الوثيقة',
              expiryDate: expiry,
            );
          }
        }
      } catch (e) {
        if (kDebugMode) {
          debugPrint('Document notification sync error: $e');
        }
      }
    }

    if (_isWindows) {
      await runWindowsDailyNotificationCheck();
    }
  }

  // ============================================================
  // Windows Daily Task
  // ============================================================

  Future<void> configureWindowsDailyTask() async {
    if (!_isWindows) return;

    final registered =
        await windows_task.registerWindowsNotificationTask();

    if (!registered && kDebugMode) {
      debugPrint(
        'Could not register the Windows daily notification task.',
      );
    }
  }

  // ============================================================
  // Windows Daily Notification Check
  // ============================================================

  Future<int> runWindowsDailyNotificationCheck() async {
    if (!_isWindows) return 0;

    await initialize();

    final prefs = await SharedPreferences.getInstance();

    if (!(prefs.getBool('notifications_enabled') ?? true)) {
      return 0;
    }

    final employees =
        prefs.getStringList('saved_employees') ?? const <String>[];

    final visits =
        prefs.getStringList('saved_visits') ?? const <String>[];

    final rawDocuments =
        prefs.getString('employee_id_app_documents_v2');

    final now = DateTime.now();

    final today = DateTime(
      now.year,
      now.month,
      now.day,
    );

    final todayKey =
        '${today.year}-'
        '${today.month.toString().padLeft(2, '0')}-'
        '${today.day.toString().padLeft(2, '0')}';

    var shownCount = 0;

    // فحص السجلات المحفوظة.
    // يدعم id الأساسي والحقول البديلة للوثائق.
    Future<void> checkRecords({
      required List<String> records,
      required NotificationType type,
      required String nameField,
      required String fallbackName,
      required String expiryField,
      required Set<int> alertDays,
      List<String> idFallbackFields = const [],
    }) async {
      for (final raw in records) {
        try {
          final decoded = jsonDecode(raw);

          if (decoded is! Map) continue;

          var itemId = decoded['id']?.toString().trim() ?? '';

          // بعض الوثائق لا تحتوي على id.
          // نستخدم رقم الوثيقة أو اسمها بدلًا منه.
          if (itemId.isEmpty) {
            for (final field in idFallbackFields) {
              final value = decoded[field]?.toString().trim() ?? '';

              if (value.isNotEmpty) {
                itemId = value;
                break;
              }
            }
          }

          if (itemId.isEmpty) continue;

          final rawName =
              decoded[nameField]?.toString().trim() ?? '';

          final itemName =
              rawName.isEmpty ? fallbackName : rawName;

          final expiry = _parseDate(
            decoded[expiryField]?.toString() ?? '',
          );

          if (expiry == null) continue;

          final expiryDay = DateTime(
            expiry.year,
            expiry.month,
            expiry.day,
          );

          final daysRemaining =
              expiryDay.difference(today).inDays;

          final shouldNotify =
              alertDays.contains(daysRemaining) ||
              daysRemaining < 0;

          if (!shouldNotify) continue;

          final expiryKey =
              '${expiryDay.year}-'
              '${expiryDay.month.toString().padLeft(2, '0')}-'
              '${expiryDay.day.toString().padLeft(2, '0')}';

          // مفتاح منفصل لكل نوع ولكل يوم.
          // نحتفظ بمفتاح الموظفين القديم للتوافق.
          final markerKey = type == NotificationType.employee
              ? 'windows_employee_alert_${itemId}_${expiryKey}_$todayKey'
              : 'windows_${type.name}_alert_${itemId}_${expiryKey}_$todayKey';

          if (prefs.getBool(markerKey) ?? false) continue;

          final String title;
          final String body;

          if (daysRemaining < 0) {
            title = _expiredTitleForType(type);

            body = type == NotificationType.employee
                ? 'هوية $itemName منتهية منذ ${daysRemaining.abs()} يوم.'
                : type == NotificationType.visit
                    ? 'موعد زيارة $itemName منتهٍ منذ ${daysRemaining.abs()} يوم.'
                    : type == NotificationType.insurance
                        ? 'تأمين $itemName منتهٍ منذ ${daysRemaining.abs()} يوم.'
                        : 'وثيقة $itemName منتهية منذ ${daysRemaining.abs()} يوم.';
          } else {
            title = daysRemaining == 0
                ? _expiredTitleForType(type)
                : _titleForType(type);

            body = _bodyForType(
              type: type,
              itemName: itemName,
              daysBefore: daysRemaining,
            );
          }

          final dayNumber =
              int.parse(todayKey.replaceAll('-', ''));

          final notificationId = _notificationId(
            type,
            itemId,
            -1000000 - (dayNumber % 1000000),
          );

          await _notifications.show(
            id: notificationId,
            title: title,
            body: body,
            notificationDetails: const NotificationDetails(
              windows: WindowsNotificationDetails(),
            ),
            payload: '${type.name}:$itemId',
          );

          // نسجل التنبيه بعد نجاح إرساله.
          await prefs.setBool(markerKey, true);

          shownCount++;

          if (kDebugMode) {
            debugPrint(
              'WINDOWS ALERT => type=${type.name} '
              '| name=$itemName '
              '| days=$daysRemaining '
              '| id=$notificationId',
            );
          }
        } catch (e) {
          if (kDebugMode) {
            debugPrint(
              'Windows ${type.name} notification error: $e',
            );
          }
        }
      }
    }

    // 1. هويات الموظفين.
    await checkRecords(
      records: employees,
      type: NotificationType.employee,
      nameField: 'name',
      fallbackName: 'الموظف',
      expiryField: 'expiryDate',
      alertDays: const {30, 15, 7, 0},
    );

    // 2. مواعيد الزيارات العائلية.
    await checkRecords(
      records: visits,
      type: NotificationType.visit,
      nameField: 'visitorName',
      fallbackName: 'الزائر',
      expiryField: 'expiryDate',
      alertDays: const {7, 3, 1, 0},
    );

    // 3. انتهاء تأمين الزيارات.
    // أضفنا تنبيه 90 يومًا (3 أشهر).
    await checkRecords(
      records: visits,
      type: NotificationType.insurance,
      nameField: 'visitorName',
      fallbackName: 'الزائر',
      expiryField: 'insuranceExpiryDate',
      alertDays: const {90, 30, 15, 7, 3, 1, 0},
    );

    // 4. وثائق الشركة.
    if (rawDocuments != null && rawDocuments.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawDocuments);

        if (decoded is List) {
          final documentRecords = decoded
              .whereType<Map>()
              .map((item) => jsonEncode(item))
              .toList();

          await checkRecords(
            records: documentRecords,
            type: NotificationType.document,
            nameField: 'name',
            fallbackName: 'الوثيقة',
            expiryField: 'expiry',
            alertDays: const {30, 15, 7, 3, 1, 0},
            idFallbackFields: const ['number', 'name'],
          );
        }
      } catch (e) {
        if (kDebugMode) {
          debugPrint('Windows document notification error: $e');
        }
      }
    }

    if (kDebugMode) {
      debugPrint(
        'WINDOWS DAILY CHECK => '
        'shown=$shownCount '
        '| employees=${employees.length} '
        '| visits=${visits.length} '
        '| date=$todayKey',
      );
    }

    return shownCount;
  }
}
