import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:azyaa/backend/ui_words/ui_words.dart';
import 'package:azyaa/flutter_flow/internationalization.dart';

// '1lgpem6p' is "Cm" / "سم" in the built-in word list.
const key = '1lgpem6p';

void main() {
  tearDown(() => UiWords.apply(null));

  test('keeps only non-blank en/ar texts from the record', () {
    final words = UiWords.parse({
      'entries': {
        'a': {'en': 'Sign out', 'ar': ''},
        'b': {'en': ' ', 'ar': 'خروج'},
        'c': {'en': '', 'ar': ' '},
        'd': 'junk',
      },
    });
    expect(words, {
      'a': {'en': 'Sign out'},
      'b': {'ar': 'خروج'},
    });
    expect(UiWords.parse(null), isEmpty);
    expect(UiWords.parse({'entries': 'junk'}), isEmpty);
  });

  test('getText uses the built-in word when nothing was rewritten', () {
    expect(FFLocalizations(const Locale('en')).getText(key), 'Cm');
    expect(FFLocalizations(const Locale('ar')).getText(key), 'سم');
  });

  test('getText uses the office rewrite in each language', () {
    UiWords.apply({
      'entries': {
        key: {'en': 'cm', 'ar': 'سنتيمتر'},
      },
    });
    expect(FFLocalizations(const Locale('en')).getText(key), 'cm');
    expect(FFLocalizations(const Locale('ar')).getText(key), 'سنتيمتر');
  });

  test('an English-only rewrite keeps the built-in Arabic', () {
    UiWords.apply({
      'entries': {
        key: {'en': 'Centimetres', 'ar': ''},
      },
    });
    expect(FFLocalizations(const Locale('en')).getText(key), 'Centimetres');
    expect(FFLocalizations(const Locale('ar')).getText(key), 'سم');
  });

  test('a word with no Arabic anywhere falls back to the rewritten English', () {
    // A key that is not in the built-in list stands in for a word with no Arabic.
    UiWords.apply({
      'entries': {
        'zzzz9999': {'en': 'Hello'},
      },
    });
    expect(FFLocalizations(const Locale('ar')).getText('zzzz9999'), 'Hello');
  });

  test('start uses the copy kept on the phone and survives without Firebase',
      () async {
    SharedPreferences.setMockInitialValues({
      '__ui_words_app__': jsonEncode({
        'entries': {
          key: {'ar': 'سـم'},
        },
      }),
    });
    await UiWords.start(); // Firebase is not set up in tests: must not throw.
    expect(FFLocalizations(const Locale('ar')).getText(key), 'سـم');
  });

  test('a broken copy on the phone is ignored', () async {
    SharedPreferences.setMockInitialValues({'__ui_words_app__': '{not json'});
    await UiWords.start();
    expect(FFLocalizations(const Locale('ar')).getText(key), 'سم');
  });
}
