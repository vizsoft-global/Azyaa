// Tests for tester reports 31, 36, 38, 39 and 41.
//
// A pure half for the small rules, and a source half for the wiring in the
// generated pages.
//
// Run with: flutter test test/tester_fixes_4_test.dart

import 'dart:io';

import 'package:azyaa/backend/forms/form_rules.dart';
import 'package:flutter_test/flutter_test.dart';

const String _grid =
    'lib/azyaa_group_a/home/components/product_grid/product_grid_widget.dart';
const String _body =
    'lib/azyaa_group_a/customer/zone/profile_body_add/profile_body_add_widget.dart';
const String _creator =
    'lib/azyaa_group_b/creator/creator_form/creator_form/creator_form_widget.dart';
const String _creatorModel =
    'lib/azyaa_group_b/creator/creator_form/creator_form/creator_form_model.dart';
const String _designer =
    'lib/azyaa_group_b/designer/designer_form/designer_form_widget.dart';
const String _words = 'lib/flutter_flow/internationalization.dart';

String _read(String path) => File(path).readAsStringSync();

void main() {
  group('alternative phone number (41)', () {
    test('an empty number is saved as nothing, whatever the country', () {
      expect(joinDialCode('965', ''), '');
      expect(joinDialCode(null, '  '), '');
      expect(joinDialCode(null, null), '');
    });
    test('a number with no country picked is saved without the word null', () {
      expect(joinDialCode(null, '55512345'), '55512345');
      expect(joinDialCode('965', '55512345'), '96555512345');
    });
    test('an old record holding the word null is shown as empty', () {
      expect(cleanStoredPhone('null'), '');
      expect(cleanStoredPhone('null null'), '');
      expect(cleanStoredPhone('nullnull'), '');
      expect(cleanStoredPhone('null55512345'), '55512345');
      expect(cleanStoredPhone('96555512345'), '96555512345');
      expect(cleanStoredPhone(null), '');
    });
    test('both forms use the rules', () {
      for (final path in [_creator, _designer]) {
        final source = _read(path);
        expect(source.contains(r"'${functions.getDailCode("), isFalse,
            reason: '$path still glues a null dial code to the number');
        expect(source.contains('joinDialCode('), isTrue, reason: path);
        expect(source.contains('cleanStoredPhone('), isTrue, reason: path);
      }
    });
  });

  group('category names in Arabic (38)', () {
    test('the Arabic name is used when there is one', () {
      expect(categoryOptionLabel(arabic: true, name: 'Abaya', translatedAr: 'عباية', customAr: ''), 'عباية');
      expect(categoryOptionLabel(arabic: true, name: 'Abaya', translatedAr: '', customAr: 'عباءة'), 'عباءة');
      expect(categoryOptionLabel(arabic: true, name: 'Abaya', translatedAr: '', customAr: ''), 'Abaya');
      expect(categoryOptionLabel(arabic: false, name: 'Abaya', translatedAr: 'عباية', customAr: ''), 'Abaya');
    });
    test('both forms show labels and keep the stored value', () {
      for (final path in [_creator, _designer]) {
        final source = _read(path);
        expect(source.contains('categoryOptionLabel('), isTrue, reason: path);
        expect(source.contains('optionLabels:'), isTrue, reason: path);
      }
    });
  });

  group('creator location is required (39)', () {
    test('an empty value is refused', () {
      expect(requiredText('', 'Please enter'), 'Please enter');
      expect(requiredText('   ', 'Please enter'), 'Please enter');
      expect(requiredText(null, 'Please enter'), 'Please enter');
      expect(requiredText('Salmiya', 'Please enter'), isNull);
    });
    test('the creator form sets the check', () {
      expect(
          RegExp(r'locationFieldTextControllerValidator\s*=')
              .hasMatch(_read(_creatorModel)),
          isTrue);
    });
  });

  group('out of stock badge in Arabic (31)', () {
    test('the badge follows the reading direction, away from the heart', () {
      final source = _read(_grid);
      final at = source.indexOf('columnInventoryRecord.stock <= 0)\n                              Positioned');
      expect(at, greaterThan(0));
      final badge = source.substring(at, at + 200);
      expect(badge.contains('PositionedDirectional('), isTrue);
      expect(badge.contains('start: 6.0'), isTrue);
      expect(badge.contains('top: 6.0'), isTrue);
    });
  });

  group('measurement units (36)', () {
    test('every unit list offers both Cm and Inch', () {
      final source = _read(_body);
      final lists = RegExp(r'options: \[([^\]]*)\]').allMatches(source).map((m) => m.group(1)!).where((text) => text.contains('/* Cm */')).toList();
      expect(lists.length, greaterThanOrEqualTo(7));
      for (final list in lists) {
        expect(list.contains('/* Inch */'), isTrue, reason: list.trim());
      }
    });
    test('the height unit reads Cm in Arabic, not feet', () {
      final words = _read(_words);
      final at = words.indexOf("'1lgpem6p'");
      expect(words.substring(at, at + 80).contains("'ar': 'سم'"), isTrue);
    });
  });
}
