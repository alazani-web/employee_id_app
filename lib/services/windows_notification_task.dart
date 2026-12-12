import 'windows_notification_task_stub.dart'
    if (dart.library.io) 'windows_notification_task_io.dart' as platform;

Future<bool> registerWindowsNotificationTask() {
  return platform.registerWindowsNotificationTask();
}

void exitWindowsWorkerProcess() {
  platform.exitWindowsWorkerProcess();
}
