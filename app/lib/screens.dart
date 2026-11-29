import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'data.dart';
import 'main.dart';

String ago(DateTime d) {
  final m = DateTime.now().difference(d).inMinutes;
  if (m < 1) return settings.t('الآن', 'now');
  if (m < 60) return settings.t('$m د', '${m}m');
  if (m < 1440) return settings.t('${m ~/ 60} س', '${m ~/ 60}h');
  return settings.t('${m ~/ 1440} ي', '${m ~/ 1440}d');
}

String hm(DateTime d) => '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

void toast(BuildContext c, String m) => ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(m), behavior: SnackBarBehavior.floating));

class Avatar extends StatelessWidget {
  final AppUser? u;
  final double size;
  final bool ring;
  const Avatar(this.u, {super.key, this.size = 42, this.ring = false});
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final hue = ((u?.id.hashCode ?? 0) % 360).abs().toDouble();
    final base = HSLColor.fromAHSL(1, hue, .55, .5).toColor();
    final inner = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(colors: [base, cs.primary])),
      child: Text((u?.name ?? '?').characters.first.toUpperCase(), style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: size * .4)),
    );
    if (!ring) return inner;
    return Container(
      padding: const EdgeInsets.all(2.5),
      decoration: BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(colors: [cs.primary, const Color(0xFFEC4899)])),
      child: Container(padding: const EdgeInsets.all(2), decoration: BoxDecoration(shape: BoxShape.circle, color: Theme.of(context).scaffoldBackgroundColor), child: inner),
    );
  }
}

/// Loads data, shows a friendly Sanad-styled error/offline state with retry.
class Loader<T> extends StatefulWidget {
  final Future<T> Function() load;
  final Widget Function(BuildContext, T, Future<void> Function()) builder;
  const Loader({super.key, required this.load, required this.builder});
  @override
  State<Loader<T>> createState() => _LoaderState<T>();
}

class _LoaderState<T> extends State<Loader<T>> {
  T? data;
  Object? err;
  bool busy = true;
  Future<void> reload() async {
    try {
      final d = await widget.load();
      if (mounted) setState(() { data = d; err = null; busy = false; });
    } catch (e) {
      if (mounted) setState(() { err = e; busy = false; });
    }
  }

  @override
  void initState() {
    super.initState();
    reload();
  }

  @override
  Widget build(BuildContext context) {
    if (data != null) {
      return Column(children: [
        if (err != null) OfflineBar(onRetry: reload),
        Expanded(child: widget.builder(context, data as T, reload)),
      ]);
    }
    if (busy) return const Center(child: CircularProgressIndicator());
    return ErrorView(onRetry: () { setState(() => busy = true); reload(); });
  }
}

class OfflineBar extends StatelessWidget {
  final VoidCallback onRetry;
  const OfflineBar({super.key, required this.onRetry});
  @override
  Widget build(BuildContext context) => Material(
        color: const Color(0xFFF59E0B),
        child: InkWell(
          onTap: onRetry,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              const Icon(Icons.wifi_off, size: 16, color: Colors.black87),
              const SizedBox(width: 8),
              Text(settings.t('مفيش اتصال، بتشوف آخر نسخة. اضغط للتحديث', 'Offline, showing saved view. Tap to retry'), style: const TextStyle(color: Colors.black87, fontSize: 12, fontWeight: FontWeight.w700)),
            ]),
          ),
        ),
      );
}

class ErrorView extends StatelessWidget {
  final VoidCallback onRetry;
  const ErrorView({super.key, required this.onRetry});
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.wifi_off_rounded, size: 84, color: cs.primary),
          const SizedBox(height: 16),
          Text(settings.t('مفيش اتصال', 'No connection'), style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Text(settings.t('اتأكد من النت وجرب تاني', 'Check your internet and try again'), style: TextStyle(color: cs.onSurfaceVariant)),
          const SizedBox(height: 20),
          FilledButton.icon(onPressed: onRetry, icon: const Icon(Icons.refresh), label: Text(settings.t('إعادة المحاولة', 'Retry'))),
        ]),
      ),
    );
  }
}

