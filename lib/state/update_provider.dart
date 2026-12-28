import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/models.dart';
import 'providers.dart';

class UpdateDownloadState {
  const UpdateDownloadState({
    this.info,
    this.busy = false,
    this.progress = 0,
    this.status = '',
    this.downloadedPath,
    this.cachedFileExists = false,
    this.error,
  });

  final ReleaseInfo? info;
  final bool busy;
  final double progress;
  final String status;
  final String? downloadedPath;
  final bool cachedFileExists;
  final String? error;

  bool get hasCachedFile => downloadedPath != null && cachedFileExists;

  UpdateDownloadState copyWith({
    ReleaseInfo? info,
    bool? busy,
    double? progress,
    String? status,
    String? downloadedPath,
    bool? cachedFileExists,
    String? error,
    bool clearError = false,
  }) {
    return UpdateDownloadState(
      info: info ?? this.info,
      busy: busy ?? this.busy,
      progress: progress ?? this.progress,
      status: status ?? this.status,
      downloadedPath: downloadedPath ?? this.downloadedPath,
      cachedFileExists: cachedFileExists ?? this.cachedFileExists,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class UpdateDownloadNotifier extends Notifier<UpdateDownloadState> {
  @override
  UpdateDownloadState build() => const UpdateDownloadState();

  void registerAvailable(ReleaseInfo info) {
    if (state.info?.version == info.version) return;
    state = UpdateDownloadState(info: info);
  }

  Future<void> startOrInstall(ReleaseInfo info) async {
    final updater = ref.read(updaterServiceProvider);

    // Verify cached file asynchronously (no sync disk I/O on UI thread).
    if (state.info?.version == info.version && state.downloadedPath != null && !state.busy) {
      final exists = await File(state.downloadedPath!).exists();
      if (!exists && state.cachedFileExists) {
        state = state.copyWith(cachedFileExists: false);
      }
      if (exists) {
      state = state.copyWith(clearError: true, status: 'Membuka installer Android...');
      try {
        await updater.installApk(state.downloadedPath!);
        await updater.cancelProgressNotification();
      } catch (e) {
        state = state.copyWith(error: updater.formatUpdaterError(e));
      }
      return;
      }
    }

    if (state.busy) return;
    state = UpdateDownloadState(
      info: info,
      busy: true,
      progress: 0.02,
      status: 'Memulai unduhan...',
    );

    var lastNotifPct = -1;
    var lastUiPct = -1;
    var lastUiEmitMs = 0;
    try {
      final path = await updater.downloadAndVerify(
        info,
        onProgress: (p, msg) {
          final pct = (p * 100).round();
          final nowMs = DateTime.now().millisecondsSinceEpoch;
          if (pct == 100 || pct - lastUiPct >= 1 || nowMs - lastUiEmitMs >= 120) {
            lastUiPct = pct;
            lastUiEmitMs = nowMs;
            state = state.copyWith(progress: p, status: msg);
          }
          if (pct != lastNotifPct && (pct == 100 || pct - lastNotifPct >= 3)) {
            lastNotifPct = pct;
            updater.showProgressNotification(
              title: 'Mengunduh Mcid Hub v${info.version}',
              body: '$msg $pct%',
              progress: pct,
              ongoing: true,
            );
          }
        },
      );

      state = state.copyWith(
        busy: false,
        progress: 1.0,
        status: 'Siap dipasang',
        downloadedPath: path,
        cachedFileExists: true,
        clearError: true,
      );
      await updater.showProgressNotification(
        title: 'Mcid Hub v${info.version} Siap Dipasang',
        body: 'Ketuk untuk melanjutkan instalasi.',
        progress: 100,
        ongoing: false,
      );

      try {
        await updater.installApk(path);
        await updater.cancelProgressNotification();
      } catch (e) {
        state = state.copyWith(error: updater.formatUpdaterError(e));
      }
    } catch (e) {
      await updater.cancelProgressNotification();
      state = state.copyWith(
        busy: false,
        error: updater.formatUpdaterError(e),
      );
    }
  }
}

final updateDownloadProvider =
    NotifierProvider<UpdateDownloadNotifier, UpdateDownloadState>(
  UpdateDownloadNotifier.new,
);
