import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Words the office rewrote on the admin panel's Translations page
/// ("App words"), kept in Firestore `ui_translations/app` as
/// `{ entries: { <word key>: { en, ar } } }`. The key is the same 8-character
/// key `getText` uses. An empty text means "use the built-in one".
///
/// The last copy is kept on the phone, so the first screen already uses it and
/// it still works offline. The live record replaces it when it arrives; a
/// change shows on the next screen that is drawn.
class UiWords {
  UiWords._();

  static const collection = 'ui_translations';
  static const record = 'app';
  static const _cacheKey = '__ui_words_app__';

  static Map<String, Map<String, String>> _words = {};
  static StreamSubscription? _live;

  /// The office's text for [key] in [lang], or null to use the built-in text.
  static String? text(String key, String lang) {
    final value = _words[key]?[lang];
    return value == null || value.trim().isEmpty ? null : value;
  }

  /// Replaces the words with those in a `ui_translations/app` record.
  static void apply(Map<String, dynamic>? data) => _words = parse(data);

  /// The usable words in a record: only `en` / `ar` texts that are not blank.
  static Map<String, Map<String, String>> parse(Map<String, dynamic>? data) {
    final entries = data?['entries'];
    if (entries is! Map) return {};
    final words = <String, Map<String, String>>{};
    entries.forEach((key, value) {
      if (key is! String || value is! Map) return;
      final texts = <String, String>{};
      for (final lang in const ['en', 'ar']) {
        final text = value[lang];
        if (text is String && text.trim().isNotEmpty) texts[lang] = text;
      }
      if (texts.isNotEmpty) words[key] = texts;
    });
    return words;
  }

  /// Uses the copy kept on the phone, then follows the live record.
  /// Never throws: without the record the built-in words are used.
  static Future<void> start({FirebaseFirestore? db}) async {
    SharedPreferences? prefs;
    try {
      prefs = await SharedPreferences.getInstance();
      final cached = prefs.getString(_cacheKey);
      if (cached != null) apply(jsonDecode(cached) as Map<String, dynamic>);
    } catch (_) {
      // A broken copy is ignored; the live record replaces it.
    }
    try {
      await _live?.cancel();
      _live = (db ?? FirebaseFirestore.instance)
          .collection(collection)
          .doc(record)
          .snapshots()
          .listen(
        (snap) {
          final data = snap.data();
          apply(data);
          final words = {'entries': _words};
          prefs?.setString(_cacheKey, jsonEncode(words));
        },
        onError: (_) {},
      );
    } catch (_) {
      // Firebase not ready: built-in words only.
    }
  }
}
