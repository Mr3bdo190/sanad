import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'main.dart';
import 'screens.dart';
import 'settings.dart';
import 'update.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  String version = '';
  @override
  void initState() {
    super.initState();
    PackageInfo.fromPlatform().then((i) => mounted ? setState(() => version = '${i.version}+${i.buildNumber}') : null);
  }

  Widget head(String s) => Padding(padding: const EdgeInsets.fromLTRB(18, 22, 18, 6), child: Text(s, style: TextStyle(color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.w800)));
  Widget sw(String k, bool v, String title, [String? sub]) => SwitchListTile(value: v, onChanged: (x) => settings.set(k, x), title: Text(title), subtitle: sub == null ? null : Text(sub));

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) {
        final t = settings.t;
        final s = settings;
        return Scaffold(
          appBar: AppBar(title: Text(t('الإعدادات', 'Settings'), style: const TextStyle(fontWeight: FontWeight.w800))),
          body: ListView(children: [
            ListTile(
              leading: Avatar(repo.me, size: 52),
              title: Text(repo.me?.name ?? '', style: const TextStyle(fontWeight: FontWeight.w800)),
              subtitle: Text(repo.me?.bio.isEmpty ?? true ? t('عدّل بياناتك', 'Edit your details') : repo.me!.bio),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => editProfile(context),
            ),
            head(t('المظهر', 'Appearance')),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: SegmentedButton<String>(
                segments: [ButtonSegment(value: 'system', label: Text(t('تلقائي', 'Auto'))), ButtonSegment(value: 'light', label: Text(t('فاتح', 'Light'))), ButtonSegment(value: 'dark', label: Text(t('داكن', 'Dark')))],
                selected: {s.theme},
                onSelectionChanged: (v) => s.set('theme', v.first),
              ),
            ),
            ListTile(
              title: Text(t('لون التطبيق', 'Accent color')),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Wrap(spacing: 12, children: [
                  for (var i = 0; i < Settings.accents.length; i++)
                    GestureDetector(
                      onTap: () => s.set('accent', i),
                      child: CircleAvatar(radius: 16, backgroundColor: Color(Settings.accents[i]), child: s.accent == i ? const Icon(Icons.check, color: Colors.white, size: 18) : null),
                    ),
                ]),
              ),
            ),
            ListTile(
              title: Text(t('حجم الخط', 'Text size')),
              subtitle: Slider(value: s.textScale, min: .85, max: 1.4, divisions: 11, label: '${(s.textScale * 100).round()}%', onChanged: (v) => s.set('textScale', v)),
            ),
            sw('compact', s.compact, t('عرض مضغوط', 'Compact layout'), t('منشورات أقرب لبعض', 'Tighter post cards')),
            sw('dataSaver', s.dataSaver, t('موفر البيانات', 'Data saver'), t('ماتحمّلش صور المنشورات تلقائي', "Don't load post photos automatically")),
            head(t('اللغة', 'Language')),
            ListTile(title: const Text('العربية'), leading: Icon(s.lang == 'ar' ? Icons.radio_button_checked : Icons.radio_button_off), onTap: () => s.set('lang', 'ar')),
            ListTile(title: const Text('English'), leading: Icon(s.lang == 'en' ? Icons.radio_button_checked : Icons.radio_button_off), onTap: () => s.set('lang', 'en')),
            head(t('الإشعارات', 'Notifications')),
            Padding(padding: const EdgeInsets.symmetric(horizontal: 18), child: Text(t('الاختيارات دي بتتحفظ دلوقتي، والإشعارات الفعلية على الموبايل هتتضاف في نسخة جاية.', 'These choices are saved now. Real push notifications arrive in a later release.'), style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant))),
            sw('nMsg', s.notifMessages, t('الرسائل', 'Messages')),
            sw('nLike', s.notifLikes, t('الإعجابات', 'Likes')),
            sw('nCom', s.notifComments, t('التعليقات', 'Comments')),
            sw('nSt', s.notifStories, t('الحالات الجديدة', 'New stories')),
            sw('nSound', s.notifSound, t('الصوت', 'Sound')),
            sw('nPrev', s.notifPreview, t('إظهار نص الرسالة', 'Show message preview')),
            head(t('الخصوصية', 'Privacy')),
            sw('rr', s.readReceipts, t('علامات القراءة', 'Read receipts'), t('لو قفلتها مش هتظهر علامة إنك قريت الرسائل', "Others won't see when you read their messages")),
            sw('online', s.showOnline, t('إظهار إني أونلاين', 'Show online status')),
            sw('seen', s.hideLastSeen, t('إخفاء آخر ظهور', 'Hide last seen')),
            sw('priv', s.privateAccount, t('حساب خاص', 'Private account')),
            sw('dm', s.allowDm, t('السماح بالرسائل من أي حد', 'Allow messages from anyone')),
            head(t('الحساب', 'Account')),
            ListTile(leading: const Icon(Icons.edit_outlined), title: Text(t('تعديل الملف الشخصي', 'Edit profile')), onTap: () => editProfile(context)),
            ListTile(
              leading: const Icon(Icons.logout),
              title: Text(t('تسجيل خروج', 'Sign out')),
              onTap: () async {
                Navigator.of(context).popUntil((r) => r.isFirst);
                await repo.signOut();
              },
            ),
            head(t('عن التطبيق', 'About')),
            ListTile(leading: const Icon(Icons.info_outline), title: Text(t('الإصدار', 'Version')), subtitle: Text(version.isEmpty ? '...' : version)),
            ListTile(
              leading: const Icon(Icons.system_update_alt),
              title: Text(t('دور على تحديث', 'Check for updates')),
              onTap: () async {
                final u = await checkForUpdate();
                if (!context.mounted) return;
                toast(context, u == null ? t('أنت على آخر إصدار', "You're up to date") : t('فيه إصدار جديد ${u.version}', 'New version ${u.version}'));
              },
            ),
            ListTile(leading: const Icon(Icons.storage_outlined), title: Text(t('وضع التشغيل', 'Backend')), subtitle: Text(repo.isDemo ? t('تجريبي (مش متوصل بسيرفر)', 'Demo (no server)') : 'Supabase')),
            const SizedBox(height: 40),
          ]),
        );
      },
    );
  }
}