// ---------------- Auth ----------------
class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});
  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final name = TextEditingController(), email = TextEditingController(), pass = TextEditingController();
  bool signup = false, busy = false, hide = true;
  Future<void> go() async {
    setState(() => busy = true);
    try {
      signup ? await repo.signUp(email.text.trim(), pass.text, name.text.trim()) : await repo.signIn(email.text.trim(), pass.text);
    } catch (e) {
      if (mounted) toast(context, '$e'.replaceAll('Exception: ', ''));
    }
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final t = settings.t;
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [cs.primary.withValues(alpha: .35), Theme.of(context).scaffoldBackgroundColor], stops: const [0, .45])),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(26),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Container(
                    width: 84, height: 84, alignment: Alignment.center,
                    margin: const EdgeInsets.only(bottom: 18),
                    decoration: BoxDecoration(borderRadius: BorderRadius.circular(26), gradient: LinearGradient(colors: [cs.primary, const Color(0xFFEC4899)], begin: Alignment.topLeft, end: Alignment.bottomRight)),
                    child: const Text('س', style: TextStyle(color: Colors.white, fontSize: 46, fontWeight: FontWeight.w900)),
                  ),
                  Text('سند · Sanad', textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineLarge?.copyWith(fontWeight: FontWeight.w900)),
                  const SizedBox(height: 6),
                  Text(t('اتواصل مع الناس اللي بتحبهم', 'Stay close to the people you love'), textAlign: TextAlign.center, style: TextStyle(color: cs.onSurfaceVariant)),
                  const SizedBox(height: 26),
                  if (signup) ...[TextField(controller: name, decoration: InputDecoration(hintText: t('الاسم', 'Name'), prefixIcon: const Icon(Icons.person_outline))), const SizedBox(height: 12)],
                  TextField(controller: email, keyboardType: TextInputType.emailAddress, decoration: InputDecoration(hintText: t('الإيميل', 'Email'), prefixIcon: const Icon(Icons.mail_outline))),
                  const SizedBox(height: 12),
                  TextField(controller: pass, obscureText: hide, decoration: InputDecoration(hintText: t('كلمة السر', 'Password'), prefixIcon: const Icon(Icons.lock_outline), suffixIcon: IconButton(icon: Icon(hide ? Icons.visibility_off : Icons.visibility), onPressed: () => setState(() => hide = !hide)))),
                  const SizedBox(height: 18),
                  FilledButton(onPressed: busy ? null : go, child: busy ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4)) : Text(signup ? t('إنشاء حساب', 'Create account') : t('دخول', 'Sign in'))),
                  TextButton(onPressed: () => setState(() => signup = !signup), child: Text(signup ? t('عندي حساب', 'I have an account') : t('حساب جديد', 'New account'))),
                  if (repo.isDemo) Padding(padding: const EdgeInsets.only(top: 8), child: Text(t('نسخة تجريبية: أي بيانات هتدخلك والبيانات مش بتتحفظ', 'Demo mode: any details work, nothing is saved'), textAlign: TextAlign.center, style: TextStyle(color: cs.onSurfaceVariant, fontSize: 12))),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------- Feed ----------------
class FeedScreen extends StatefulWidget {
  const FeedScreen({super.key});
  @override
  State<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends State<FeedScreen> {
  int key = 0;
  String filter = 'all'; // all | saved
  @override
  Widget build(BuildContext context) {
    final t = settings.t;
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 8, 0),
        child: Row(children: [
          Text('سند', style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w900, color: Theme.of(context).colorScheme.primary)),
          const Spacer(),
          IconButton(onPressed: () => setState(() => key++), icon: const Icon(Icons.refresh)),
          IconButton(onPressed: () => openSettings(context), icon: const Icon(Icons.settings_outlined)),
        ]),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: Row(children: [
          for (final f in [('all', t('الكل', 'All')), ('saved', t('المحفوظ', 'Saved'))])
            Padding(padding: const EdgeInsetsDirectional.only(end: 8), child: ChoiceChip(label: Text(f.$2), selected: filter == f.$1, onSelected: (_) => setState(() => filter = f.$1))),
        ]),
      ),
      Expanded(
        child: Loader<(List<Post>, List<Story>)>(
          key: ValueKey('$key$filter'),
          load: () async => (await repo.posts(), await repo.stories()),
          builder: (ctx, d, reload) {
            final posts = filter == 'saved' ? d.$1.where((p) => p.bookmarked).toList() : d.$1;
            return RefreshIndicator(
              onRefresh: reload,
              child: ListView(padding: EdgeInsets.fromLTRB(12, 8, 12, 24), children: [
                StoriesRow(stories: d.$2, onChanged: reload),
                if (posts.isEmpty) Padding(padding: const EdgeInsets.all(40), child: Center(child: Text(filter == 'saved' ? t('مفيش منشورات محفوظة', 'No saved posts') : t('مفيش منشورات لسه', 'No posts yet')))),
                for (final p in posts) PostCard(post: p, onChanged: reload),
              ]),
            );
          },
        ),
      ),
    ]);
  }
}

