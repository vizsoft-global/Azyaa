// About a third of the app's labels have no Arabic text yet. In Arabic those
// labels were blank: buttons with nothing on them, empty field hints. A label
// with no text for the current language now shows the English text instead.
//
// Run with: flutter test test/translation_fallback_test.dart

import 'dart:ui';

import 'package:azyaa/flutter_flow/internationalization.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final en = FFLocalizations(const Locale('en'));
  final ar = FFLocalizations(const Locale('ar'));

  group('getVariableText', () {
    test('Arabic shows the Arabic text when there is some', () {
      expect(ar.getVariableText(enText: 'Share', arText: 'مشاركة'), 'مشاركة');
    });

    test('Arabic falls back to English when the Arabic is empty', () {
      expect(ar.getVariableText(enText: 'Share', arText: ''), 'Share');
    });

    test('Arabic falls back to English when the Arabic is only spaces', () {
      expect(ar.getVariableText(enText: 'Share', arText: '  \n'), 'Share');
    });

    test('Arabic falls back to English when the Arabic is missing', () {
      expect(ar.getVariableText(enText: 'Share', arText: null), 'Share');
      expect(ar.getVariableText(enText: 'Share'), 'Share');
    });

    test('Arabic text is returned exactly as written, not trimmed', () {
      expect(ar.getVariableText(enText: 'Share', arText: ' مشاركة '),
          ' مشاركة ');
    });

    test('nothing in either language is still an empty string', () {
      expect(ar.getVariableText(enText: null, arText: null), '');
      expect(ar.getVariableText(enText: '', arText: ''), '');
      expect(ar.getVariableText(), '');
    });

    test('English is unchanged', () {
      expect(en.getVariableText(enText: 'Share', arText: 'مشاركة'), 'Share');
      expect(en.getVariableText(enText: 'Share', arText: ''), 'Share');
      // English never borrows the Arabic text.
      expect(en.getVariableText(enText: '', arText: 'مشاركة'), '');
      expect(en.getVariableText(enText: null, arText: 'مشاركة'), '');
      expect(en.getVariableText(enText: ' Share ', arText: 'x'), ' Share ');
    });
  });

  group('getText, with real entries', () {
    // 't1qslyjm' has both languages; 'cv7ghf5f' has English only.
    const filled = 't1qslyjm';
    const englishOnly = 'cv7ghf5f';

    test('the two entries are what this test expects them to be', () {
      expect(kTranslationsMap[filled]!['en'], 'Search Products');
      expect(kTranslationsMap[filled]!['ar'], 'البحث عن المنتجات');
      expect(kTranslationsMap[englishOnly]!['en'], 'Email *');
      expect(kTranslationsMap[englishOnly]!['ar'], '');
    });

    test('Arabic shows the Arabic text when there is some', () {
      expect(ar.getText(filled), 'البحث عن المنتجات');
    });

    test('Arabic falls back to English when the Arabic is empty', () {
      expect(ar.getText(englishOnly), 'Email *');
    });

    test('English is unchanged', () {
      expect(en.getText(filled), 'Search Products');
      expect(en.getText(englishOnly), 'Email *');
    });

    test('an unknown key is still an empty string', () {
      expect(en.getText('no-such-key'), '');
      expect(ar.getText('no-such-key'), '');
    });
  });

  group('the whole table', () {
    test('no label that has English text is blank in Arabic', () {
      final blank = <String>[];
      kTranslationsMap.forEach((key, texts) {
        final english = texts['en'] ?? '';
        if (english.trim().isEmpty) {
          return;
        }
        final shown = ar.getText(key);
        if (shown.trim().isEmpty) {
          blank.add(key);
        }
        if ((texts['ar'] ?? '').trim().isEmpty) {
          expect(shown, english, reason: key);
        } else {
          expect(shown, texts['ar'], reason: key);
        }
      });
      expect(blank, isEmpty);
    });

    test('English shows every label exactly as written', () {
      kTranslationsMap.forEach((key, texts) {
        expect(en.getText(key), texts['en'] ?? '', reason: key);
      });
    });
  });
}
