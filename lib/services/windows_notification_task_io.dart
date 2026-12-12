
import 'dart:io';

Future<bool> registerWindowsNotificationTask() async {
  if (!Platform.isWindows) return false;

  final executablePath =
      Platform.resolvedExecutable.replaceAll("'", "''");

  final script = r'''
$exe = '__EXECUTABLE_PATH__'

$action = New-ScheduledTaskAction `
  -Execute $exe `
  -Argument '--notification-worker'

$trigger = New-ScheduledTaskTrigger `
  -Daily `
  -At '9:00AM'

$principal = New-ScheduledTaskPrincipal `
  -UserId "$env:USERDOMAIN\$env:USERNAME" `
  -LogonType Interactive `
  -RunLevel Limited

$settings = New-ScheduledTaskSettingsSet `
  -StartWhenAvailable `
  -WakeToRun `
  -AllowStartIfOnBatteries `
  -DontStopIfGoingOnBatteries

Register-ScheduledTask `
  -TaskName 'EmployeeIdentityManager-DailyNotifications' `
  -Action $action `
  -Trigger $trigger `
  -Principal $principal `
  -Settings $settings `
  -Description 'فحص انتهاء هويات الموظفين يوميًا' `
  -Force | Out-Null
'''.replaceAll('__EXECUTABLE_PATH__', executablePath);

  try {
    final result = await Process.run(
      'powershell.exe',
      [
        '-NoProfile',
        '-NonInteractive',
        '-ExecutionPolicy',
        'Bypass',
        '-Command',
        script,
      ],
      runInShell: false,
    );

    if (result.exitCode != 0) {
      print('Task registration failed: ${result.stderr}');
      print(result.stdout);
      return false;
    }

    return true;
  } catch (e) {
    print('Task registration error: $e');
    return false;
  }
}

void exitWindowsWorkerProcess() {
  if (Platform.isWindows) {
    exit(0);
  }
}
