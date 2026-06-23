import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:launch_at_startup/launch_at_startup.dart';
import 'package:tray_manager/tray_manager.dart';
import 'package:window_manager/window_manager.dart';

/// 桌面端（macOS / Windows / Linux）能力：
/// - 关闭窗口时隐藏到托盘/菜单栏而非退出。
/// - 托盘图标 + 右键菜单（显示主界面 / 退出）。
/// - 开机自启动。
class DesktopService with TrayListener, WindowListener {
  DesktopService._();
  static final DesktopService instance = DesktopService._();

  bool get isDesktop =>
      !kIsWeb &&
      (Platform.isMacOS || Platform.isWindows || Platform.isLinux);

  bool _trayReady = false;

  String get _iconPath =>
      Platform.isWindows ? 'assets/tray_icon.ico' : 'assets/tray_icon.png';

  /// 在 runApp 之前调用，初始化窗口与托盘。
  Future<void> setupWindow() async {
    if (!isDesktop) return;
    await windowManager.ensureInitialized();

    const options = WindowOptions(
      size: Size(420, 720),
      minimumSize: Size(360, 540),
      center: true,
      title: '提醒助手',
    );
    await windowManager.waitUntilReadyToShow(options, () async {
      await windowManager.show();
      await windowManager.focus();
    });

    windowManager.addListener(this);
    trayManager.addListener(this);

    // 立即开启关闭拦截，避免等待异步设置加载期间点 x 直接退出。
    // 之后若用户在设置里关掉「隐藏到托盘」，再由 applyCloseToTray 覆盖。
    await windowManager.setPreventClose(true);

    launchAtStartup.setup(
      appName: '提醒助手',
      appPath: Platform.resolvedExecutable,
    );

    await _setupTray();
  }

  Future<void> _setupTray() async {
    if (_trayReady) return;
    try {
      await trayManager.setIcon(_iconPath, isTemplate: true);
      await trayManager.setToolTip('提醒助手');
      await _refreshMenu();
      _trayReady = true;
    } catch (_) {
      // 托盘不可用时忽略，不影响主功能。
    }
  }

  Future<void> _refreshMenu() async {
    await trayManager.setContextMenu(
      Menu(
        items: [
          MenuItem(key: 'show', label: '显示主界面'),
          MenuItem.separator(),
          MenuItem(key: 'quit', label: '退出'),
        ],
      ),
    );
  }

  /// 应用「关闭时隐藏到托盘」开关。
  Future<void> applyCloseToTray(bool closeToTray) async {
    if (!isDesktop) return;
    await windowManager.setPreventClose(closeToTray);
  }

  /// 应用「开机自启动」开关。
  Future<void> applyLaunchAtStartup(bool enabled) async {
    if (!isDesktop) return;
    try {
      final isEnabled = await launchAtStartup.isEnabled();
      if (enabled && !isEnabled) {
        await launchAtStartup.enable();
      } else if (!enabled && isEnabled) {
        await launchAtStartup.disable();
      }
    } catch (_) {
      // 部分平台/打包方式可能不支持，忽略错误。
    }
  }

  Future<void> showWindow() async {
    // 恢复 Dock 图标（macOS）/任务栏（Win/Linux）并显示窗口。
    await windowManager.setSkipTaskbar(false);
    await windowManager.show();
    await windowManager.focus();
  }

  Future<void> _quit() async {
    await windowManager.setPreventClose(false);
    await trayManager.destroy();
    await windowManager.destroy();
  }

  @override
  void onWindowClose() async {
    // 仅当开启「隐藏到托盘」时，setPreventClose 为 true，这里才会被触发。
    if (await windowManager.isPreventClose()) {
      await windowManager.hide();
      // macOS 上切到 accessory 政策（从 Dock 移除）；Win/Linux 从任务栏隐藏。
      await windowManager.setSkipTaskbar(true);
    }
  }

  @override
  void onTrayIconMouseDown() {
    // macOS 菜单栏点击习惯弹出菜单；Windows/Linux 左键点击显示窗口。
    if (Platform.isMacOS) {
      trayManager.popUpContextMenu();
    } else {
      showWindow();
    }
  }

  @override
  void onTrayIconRightMouseDown() {
    trayManager.popUpContextMenu();
  }

  @override
  void onTrayMenuItemClick(MenuItem menuItem) {
    switch (menuItem.key) {
      case 'show':
        showWindow();
        break;
      case 'quit':
        _quit();
        break;
    }
  }
}