class StoriesRow extends StatelessWidget {
  final List<Story> stories;
  final Future<void> Function() onChanged;
  const StoriesRow({super.key, required this.stories, required this.onChanged});
  @override
  Widget build(BuildContext context) {
    final byUser = <String, List<Story>>{};
    for (final s in stories) {
      byUser.putIfAbsent(s.user.id, () => []).add(s);
    }
    return SizedBox(
      height: 92,
      child: ListView(scrollDirection: Axis.horizontal, children: [
        _item(context, null, settings.t('حالتك', 'Your story'), () async {
          await Navigator.push(context, MaterialPageRoute(builder: (_) => const ComposeScreen(story: true, standalone: true)));
          onChanged();
        }),
        for (final e in byUser.entries) _item(context, e.value.first.user, e.value.first.user.name, () => Navigator.push(context, MaterialPageRoute(builder: (_) => StoryViewer(stories: e.value)))),
      ]),
    );
  }

  Widget _item(BuildContext c, AppUser? u, String label, VoidCallback tap) => GestureDetector(
        onTap: tap,
        child: Container(
          width: 72,
          margin: const EdgeInsetsDirectional.only(end: 8),
          child: Column(children: [
            u == null
                ? Container(width: 58, height: 58, decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Theme.of(c).colorScheme.outlineVariant, width: 2)), child: Icon(Icons.add, color: Theme.of(c).colorScheme.primary))
                : Avatar(u, size: 52, ring: true),
            const SizedBox(height: 5),
            Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11)),
          ]),
        ),
      );
}

class StoryViewer extends StatefulWidget {
  final List<Story> stories;
  const StoryViewer({super.key, required this.stories});
  @override
  State<StoryViewer> createState() => _StoryViewerState();
}

class _StoryViewerState extends State<StoryViewer> with SingleTickerProviderStateMixin {
  int i = 0;
  late final AnimationController ctl = AnimationController(vsync: this, duration: const Duration(seconds: 5))
    ..addStatusListener((s) {
      if (s == AnimationStatus.completed) next();
    })
    ..forward();
  void next() {
    if (i < widget.stories.length - 1) {
      setState(() => i++);
      ctl.forward(from: 0);
    } else {
      Navigator.pop(context);
    }
  }

  @override
  void dispose() {
    ctl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.stories[i];
    return Scaffold(
      backgroundColor: Colors.black,
      body: GestureDetector(
        onTap: next,
        child: Stack(fit: StackFit.expand, children: [
          if (s.imageBytes != null) Image.memory(s.imageBytes!, fit: BoxFit.contain) else if (s.imageUrl != null) Image.network(s.imageUrl!, fit: BoxFit.contain) else Container(decoration: BoxDecoration(gradient: LinearGradient(colors: [Theme.of(context).colorScheme.primary, const Color(0xFFEC4899)])), alignment: Alignment.center, padding: const EdgeInsets.all(30), child: Text(s.body, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w800))),
          SafeArea(
            child: Column(children: [
              Padding(padding: const EdgeInsets.all(10), child: AnimatedBuilder(animation: ctl, builder: (_, __) => LinearProgressIndicator(value: ctl.value, minHeight: 3, backgroundColor: Colors.white24, color: Colors.white))),
              ListTile(leading: Avatar(s.user, size: 36), title: Text(s.user.name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)), subtitle: Text(ago(s.at), style: const TextStyle(color: Colors.white70)), trailing: IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close, color: Colors.white))),
            ]),
          ),
        ]),
      ),
    );
  }
}

