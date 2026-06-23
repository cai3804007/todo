import 'dart:io';

import 'package:icloud_storage/icloud_storage.dart';
import 'package:path_provider/path_provider.dart';

/// 云同步抽象，便于以后接入不同后端。
abstract class SyncService {
  /// 把本地数据推送到云端。
  Future<void> push(String payload);

  /// 从云端拉取数据；无数据时返回 null。
  Future<String?> pull();
}

/// 默认实现：不做任何同步（纯本地）。
class NoopSyncService implements SyncService {
  @override
  Future<void> push(String payload) async {}

  @override
  Future<String?> pull() async => null;
}

/// 基于 iCloud 容器的文件级同步，仅在 Apple 平台生效。
///
/// 需要在 Xcode 中为 iOS/macOS 开启 iCloud 能力并配置同名容器。
class ICloudSyncService implements SyncService {
  ICloudSyncService({required this.containerId});

  final String containerId;
  static const _remoteName = 'remind_me_data.json';

  bool get _supported => Platform.isIOS || Platform.isMacOS;

  @override
  Future<void> push(String payload) async {
    if (!_supported) return;
    try {
      final dir = await getTemporaryDirectory();
      final tmp = File('${dir.path}/$_remoteName');
      await tmp.writeAsString(payload);
      await ICloudStorage.upload(
        containerId: containerId,
        filePath: tmp.path,
        destinationRelativePath: _remoteName,
      );
    } catch (_) {
      // iCloud 容器未配置或暂不可用时静默降级为纯本地。
    }
  }

  @override
  Future<String?> pull() async {
    if (!_supported) return null;
    try {
      final files = await ICloudStorage.gather(containerId: containerId);
      final exists = files.any((f) => f.relativePath == _remoteName);
      if (!exists) return null;

      final dir = await getTemporaryDirectory();
      final dest = '${dir.path}/pulled_$_remoteName';
      await ICloudStorage.download(
        containerId: containerId,
        relativePath: _remoteName,
        destinationFilePath: dest,
      );
      final file = File(dest);
      if (await file.exists()) {
        return await file.readAsString();
      }
      return null;
    } catch (_) {
      return null;
    }
  }
}

/// iCloud 容器 Id，需与 Xcode 中配置保持一致。
const String kICloudContainerId = 'iCloud.com.sean.remindme';
