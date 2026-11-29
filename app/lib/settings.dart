import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// All user settings, saved on the device.
class Settings extends ChangeNotifier {
  late SharedPreferences _p;
  String theme = 'system'; // system | light | dark
  int accent = 0;
  double textScale = 1.0;
  String lang = 'ar';
  bool compact = false;
  bool dataSaver = false;
  bool notifMessages = true, notifLikes = true, notifComments = true, notifStories = false, notifSound = true, notifPreview = true;
  bool readReceipts = true, showOnline = true, privateAccount = false, allowDm = true, hideLastSeen = false;
  bool appLock = false, biometric = false;

  static const accents = [0xFF7C3AED, 0xFFEC4899, 0xFF2563EB, 0xFF059669, 0xFFF59E0B, 0xFFEF4444];

  Future<void> load() async {
    _p = await SharedPreferences.getInstance();
    theme = _p.getString('theme') ?? theme;
    accent = _p.getInt('accent') ?? accent;
    textScale = _p.getDouble('textScale') ?? textScale;
    lang = _p.getString('lang') ?? lang;
    compact = _p.getBool('compact') ?? compact;
    dataSaver = _p.getBool('dataSaver') ?? dataSaver;
    notifMessages = _p.getBool('nMsg') ?? notifMessages;
    notifLikes = _p.getBool('nLike') ?? notifLikes;
    notifComments = _p.getBool('nCom') ?? notifComments;
    notifStories = _p.getBool('nSt') ?? notifStories;
    notifSound = _p.getBool('nSound') ?? notifSound;
    notifPreview = _p.getBool('nPrev') ?? notifPreview;
    readReceipts = _p.getBool('rr') ?? readReceipts;
    showOnline = _p.getBool('online') ?? showOnline;
    privateAccount = _p.getBool('priv') ?? privateAccount;
    allowDm = _p.getBool('dm') ?? allowDm;
    hideLastSeen = _p.getBool('seen') ?? hideLastSeen;
    appLock = _p.getBool('lock') ?? appLock;
    biometric = _p.getBool('bio') ?? biometric;
  }

  void set(String key, Object v) {
    switch (key) {
      case 'theme': theme = v as String; break;
      case 'accent': accent = v as int; break;
      case 'textScale': textScale = v as double; break;
      case 'lang': lang = v as String; break;
      case 'compact': compact = v as bool; break;
      case 'dataSaver': dataSaver = v as bool; break;
      case 'nMsg': notifMessages = v as bool; break;
      case 'nLike': notifLikes = v as bool; break;
      case 'nCom': notifComments = v as bool; break;
      case 'nSt': notifStories = v as bool; break;
      case 'nSound': notifSound = v as bool; break;
      case 'nPrev': notifPreview = v as bool; break;
      case 'rr': readReceipts = v as bool; break;
      case 'online': showOnline = v as bool; break;
      case 'priv': privateAccount = v as bool; break;
      case 'dm': allowDm = v as bool; break;
      case 'seen': hideLastSeen = v as bool; break;
      case 'lock': appLock = v as bool; break;
      case 'bio': biometric = v as bool; break;
    }
    if (v is String) _p.setString(key, v);
    if (v is int) _p.setInt(key, v);
    if (v is double) _p.setDouble(key, v);
    if (v is bool) _p.setBool(key, v);
    notifyListeners();
  }

  bool get ar => lang == 'ar';
  String t(String ar, String en) => this.ar ? ar : en;
}