class PostCard extends StatefulWidget {
  final Post post;
  final Future<void> Function() onChanged;
  const PostCard({super.key, required this.post, required this.onChanged});
  @override
  State<PostCard> createState() => _PostCardState();
}

class _PostCardState extends State<PostCard> {
  bool open = false;
  final ctl = TextEditingController();
  Post get p => widget.post;
  Future<void> act(Future<void> Function() f) async {
    try {
      await f();
      await widget.onChanged();
    } catch (_) {
      if (mounted) toast(context, settings.t('مفيش اتصال، جرب تاني', 'No connection, try again'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final liked = p.likes.contains(repo.me!.id);
    final mine = p.user.id == repo.me!.id;
    return Card(
      margin: EdgeInsets.only(bottom: settings.compact ? 8 : 14),
      child: Padding(
        padding: EdgeInsets.all(settings.compact ? 10 : 14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Avatar(p.user),
            const SizedBox(width: 10),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(p.user.name, style: const TextStyle(fontWeight: FontWeight.w800)), Text(ago(p.at), style: TextStyle(color: cs.onSurfaceVariant, fontSize: 12))])),
            PopupMenuButton<String>(
              onSelected: (v) {
                if (v == 'copy') {
                  Clipboard.setData(ClipboardData(text: p.body));
                  toast(context, settings.t('اتنسخ', 'Copied'));
                }
                if (v == 'del') act(() => repo.deletePost(p.id));
              },
              itemBuilder: (_) => [
                PopupMenuItem(value: 'copy', child: Text(settings.t('نسخ النص', 'Copy text'))),
                if (mine) PopupMenuItem(value: 'del', child: Text(settings.t('حذف', 'Delete'))),
              ],
            ),
          ]),
          if (p.body.isNotEmpty) Padding(padding: const EdgeInsets.symmetric(vertical: 10), child: Text(p.body, style: const TextStyle(fontSize: 15.5, height: 1.5))),
          if (p.imageBytes != null) ClipRRect(borderRadius: BorderRadius.circular(14), child: Image.memory(p.imageBytes!, fit: BoxFit.cover, width: double.infinity, height: 260)),
          if (p.imageUrl != null && !settings.dataSaver) ClipRRect(borderRadius: BorderRadius.circular(14), child: Image.network(p.imageUrl!, fit: BoxFit.cover, width: double.infinity, height: 260, errorBuilder: (_, __, ___) => Container(height: 120, color: cs.surfaceContainerHighest, child: const Icon(Icons.broken_image)))),
          if (p.imageUrl != null && settings.dataSaver) Container(height: 60, alignment: Alignment.center, decoration: BoxDecoration(color: cs.surfaceContainerHighest, borderRadius: BorderRadius.circular(12)), child: Text(settings.t('صورة (موفر البيانات شغال)', 'Image (data saver on)'))),
          const SizedBox(height: 6),
          Row(children: [
            TextButton.icon(onPressed: () => act(() => repo.toggleLike(p)), icon: Icon(liked ? Icons.favorite : Icons.favorite_border, color: liked ? const Color(0xFFEC4899) : cs.onSurfaceVariant), label: Text('${p.likes.length}')),
            TextButton.icon(onPressed: () => setState(() => open = !open), icon: Icon(Icons.mode_comment_outlined, color: cs.onSurfaceVariant), label: Text('${p.comments.length}')),
            const Spacer(),
            IconButton(onPressed: () => act(() => repo.toggleBookmark(p)), icon: Icon(p.bookmarked ? Icons.bookmark : Icons.bookmark_border, color: p.bookmarked ? cs.primary : cs.onSurfaceVariant)),
          ]),
          if (open) ...[
            for (final c in p.comments) Padding(padding: const EdgeInsets.only(bottom: 6), child: Text.rich(TextSpan(children: [TextSpan(text: '${c.user.name}  ', style: const TextStyle(fontWeight: FontWeight.w800)), TextSpan(text: c.body)]))),
            Row(children: [
              Expanded(child: TextField(controller: ctl, decoration: InputDecoration(hintText: settings.t('اكتب تعليق', 'Write a comment')))),
              IconButton.filled(onPressed: () { final v = ctl.text.trim(); if (v.isNotEmpty) { ctl.clear(); act(() => repo.addComment(p, v)); } }, icon: const Icon(Icons.send)),
            ]),
          ],
        ]),
      ),
    );
  }
}

