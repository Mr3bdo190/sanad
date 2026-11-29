import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

class AppUser {
  final String id;
  final String name;
  final String bio;
  const AppUser(this.id, this.name, [this.bio = '']);
}

class Comment {
  final AppUser user;
  final String body;
  final DateTime at;
  Comment(this.user, this.body, this.at);
}

class Post {
  final int id;
  final AppUser user;
  final String body;
  final String? imageUrl;
  final Uint8List? imageBytes;
  final Set<String> likes;
  final List<Comment> comments;
  final DateTime at;
  bool bookmarked;
  Post(this.id, this.user, this.body, this.at,
      {this.imageUrl, this.imageBytes, Set<String>? likes, List<Comment>? comments, this.bookmarked = false})
      : likes = likes ?? {},
        comments = comments ?? [];
}

class Story {
  final int id;
  final AppUser user;
  final String body;
  final String? imageUrl;
  final Uint8List? imageBytes;
  final DateTime at;
  Story(this.id, this.user, this.body, this.at, {this.imageUrl, this.imageBytes});
}

class Msg {
  final int id;
  final String from;
  final String to;
  final String body;
  final int? replyTo;
  DateTime? readAt;
  final DateTime at;
  final Map<String, String> reactions;
  final bool pending;
  Msg(this.id, this.from, this.to, this.body, this.at,
      {this.replyTo, this.readAt, Map<String, String>? reactions, this.pending = false})
      : reactions = reactions ?? {};
}

abstract class Repo extends ChangeNotifier {
  AppUser? me;
  bool get isDemo;
  Future<void> init();
  Future<void> signIn(String email, String pass);
  Future<void> signUp(String email, String pass, String name);
  Future<void> signOut();
  Future<void> updateProfile(String name, String bio);
  Future<List<AppUser>> users();
  Future<List<Post>> posts();
  Future<void> addPost(String body, Uint8List? img);
  Future<void> deletePost(int id);
  Future<void> toggleLike(Post p);
  Future<void> addComment(Post p, String body);
  Future<void> toggleBookmark(Post p);
  Future<List<Story>> stories();
  Future<void> addStory(String body, Uint8List? img);
  Future<List<Msg>> messages(String peer);
  Future<List<Msg>> lastMessages();
  Future<void> send(String peer, String body, int? replyTo);
  Future<void> markRead(String peer);
  Future<void> react(Msg m, String emoji);
}

/// In-memory demo backend. Used until Supabase keys are set.
class DemoRepo extends Repo {
  final _u = const [AppUser('a', 'منى', 'مصممة'), AppUser('b', 'كريم', 'مبرمج'), AppUser('c', 'ليلى', 'مصورة'), AppUser('d', 'يوسف', 'رياضي')];
  late final List<Post> _posts;
  late final List<Story> _stories;
  late final List<Msg> _msgs;
  int _n = 100;
  @override
  bool get isDemo => true;
  DateTime _ago(int m) => DateTime.now().subtract(Duration(minutes: m));
  @override
  Future<void> init() async {
    _posts = [
      Post(1, _u[0], 'صباح الخير يا جماعة ☀️ أول يوم في سند!', _ago(25), likes: {'b', 'c'}, comments: [Comment(_u[1], 'مبروك! شكله جامد', _ago(20))]),
      Post(2, _u[1], 'التصميم حلو جدا وسريع، تجربة محترمة.', _ago(180), likes: {'a'}),
      Post(3, _u[2], 'لقطة النهارده 📸', _ago(600)),
    ];
    _stories = [for (var i = 0; i < 4; i++) Story(i, _u[i], ['قهوة ☕', 'في الجيم 💪', 'يوم هادي', 'مبروك!'][i], _ago(60 + i * 30))];
    _msgs = [
      Msg(1, 'a', 'me', 'إزيك؟ شفت التطبيق الجديد؟', _ago(30), readAt: _ago(29)),
      Msg(2, 'me', 'a', 'أيوه شكله جامد جدا', _ago(28), readAt: _ago(27), reactions: {'a': '❤️'}),
      Msg(3, 'a', 'me', 'هنجربه بكرة مع الشباب 🔥', _ago(26), readAt: _ago(25), replyTo: 2),
      Msg(4, 'me', 'a', 'تمام، هبعتلك اللينك', _ago(5), readAt: _ago(4)),
      Msg(5, 'me', 'a', 'ولو في أي ملاحظة قولي', _ago(1)),
      Msg(6, 'b', 'me', 'سند شكله هيبقى حلو', _ago(90), readAt: _ago(80)),
    ];
  }

