import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'config.dart';
import 'main.dart';

class UpdateInfo {
  final String version;
  final String apk;
  UpdateInfo(this.version, this.apk);
}

/// Android app only: checks version.json published with every build.
Future<UpdateInfo?> checkForUpdate() async {
  if (kIsWeb) return null;
  try {
    final rs = await http.get(Uri.parse('$kUpdateUrl?t=${DateTime.now().millisecondsSinceEpoch}')).timeout(const Duration(seconds: 6));
    final j = jsonDecode(utf8.decode(rs.bodyBytes));
    final info = await PackageInfo.fromPlatform();
    final cur = int.tryParse(info.buildNumber) ?? 0;
    if ((j['build'] as int) > cur) return UpdateInfo('${j['version']}', '${j['apk']}');
  } catch (_) {}
  return null;
}

class UpdateBanner extends StatelessWidget {
  final UpdateInfo info;
  final VoidCallback onClose;
  const UpdateBanner({super.key, required this.info, required this.onClose});
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Material(
      color: cs.primary,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        child: Row(children: [
          Icon(Icons.system_update, color: cs.onPrimary),
          const SizedBox(width: 10),
          Expanded(child: Text(settings.t('فيه تحديث جديد (${info.version})', 'Update available (${info.version})'), style: TextStyle(color: cs.onPrimary, fontWeight: FontWeight.w700))),
          TextButton(onPressed: () => launchUrl(Uri.parse(info.apk), mode: LaunchMode.externalApplication), child: Text(settings.t('تحميل', 'Download'), style: TextStyle(color: cs.onPrimary))),
          IconButton(onPressed: onClose, icon: Icon(Icons.close, color: cs.onPrimary)),
        ]),
      ),
    );
  }
}