// ---------------- Compose ----------------
class ComposeScreen extends StatefulWidget {
  final bool story;
  final bool standalone;
  const ComposeScreen({super.key, this.story = false, this.standalone = false});
  @override
  State<ComposeScreen> createState() => _ComposeScreenState();
}

class _ComposeScreenState extends State<ComposeScreen> {
  final ctl = TextEditingController();
  Uint8List? img;
  late bool story = widget.story;
  bool busy = false;
  Future<void> pick(ImageSource s) async {
    // maxWidth + imageQuality compress the photo before it is uploaded.
    final x = await ImagePicker().pickImage(source: s, maxWidth: 1280, imageQuality: 70);
    if (x != null) {
      final b = await x.readAsBytes();
      setState(() => img = b);
    }
  }

  Future<void> publish() async {
    if (ctl.text.trim().isEmpty && img == null) return toast(context, settings.t('اكتب حاجة أو اختار صورة', 'Write something or pick a photo'));
    setState(() => busy = true);
    try {
      story ? await repo.addStory(ctl.text.trim(), img) : await repo.addPost(ctl.text.trim(), img);
      ctl.clear();
      img = null;
      if (mounted) {
        toast(context, story ? settings.t('اتنشرت الحالة (24 ساعة)', 'Story posted (24h)') : settings.t('اتنشر المنشور', 'Posted'));
        if (widget.standalone) Navigator.pop(context);
      }
    } catch (_) {
      if (mounted) toast(context, settings.t('النشر محتاج نت، جرب لما الاتصال يرجع', 'Posting needs internet, try again online'));
    }
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final t = settings.t;
    return Scaffold(
      appBar: AppBar(title: Text(story ? t('حالة جديدة', 'New story') : t('منشور جديد', 'New post'), style: const TextStyle(fontWeight: FontWeight.w800)), automaticallyImplyLeading: widget.standalone),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        SegmentedButton<bool>(segments: [ButtonSegment(value: false, label: Text(t('منشور', 'Post')), icon: const Icon(Icons.article_outlined)), ButtonSegment(value: true, label: Text(t('حالة 24 ساعة', 'Story 24h')), icon: const Icon(Icons.timelapse))], selected: {story}, onSelectionChanged: (v) => setState(() => story = v.first)),
        const SizedBox(height: 14),
        TextField(controller: ctl, minLines: 5, maxLines: 9, decoration: InputDecoration(hintText: story ? t('اكتب حالتك', 'Write your story') : t('بتفكر في إيه؟', "What's on your mind?"))),
        const SizedBox(height: 12),
        if (img != null) Stack(children: [ClipRRect(borderRadius: BorderRadius.circular(16), child: Image.memory(img!, height: 220, width: double.infinity, fit: BoxFit.cover)), Positioned(top: 6, right: 6, child: IconButton.filledTonal(onPressed: () => setState(() => img = null), icon: const Icon(Icons.close)))]),
        Row(children: [
          OutlinedButton.icon(onPressed: () => pick(ImageSource.gallery), icon: const Icon(Icons.photo_outlined), label: Text(t('معرض', 'Gallery'))),
          const SizedBox(width: 8),
          OutlinedButton.icon(onPressed: () => pick(ImageSource.camera), icon: const Icon(Icons.photo_camera_outlined), label: Text(t('كاميرا', 'Camera'))),
        ]),
        const SizedBox(height: 18),
        FilledButton(onPressed: busy ? null : publish, child: busy ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4)) : Text(t('نشر', 'Publish'))),
      ]),
    );
  }
}

// ---------------- Chats ----------------
class ChatsScreen extends StatefulWidget {
  const ChatsScreen({super.key});
  @override
  State<ChatsScreen> createState() => _ChatsScreenState();
}