  @override
  Future<void> signIn(String email, String pass) async {
    me = AppUser('me', email.split('@').first.isEmpty ? 'أنا' : email.split('@').first);
    notifyListeners();
  }

  @override
  Future<void> signUp(String email, String pass, String name) async {
    me = AppUser('me', name.isEmpty ? 'أنا' : name);
    notifyListeners();
  }

  @override
  Future<void> signOut() async {
    me = null;
    notifyListeners();
  }

  @override
  Future<void> updateProfile(String name, String bio) async {
    me = AppUser('me', name, bio);
    notifyListeners();
  }

  AppUser _user(String id) => id == 'me' ? me! : _u.firstWhere((x) => x.id == id);
  @override
  Future<List<AppUser>> users() async => _u;
  @override
  Future<List<Post>> posts() async => List.of(_posts);
  @override
  Future<void> addPost(String body, Uint8List? img) async => _posts.insert(0, Post(++_n, me!, body, DateTime.now(), imageBytes: img));
  @override
  Future<void> deletePost(int id) async => _posts.removeWhere((p) => p.id == id);
  @override
  Future<void> toggleLike(Post p) async => p.likes.contains('me') ? p.likes.remove('me') : p.likes.add('me');
  @override
  Future<void> addComment(Post p, String body) async => p.comments.add(Comment(me!, body, DateTime.now()));
  @override
  Future<void> toggleBookmark(Post p) async => p.bookmarked = !p.bookmarked;
  @override
  Future<List<Story>> stories() async => List.of(_stories);
  @override
  Future<void> addStory(String body, Uint8List? img) async => _stories.add(Story(++_n, me!, body, DateTime.now(), imageBytes: img));
  @override
  Future<List<Msg>> messages(String peer) async => _msgs.where((m) => m.from == peer || m.to == peer).toList();
  @override
  Future<List<Msg>> lastMessages() async => _msgs.reversed.toList();
  @override
  Future<void> send(String peer, String body, int? replyTo) async => _msgs.add(Msg(++_n, 'me', peer, body, DateTime.now(), replyTo: replyTo));
  @override
  Future<void> markRead(String peer) async {
    for (final m in _msgs) {
      if (m.from == peer && m.readAt == null) m.readAt = DateTime.now();
    }
  }

  @override
  Future<void> react(Msg m, String emoji) async {
    if (m.reactions['me'] == emoji) {
      m.reactions.remove('me');
    } else {
      m.reactions['me'] = emoji;
    }
  }
  // ignore: unused_element
  AppUser userOf(String id) => _user(id);
}

/// Supabase backend. Tables are created by schema.sql.
class SupabaseRepo extends Repo {
  final sb.SupabaseClient c = sb.Supabase.instance.client;
  final Map<String, AppUser> _cache = {};
  final Set<int> _marks = {};
  @override
  bool get isDemo => false;
  AppUser _p(Map? m, [String? fallbackId]) {
    if (m == null) return AppUser(fallbackId ?? '?', '؟');
    final u = AppUser('${m['id'] ?? fallbackId}', '${m['name'] ?? '؟'}', '${m['bio'] ?? ''}');
    _cache[u.id] = u;
    return u;
  }

  @override
  Future<void> init() async {
    final u = c.auth.currentUser;
    if (u != null) await _load(u);
  }

  Future<void> _load(sb.User u) async {
    var row = await c.from('profiles').select().eq('id', u.id).maybeSingle();
    row ??= await c.from('profiles').insert({'id': u.id, 'name': (u.userMetadata?['name'] ?? u.email?.split('@').first ?? 'user')}).select().single();
    me = _p(row);
    final b = await c.from('bookmarks').select('post_id').eq('user_id', u.id);
    _marks..clear()..addAll([for (final r in b) r['post_id'] as int]);
    notifyListeners();
  }

  @override
  Future<void> signIn(String email, String pass) async {
    final r = await c.auth.signInWithPassword(email: email, password: pass);
    await _load(r.user!);
  }

  @override
  Future<void> signUp(String email, String pass, String name) async {
    final r = await c.auth.signUp(email: email, password: pass, data: {'name': name});
    if (r.session == null) throw 'اتبعتلك إيميل تأكيد، أكده وبعدين سجل دخول';
    await _load(r.user!);
  }

  @override
  Future<void> signOut() async {
    await c.auth.signOut();
    me = null;
    notifyListeners();
  }

  @override
  Future<void> updateProfile(String name, String bio) async {
    await c.from('profiles').update({'name': name, 'bio': bio}).eq('id', me!.id);
    me = AppUser(me!.id, name, bio);
    notifyListeners();
  }

