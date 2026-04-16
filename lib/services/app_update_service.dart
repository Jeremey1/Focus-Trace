import 'package:flutter/foundation.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

class AppUpdateService extends ChangeNotifier {
  static const _updateUrlKey = 'app_update_url';

  String _updateUrl = '';
  String _versionLabel = 'Unknown';

  String get updateUrl => _updateUrl;
  String get versionLabel => _versionLabel;
  bool get hasUpdateUrl => _updateUrl.trim().isNotEmpty;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _updateUrl = prefs.getString(_updateUrlKey) ?? '';

    try {
      final info = await PackageInfo.fromPlatform();
      _versionLabel = '${info.version}+${info.buildNumber}';
    } catch (e) {
      debugPrint('AppUpdateService version load failed: $e');
    }

    notifyListeners();
  }

  Future<void> setUpdateUrl(String value) async {
    final trimmed = value.trim();
    _updateUrl = trimmed;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_updateUrlKey, trimmed);
    notifyListeners();
  }

  Future<bool> openUpdateUrl() async {
    final trimmed = _updateUrl.trim();
    if (trimmed.isEmpty) return false;
    final uri = Uri.tryParse(trimmed);
    if (uri == null) return false;
    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}