class _ChatsScreenState extends State<ChatsScreen> {
  int key = 0;
  String q = '';
  @override
  Widget build(BuildContext context) {
    final t = settings.t;
    final me = repo.me!.id;
    return Column(children: [
      Padding(padding: const EdgeInsets.fromLTRB(16, 8, 16, 4), child: Row(children: [Text(t('الشات', 'Chats'), style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w900)), const Spacer(), IconButton(onPressed: () => setState(() => key++), icon: const Icon(Icons.refresh))])),
      Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 8), child: TextField(onChanged: (v) => setState(() => q = v), decoration: InputDecoration(hintText: t('ابحث عن شخص', 'Search people'), prefixIcon: const Icon(Icons.search)))),
      Expanded(
        child: Loader<(List<AppUser>, List<Msg>)>(
          key: ValueKey(key),
          load: () async => (await repo.users(), await repo.lastMessages()),
          builder: (ctx, d, reload) {
            final users = d.$1.where((u) => u.name.toLowerCase().contains(q.toLowerCase())).toList();
            if (users.isEmpty) return Center(child: Text(t('مفيش نتائج', 'No results')));
            return RefreshIndicator(
              onRefresh: reload,
              child: ListView(children: [
                for (final u in users)
                  Builder(builder: (_) {
                    final l = d.$2.where((m) => m.from == u.id || m.to == u.id).firstOrNull;
                    final unread = d.$2.where((m) => m.from == u.id && m.readAt == null).length;
                    return ListTile(
                      leading: Avatar(u, size: 48),
                      title: Text(u.name, style: const TextStyle(fontWeight: FontWeight.w800)),
                      subtitle: Text(l == null ? t('ابدأ محادثة', 'Say hi') : (l.from == me ? '${t('انت', 'You')}: ' : '') + l.body, maxLines: 1, overflow: TextOverflow.ellipsis),
                      trailing: unread > 0 ? CircleAvatar(radius: 11, child: Text('$unread', style: const TextStyle(fontSize: 11))) : (l == null ? null : Text(ago(l.at), style: const TextStyle(fontSize: 11))),
                      onTap: () async {
                        await Navigator.push(context, MaterialPageRoute(builder: (_) => ChatRoom(peer: u)));
                        reload();
                      },
                    );
                  }),
              ]),
            );
          },
        ),
      ),
    ]);
  }
}

class ChatRoom extends StatefulWidget {
  final AppUser peer;
  const ChatRoom({super.key, required this.peer});
  @override
  State<ChatRoom> createState() => _ChatRoomState();
}

class _ChatRoomState extends State<ChatRoom> {
  List<Msg> msgs = [];
  final ctl = TextEditingController();
  final scroll = ScrollController();
  final List<(String, int?)> outbox = [];
  bool offline = false;
  int? replyTo;
  Timer? timer;
  static const emojis = ['❤️', '😂', '😮', '😢', '👍', '🔥'];

