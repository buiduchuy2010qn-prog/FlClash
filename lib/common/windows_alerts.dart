import 'dart:convert';
import 'dart:ffi';
import 'dart:io';

import 'package:ffi/ffi.dart';

const _wdaNone = 0x00000000;
const _wdaExcludeFromCapture = 0x00000011;
const _flutterWindowClass = 'FLUTTER_RUNNER_WIN32_WINDOW';

typedef WindowsToastProcessRunner =
    Future<ProcessResult> Function(String executable, List<String> arguments);

abstract final class WindowsPrivacyShield {
  static DynamicLibrary? _user32;

  static bool setEnabled(bool enable, {bool? isWindowsOverride}) {
    if (!(isWindowsOverride ?? Platform.isWindows)) {
      return false;
    }
    try {
      final user32 = _user32 ??= DynamicLibrary.open('user32.dll');
      final findWindowEx = user32
          .lookupFunction<
            Pointer<Void> Function(
              Pointer<Void>,
              Pointer<Void>,
              Pointer<Utf16>,
              Pointer<Utf16>,
            ),
            Pointer<Void> Function(
              Pointer<Void>,
              Pointer<Void>,
              Pointer<Utf16>,
              Pointer<Utf16>,
            )
          >('FindWindowExW');
      final getWindowPid = user32
          .lookupFunction<
            Uint32 Function(Pointer<Void>, Pointer<Uint32>),
            int Function(Pointer<Void>, Pointer<Uint32>)
          >('GetWindowThreadProcessId');
      final setAffinity = user32
          .lookupFunction<
            Int32 Function(Pointer<Void>, Uint32),
            int Function(Pointer<Void>, int)
          >('SetWindowDisplayAffinity');
      final className = _flutterWindowClass.toNativeUtf16();
      final pidOut = calloc<Uint32>();
      try {
        var hwnd = findWindowEx(nullptr, nullptr, className, nullptr);
        while (hwnd != nullptr) {
          pidOut.value = 0;
          getWindowPid(hwnd, pidOut);
          if (pidOut.value == pid) {
            final affinity = enable ? _wdaExcludeFromCapture : _wdaNone;
            return setAffinity(hwnd, affinity) != 0;
          }
          hwnd = findWindowEx(nullptr, hwnd, className, nullptr);
        }
        return false;
      } finally {
        calloc.free(className);
        calloc.free(pidOut);
      }
    } catch (_) {
      return false;
    }
  }
}

bool setWindowsPrivacyScreenShield(bool enable, {bool? isWindowsOverride}) =>
    WindowsPrivacyShield.setEnabled(
      enable,
      isWindowsOverride: isWindowsOverride,
    );

String buildWindowsToastScript({required String title, required String body}) {
  final titleBase64 = base64Encode(utf8.encode(title));
  final bodyBase64 = base64Encode(utf8.encode(body));
  return '\$t=[Text.Encoding]::UTF8.GetString('
      '[Convert]::FromBase64String(\'$titleBase64\'));'
      '\$b=[Text.Encoding]::UTF8.GetString('
      '[Convert]::FromBase64String(\'$bodyBase64\'));'
      '[Windows.UI.Notifications.ToastNotificationManager,'
      'Windows.UI.Notifications,ContentType=WindowsRuntime]|Out-Null;'
      '[Windows.Data.Xml.Dom.XmlDocument,'
      'Windows.Data.Xml.Dom.XmlDocument,ContentType=WindowsRuntime]|Out-Null;'
      '\$x=New-Object Windows.Data.Xml.Dom.XmlDocument;'
      '\$x.LoadXml(\'<toast><visual><binding template="ToastGeneric">'
      '<text></text><text></text></binding></visual></toast>\');'
      '\$n=\$x.GetElementsByTagName(\'text\');'
      '\$n.Item(0).AppendChild(\$x.CreateTextNode(\$t))|Out-Null;'
      '\$n.Item(1).AppendChild(\$x.CreateTextNode(\$b))|Out-Null;'
      '\$toast=[Windows.UI.Notifications.ToastNotification]::new(\$x);'
      '[Windows.UI.Notifications.ToastNotificationManager]'
      '::CreateToastNotifier(\'{1AC14E77-02E7-4E5D-B744-2EB1AE5198B7}'
      '\\WindowsPowerShell\\v1.0\\powershell.exe\').Show(\$toast)';
}

String encodePowerShellUtf16Base64(String script) {
  final utf16Bytes = <int>[];
  for (final unit in script.codeUnits) {
    utf16Bytes
      ..add(unit & 0xff)
      ..add((unit >> 8) & 0xff);
  }
  return base64Encode(utf16Bytes);
}

Future<bool> showWindowsAlertNotification({
  required String title,
  required String body,
  WindowsToastProcessRunner? runProcess,
  bool? isWindowsOverride,
}) async {
  if (!(isWindowsOverride ?? Platform.isWindows)) {
    return false;
  }
  if (title.trim().isEmpty && body.trim().isEmpty) {
    return false;
  }
  try {
    final script = buildWindowsToastScript(title: title, body: body);
    final encoded = encodePowerShellUtf16Base64(script);
    final runner = runProcess ?? Process.run;
    final result = await runner('powershell.exe', [
      '-NoProfile',
      '-NonInteractive',
      '-WindowStyle',
      'Hidden',
      '-EncodedCommand',
      encoded,
    ]).timeout(const Duration(seconds: 10));
    return result.exitCode == 0;
  } catch (_) {
    return false;
  }
}
