import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/secure_store.dart';
import '../models/models.dart';
import '../services/api_client.dart';
import '../services/updater_service.dart';

final secureStoreProvider = Provider<SecureStore>((ref) => SecureStore());
final apiClientProvider = Provider<ApiClient>(
  (ref) => ApiClient(ref.watch(secureStoreProvider)),
);
final updaterServiceProvider = Provider<UpdaterService>((ref) => UpdaterService());

class ThemeModeNotifier extends Notifier<ThemeMode> {
  @override
  ThemeMode build() {
    _load();
    return ThemeMode.dark;
  }

  Future<void> _load() async {
    final saved = await ref.read(secureStoreProvider).readThemeMode();
    if (saved == 'light') {
      state = ThemeMode.light;
    } else if (saved == 'system') {
      state = ThemeMode.system;
    } else if (saved == 'dark') {
      state = ThemeMode.dark;
    }
  }

  Future<void> setMode(ThemeMode mode) async {
    state = mode;
    final raw = switch (mode) {
      ThemeMode.light => 'light',
      ThemeMode.system => 'system',
      ThemeMode.dark => 'dark',
    };
    await ref.read(secureStoreProvider).saveThemeMode(raw);
  }
}

final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(
  ThemeModeNotifier.new,
);

final itemsProvider = FutureProvider<List<McidItem>>((ref) async {
  return ref.watch(apiClientProvider).fetchItems();
});

final currentUserProvider = FutureProvider<McidUser?>((ref) async {
  return ref.watch(apiClientProvider).fetchMe();
});

final authProvidersProvider = FutureProvider<AuthProvidersInfo>((ref) async {
  return ref.watch(apiClientProvider).fetchAuthProviders();
});

final popupsProvider = FutureProvider<List<SitePopup>>((ref) async {
  return ref.watch(apiClientProvider).fetchPopups();
});

final leaderboardProvider = FutureProvider<Map<String, List<LeaderboardEntry>>>((ref) async {
  return ref.watch(apiClientProvider).fetchLeaderboard();
});

final chatMessagesProvider = FutureProvider<List<ChatMessage>>((ref) async {
  return ref.watch(apiClientProvider).fetchMessages();
});

final requestsProvider = FutureProvider<List<AddonRequest>>((ref) async {
  return ref.watch(apiClientProvider).fetchRequests();
});

final maintenanceProvider = FutureProvider<MaintenanceInfo>((ref) async {
  return ref.watch(apiClientProvider).fetchMaintenance();
});