  @override
  void initState() {
    super.initState();
    refresh();
    timer = Timer.periodic(const Duration(seconds: 3), (_) => refresh());
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  Future<void> refresh() async {
    try {
      if (settings.readReceipts) await repo.markRead(widget.peer.id);
      final m = await repo.messages(widget.peer.id);
      if (outbox.isNotEmpty) await flush();
      if (!mounted) return;
      final atEnd = !scroll.hasClients || scroll.position.pixels >= scroll.position.maxScrollExtent - 80;
      setState(() { msgs = m; offline = false; });
      if (atEnd) WidgetsBinding.instance.addPostFrameCallback((_) { if (scroll.hasClients) scroll.jumpTo(scroll.position.maxScrollExtent); });
    } catch (_) {
      if (mounted) setState(() => offline = true);
    }
  }

  Future<void> flush() async {
    final list = List.of(outbox);
    outbox.clear();
    for (final o in list) {
      try {
        await repo.send(widget.peer.id, o.$1, o.$2);
      } catch (_) {
        outbox.add(o);
      }
    }
  }

  Future<void> send() async {
    final v = ctl.text.trim();
    if (v.isEmpty) return;
    ctl.clear();
    final r = replyTo;
    setState(() => replyTo = null);
    try {
      await repo.send(widget.peer.id, v, r);
    } catch (_) {
      outbox.add((v, r));
      if (mounted) setState(() => offline = true);
    }
    refresh();
  }

  void menu(Msg m) {
    showModalBottomSheet(
      context: context,
      builder: (_) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Padding(padding: const EdgeInsets.all(14), child: Wrap(spacing: 8, children: [for (final e in emojis) InkWell(onTap: () async { Navigator.pop(context); await repo.react(m, e); refresh(); }, child: Padding(padding: const EdgeInsets.all(6), child: Text(e, style: const TextStyle(fontSize: 28))))])),
          ListTile(leading: const Icon(Icons.reply), title: Text(settings.t('رد', 'Reply')), onTap: () { Navigator.pop(context); setState(() => replyTo = m.id); }),
          ListTile(leading: const Icon(Icons.copy), title: Text(settings.t('نسخ', 'Copy')), onTap: () { Clipboard.setData(ClipboardData(text: m.body)); Navigator.pop(context); }),
        ]),
      ),
    );
  }

  Widget tick(Msg m) {
    if (m.from != repo.me!.id) return const SizedBox.shrink();
    if (m.readAt != null && settings.readReceipts) return const Icon(Icons.done_all, size: 15, color: Color(0xFF7DD3FC));
    return const Icon(Icons.done, size: 15, color: Colors.white70);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final me = repo.me!.id;
    final byId = {for (final m in msgs) m.id: m};
    final rp = replyTo == null ? null : byId[replyTo];
    return Scaffold(
      appBar: AppBar(title: Row(children: [Avatar(widget.peer, size: 34), const SizedBox(width: 10), Text(widget.peer.name, style: const TextStyle(fontWeight: FontWeight.w800))])),
      body: Column(children: [
        if (offline) OfflineBar(onRetry: refresh),
        Expanded(
          child: ListView(controller: scroll, padding: const EdgeInsets.fromLTRB(12, 8, 12, 8), children: [
            if (msgs.isEmpty && outbox.isEmpty) Padding(padding: const EdgeInsets.all(40), child: Center(child: Text(settings.t('قول مرحبا 👋', 'Say hi 👋')))),
            for (final m in msgs)
              Align(
                alignment: m.from == me ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
                child: GestureDetector(
                  onLongPress: () => menu(m),
                  onDoubleTap: () async { await repo.react(m, '❤️'); refresh(); },
                  child: Container(
                    constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * .78),
                    margin: EdgeInsets.only(bottom: m.reactions.isEmpty ? 6 : 16),
                    child: Stack(clipBehavior: Clip.none, children: [
                      Container(
                        padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
                        decoration: BoxDecoration(color: m.from == me ? cs.primary : cs.surfaceContainerHigh, borderRadius: BorderRadius.circular(18)),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                          if (m.replyTo != null && byId[m.replyTo] != null) Container(margin: const EdgeInsets.only(bottom: 4), padding: const EdgeInsetsDirectional.only(start: 8), decoration: BoxDecoration(border: BorderDirectional(start: BorderSide(color: const Color(0xFFEC4899), width: 3))), child: Text(byId[m.replyTo]!.body, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: m.from == me ? cs.onPrimary.withValues(alpha: .8) : cs.onSurfaceVariant))),
                          Text(m.body, style: TextStyle(fontSize: 15.5, height: 1.4, color: m.from == me ? cs.onPrimary : cs.onSurface)),
                          const SizedBox(height: 2),
                          Row(mainAxisSize: MainAxisSize.min, children: [Text(hm(m.at), style: TextStyle(fontSize: 10, color: m.from == me ? cs.onPrimary.withValues(alpha: .7) : cs.onSurfaceVariant)), const SizedBox(width: 4), tick(m)]),
                        ]),
                      ),
                      if (m.reactions.isNotEmpty) PositionedDirectional(bottom: -12, end: 8, child: Container(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1), decoration: BoxDecoration(color: cs.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: cs.outlineVariant)), child: Text(m.reactions.values.toSet().join() + (m.reactions.length > 1 ? ' ${m.reactions.length}' : ''), style: const TextStyle(fontSize: 13)))),
                    ]),
                  ),
                ),
              ),
            for (final o in outbox)
              Align(alignment: AlignmentDirectional.centerEnd, child: Container(margin: const EdgeInsets.only(bottom: 6), padding: const EdgeInsets.fromLTRB(12, 8, 12, 6), decoration: BoxDecoration(color: cs.primary.withValues(alpha: .5), borderRadius: BorderRadius.circular(18)), child: Row(mainAxisSize: MainAxisSize.min, children: [Text(o.$1, style: TextStyle(color: cs.onPrimary)), const SizedBox(width: 6), Icon(Icons.schedule, size: 14, color: cs.onPrimary)]))),
          ]),
        ),
        if (rp != null) Container(color: cs.surfaceContainerHigh, padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6), child: Row(children: [const Icon(Icons.reply, size: 18), const SizedBox(width: 8), Expanded(child: Text(rp.body, maxLines: 1, overflow: TextOverflow.ellipsis)), IconButton(onPressed: () => setState(() => replyTo = null), icon: const Icon(Icons.close, size: 18))])),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 6, 10, 8),
            child: Row(children: [
              Expanded(child: TextField(controller: ctl, onSubmitted: (_) => send(), decoration: InputDecoration(hintText: settings.t('اكتب رسالة', 'Message')))),
              const SizedBox(width: 8),
              IconButton.filled(onPressed: send, icon: const Icon(Icons.send_rounded)),
            ]),
          ),
        ),
      ]),
    );
  }
}

