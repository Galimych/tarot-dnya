import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import '../data/app_links.dart';

/// Сведения о новой версии приложения.
class UpdateInfo {
  final int latestBuild;
  final String latestVersion;
  final List<String> notes;
  final String storeUrl;

  /// true, если установленная версия ниже минимально допустимой: окно
  /// нельзя закрыть, пока пользователь не обновится.
  final bool forced;

  const UpdateInfo({
    required this.latestBuild,
    required this.latestVersion,
    required this.notes,
    required this.storeUrl,
    required this.forced,
  });
}

/// Проверка выхода новой версии. Раз в несколько часов приложение читает
/// маленький файл с номером последней версии (его владелец обновляет вручную
/// после публикации в RuStore). Любая ошибка сети игнорируется: тогда
/// напоминания просто нет.
class UpdateService {
  UpdateService._();

  static const String manifestUrl = 'https://galimych.github.io/tarot-dnya-update.json';

  static const _kCachedManifest = 'update_cached_manifest';
  static const _kLastFetch = 'update_last_fetch_ms';
  static const _kDismissedBuild = 'update_dismissed_build';
  static const _kDismissedAt = 'update_dismissed_at_ms';

  static const Duration _fetchEvery = Duration(hours: 6);
  static const Duration _remindEvery = Duration(days: 3);

  /// Возвращает данные об обновлении, если оно есть и пора о нём напомнить.
  static Future<UpdateInfo?> checkForUpdate() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final now = DateTime.now().millisecondsSinceEpoch;
      final package = await PackageInfo.fromPlatform();
      final currentBuild = int.tryParse(package.buildNumber) ?? 0;

      final manifest = await _loadManifest(prefs, now);
      if (manifest == null) return null;

      final latest = (manifest['latest_build'] as num?)?.toInt() ?? 0;
      if (latest <= currentBuild) return null;

      final minBuild = (manifest['min_build'] as num?)?.toInt() ?? 0;
      final forced = currentBuild < minBuild;

      if (!forced) {
        final dismissedBuild = prefs.getInt(_kDismissedBuild) ?? 0;
        final dismissedAt = prefs.getInt(_kDismissedAt) ?? 0;
        if (dismissedBuild == latest && now - dismissedAt < _remindEvery.inMilliseconds) {
          return null;
        }
      }

      final notes = (manifest['notes'] as List<dynamic>? ?? const [])
          .map((e) => e.toString().trim())
          .where((e) => e.isNotEmpty)
          .take(6)
          .toList();

      return UpdateInfo(
        latestBuild: latest,
        latestVersion: (manifest['latest_version'] ?? '').toString(),
        notes: notes,
        storeUrl: _safeStoreUrl(manifest['store_url']),
        forced: forced,
      );
    } catch (_) {
      return null;
    }
  }

  /// Запоминает, что пользователь отложил это обновление.
  static Future<void> markDismissed(UpdateInfo info) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_kDismissedBuild, info.latestBuild);
      await prefs.setInt(_kDismissedAt, DateTime.now().millisecondsSinceEpoch);
    } catch (_) {}
  }

  /// Открывает страницу приложения в RuStore.
  static Future<void> openStore(UpdateInfo info) async {
    final url = info.storeUrl.isNotEmpty ? info.storeUrl : appStoreUrl;
    try {
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } catch (_) {}
  }

  static Future<Map<String, dynamic>?> _loadManifest(SharedPreferences prefs, int now) async {
    final lastFetch = prefs.getInt(_kLastFetch) ?? 0;
    final cached = prefs.getString(_kCachedManifest);
    if (cached != null && now - lastFetch < _fetchEvery.inMilliseconds) {
      return _decode(cached);
    }
    final fresh = await _download();
    if (fresh != null && _decode(fresh) != null) {
      await prefs.setString(_kCachedManifest, fresh);
      await prefs.setInt(_kLastFetch, now);
      return _decode(fresh);
    }
    return cached == null ? null : _decode(cached);
  }

  static Map<String, dynamic>? _decode(String body) {
    try {
      final value = jsonDecode(body);
      return value is Map<String, dynamic> ? value : null;
    } catch (_) {
      return null;
    }
  }

  static Future<String?> _download() async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 6);
    try {
      final request = await client.getUrl(Uri.parse(manifestUrl)).timeout(const Duration(seconds: 8));
      final response = await request.close().timeout(const Duration(seconds: 8));
      if (response.statusCode != 200) return null;
      return await response.transform(utf8.decoder).join().timeout(const Duration(seconds: 8));
    } catch (_) {
      return null;
    } finally {
      client.close(force: true);
    }
  }

  /// Ссылка из файла принимается только если она ведёт на rustore.ru.
  static String _safeStoreUrl(dynamic value) {
    final url = value?.toString() ?? '';
    final uri = Uri.tryParse(url);
    if (uri != null &&
        uri.scheme == 'https' &&
        (uri.host == 'www.rustore.ru' || uri.host == 'rustore.ru')) {
      return url;
    }
    return appStoreUrl;
  }
}