  @override
  Future<List<AppUser>> users() async {
    final r = await c.from('profiles').select().neq('id', me!.id).order('name');
    return [for (final m in r) _p(m)];
  }

  @override
  Future<List<Post>> posts() async {
    final r = await c.from('posts').select('*, profiles(id,name,bio), likes(user_id), comments(id,body,created_at,profiles(id,name,bio))').order('created_at', ascending: false).limit(50);
    return [
      for (final m in r)
        Post(m['id'] as int, _p(m['profiles'] as Map?, m['user_id']), '${m['body'] ?? ''}', DateTime.parse(m['created_at']),
            imageUrl: m['image_url'] as String?,
            likes: {for (final l in m['likes'] as List) l['user_id'] as String},
            comments: [for (final k in m['comments'] as List) Comment(_p(k['profiles'] as Map?), '${k['body']}', DateTime.parse(k['created_at']))],
            bookmarked: _marks.contains(m['id']))
    ];
  }

  Future<String?> _up(Uint8List? img) async {
    if (img == null) return null;
    final path = '${me!.id}/${DateTime.now().microsecondsSinceEpoch}.jpg';
    await c.storage.from('media').uploadBinary(path, img, fileOptions: const sb.FileOptions(contentType: 'image/jpeg'));
    return c.storage.from('media').getPublicUrl(path);
  }

  @override
  Future<void> addPost(String body, Uint8List? img) async => c.from('posts').insert({'body': body, 'image_url': await _up(img)});
  @override
  Future<void> deletePost(int id) async => c.from('posts').delete().eq('id', id);
  @override
  Future<void> toggleLike(Post p) async {
    if (p.likes.contains(me!.id)) {
      await c.from('likes').delete().match({'post_id': p.id, 'user_id': me!.id});
    } else {
      await c.from('likes').insert({'post_id': p.id});
    }
  }

  @override
  Future<void> addComment(Post p, String body) async => c.from('comments').insert({'post_id': p.id, 'body': body});
  @override
  Future<void> toggleBookmark(Post p) async {
    if (_marks.remove(p.id)) {
      await c.from('bookmarks').delete().match({'post_id': p.id, 'user_id': me!.id});
    } else {
      _marks.add(p.id);
      await c.from('bookmarks').insert({'post_id': p.id});
    }
  }

  @override
  Future<List<Story>> stories() async {
    final r = await c.from('stories').select('*, profiles(id,name,bio)').gt('expires_at', DateTime.now().toUtc().toIso8601String()).order('created_at');
    return [for (final m in r) Story(m['id'] as int, _p(m['profiles'] as Map?, m['user_id']), '${m['body'] ?? ''}', DateTime.parse(m['created_at']), imageUrl: m['image_url'] as String?)];
  }

  @override
  Future<void> addStory(String body, Uint8List? img) async => c.from('stories').insert({'body': body, 'image_url': await _up(img)});
  Msg _m(Map m) => Msg(m['id'] as int, m['sender_id'], m['recipient_id'], '${m['body']}', DateTime.parse(m['created_at']),
      replyTo: m['reply_to'] as int?,
      readAt: m['read_at'] == null ? null : DateTime.parse(m['read_at']),
      reactions: {for (final r in (m['reactions'] as List? ?? [])) r['user_id'] as String: r['emoji'] as String});
  @override
  Future<List<Msg>> messages(String peer) async {
    final r = await c.from('messages').select('*, reactions(user_id,emoji)').or('and(sender_id.eq.${me!.id},recipient_id.eq.$peer),and(sender_id.eq.$peer,recipient_id.eq.${me!.id})').order('created_at').limit(300);
    return [for (final m in r) _m(m)];
  }

  @override
  Future<List<Msg>> lastMessages() async {
    final r = await c.from('messages').select().order('created_at', ascending: false).limit(150);
    return [for (final m in r) _m(m)];
  }

  @override
  Future<void> send(String peer, String body, int? replyTo) async => c.from('messages').insert({'recipient_id': peer, 'body': body, 'reply_to': replyTo});
  @override
  Future<void> markRead(String peer) async => c.from('messages').update({'read_at': DateTime.now().toUtc().toIso8601String()}).eq('sender_id', peer).eq('recipient_id', me!.id).isFilter('read_at', null);
  @override
  Future<void> react(Msg m, String emoji) async {
    if (m.reactions[me!.id] == emoji) {
      await c.from('reactions').delete().match({'message_id': m.id, 'user_id': me!.id});
    } else {
      await c.from('reactions').upsert({'message_id': m.id, 'user_id': me!.id, 'emoji': emoji});
    }
  }
}