// ---------------- Profile ----------------
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  int key = 0;
  @override
  Widget build(BuildContext context) {
    final t = settings.t;
    final me = repo.me!;
    final cs = Theme.of(context).colorScheme;
    return Loader<List<Post>>(
      key: ValueKey(key),
      load: () async => (await repo.posts()).where((p) => p.user.id == me.id).toList(),
      builder: (ctx, mine, reload) => ListView(padding: const EdgeInsets.all(16), children: [
        Row(children: [const Spacer(), IconButton(onPressed: () => openSettings(context), icon: const Icon(Icons.settings_outlined))]),
        Center(child: Avatar(me, size: 96, ring: true)),
        const SizedBox(height: 12),
        Center(child: Text(me.name, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w900))),
        if (me.bio.isNotEmpty) Center(child: Padding(padding: const EdgeInsets.only(top: 4), child: Text(me.bio, style: TextStyle(color: cs.onSurfaceVariant)))),
        const SizedBox(height: 14),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          _stat('${mine.length}', t('منشور', 'Posts')),
          _stat('${mine.fold<int>(0, (a, p) => a + p.likes.length)}', t('إعجاب', 'Likes')),
          _stat('${mine.fold<int>(0, (a, p) => a + p.comments.length)}', t('تعليق', 'Comments')),
        ]),
        const SizedBox(height: 14),
        FilledButton.tonalIcon(onPressed: () => editProfile(context), icon: const Icon(Icons.edit_outlined), label: Text(t('تعديل الحساب', 'Edit profile'))),
        const SizedBox(height: 14),
        for (final p in mine) PostCard(post: p, onChanged: () async => setState(() => key++)),
      ]),
    );
  }

  Widget _stat(String n, String l) => Padding(padding: const EdgeInsets.symmetric(horizontal: 18), child: Column(children: [Text(n, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)), Text(l, style: const TextStyle(fontSize: 12))]));
}

Future<void> editProfile(BuildContext context) async {
  final me = repo.me!;
  final n = TextEditingController(text: me.name), b = TextEditingController(text: me.bio);
  await showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    builder: (ctx) => Padding(
      padding: EdgeInsets.fromLTRB(18, 18, 18, MediaQuery.of(ctx).viewInsets.bottom + 18),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: n, decoration: InputDecoration(hintText: settings.t('الاسم', 'Name'))),
        const SizedBox(height: 10),
        TextField(controller: b, maxLines: 3, decoration: InputDecoration(hintText: settings.t('نبذة عنك', 'Bio'))),
        const SizedBox(height: 14),
        SizedBox(width: double.infinity, child: FilledButton(onPressed: () async { await repo.updateProfile(n.text.trim().isEmpty ? me.name : n.text.trim(), b.text.trim()); if (ctx.mounted) Navigator.pop(ctx); }, child: Text(settings.t('حفظ', 'Save')))),
      ]),
    ),
  );
}
