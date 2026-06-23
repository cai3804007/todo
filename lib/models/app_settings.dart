/// 全局设置。
class AppSettings {
  AppSettings({
    this.globalEnabled = true,
    this.dndEnabled = false,
    this.dndStartMinutes = 22 * 60,
    this.dndEndMinutes = 7 * 60,
    this.icloudSyncEnabled = false,
    this.closeToTray = true,
    this.launchAtStartup = false,
  });

  /// 总开关，关闭后所有提醒暂停。
  bool globalEnabled;

  /// 勿扰时段开关。
  bool dndEnabled;
  int dndStartMinutes;
  int dndEndMinutes;

  /// iCloud 同步开关（仅 Apple 平台生效）。
  bool icloudSyncEnabled;

  /// 关闭窗口时隐藏到托盘而非退出（仅桌面端生效）。
  bool closeToTray;

  /// 开机自启动（仅桌面端生效）。
  bool launchAtStartup;

  AppSettings copyWith({
    bool? globalEnabled,
    bool? dndEnabled,
    int? dndStartMinutes,
    int? dndEndMinutes,
    bool? icloudSyncEnabled,
    bool? closeToTray,
    bool? launchAtStartup,
  }) {
    return AppSettings(
      globalEnabled: globalEnabled ?? this.globalEnabled,
      dndEnabled: dndEnabled ?? this.dndEnabled,
      dndStartMinutes: dndStartMinutes ?? this.dndStartMinutes,
      dndEndMinutes: dndEndMinutes ?? this.dndEndMinutes,
      icloudSyncEnabled: icloudSyncEnabled ?? this.icloudSyncEnabled,
      closeToTray: closeToTray ?? this.closeToTray,
      launchAtStartup: launchAtStartup ?? this.launchAtStartup,
    );
  }

  Map<String, dynamic> toJson() => {
        'globalEnabled': globalEnabled,
        'dndEnabled': dndEnabled,
        'dndStartMinutes': dndStartMinutes,
        'dndEndMinutes': dndEndMinutes,
        'icloudSyncEnabled': icloudSyncEnabled,
        'closeToTray': closeToTray,
        'launchAtStartup': launchAtStartup,
      };

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    return AppSettings(
      globalEnabled: json['globalEnabled'] as bool? ?? true,
      dndEnabled: json['dndEnabled'] as bool? ?? false,
      dndStartMinutes: json['dndStartMinutes'] as int? ?? 22 * 60,
      dndEndMinutes: json['dndEndMinutes'] as int? ?? 7 * 60,
      icloudSyncEnabled: json['icloudSyncEnabled'] as bool? ?? false,
      closeToTray: json['closeToTray'] as bool? ?? true,
      launchAtStartup: json['launchAtStartup'] as bool? ?? false,
    );
  }
}
