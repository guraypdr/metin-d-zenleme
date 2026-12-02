import 'dart:io';

import 'package:flutter/foundation.dart';

/// Platformun dosya yöneticisinde bir klasörü açar.
abstract final class DesktopLauncher {
  static Future<bool> openDirectory(String path) async {
    try {
      if (Platform.isWindows) {
        await Process.start('explorer.exe', <String>[
          path,
        ], mode: ProcessStartMode.detached);
        return true;
      }
      if (Platform.isMacOS) {
        await Process.start('open', <String>[
          path,
        ], mode: ProcessStartMode.detached);
        return true;
      }
      if (Platform.isLinux) {
        await Process.start('xdg-open', <String>[
          path,
        ], mode: ProcessStartMode.detached);
        return true;
      }
    } catch (error) {
      debugPrint('Klasör açılamadı ($path): $error');
    }
    return false;
  }
}
