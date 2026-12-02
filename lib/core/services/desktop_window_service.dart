import 'dart:io';

import 'package:flutter/material.dart';
import 'package:window_manager/window_manager.dart';

import '../constants/app_constants.dart';

/// Masaüstü penceresini uygulama açılışında yapılandırır.
abstract final class DesktopWindowService {
  static Future<void> configure() async {
    if (!(Platform.isWindows || Platform.isLinux || Platform.isMacOS)) return;

    await windowManager.ensureInitialized();

    const WindowOptions options = WindowOptions(
      size: Size(1360, 860),
      minimumSize: Size(
        AppConstants.desktopMinWidth,
        AppConstants.desktopMinHeight,
      ),
      center: true,
      title: AppConstants.appName,
      titleBarStyle: TitleBarStyle.normal,
      backgroundColor: Color(0xFFF6F7FB),
    );

    await windowManager.waitUntilReadyToShow(options, () async {
      await windowManager.maximize();
      await windowManager.show();
      await windowManager.focus();
    });
  }
}
