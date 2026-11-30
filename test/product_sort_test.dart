// Unit tests for the shop "Sort By" rules.
//
// Pure Dart: no Flutter binding, no Firebase, no network. Run with
//   flutter test test/product_sort_test.dart

import 'package:azyaa/backend/filter/product_sort.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const english = [
    'Newer',
    'Popular',
    'Recommended',
    'Price - Low to High',
    'Price - High to Low',
  ];
  const arabic = [
    'الأحدث',
    'الأكثر شيوعًا',
    'موصى به',
    'السعر - من الأقل إلى الأعلى',
    'السعر - من الأعلى إلى الأدنى',
  ];

  group('azySortChoiceFor', () {
    test('recognises every option by its position, in English', () {
      for (var i = 0; i < english.length; i++) {
        expect(azySortChoiceFor(english[i], english), AzySortChoice.values[i]);
      }
    });

    test('recognises every option by its position, in Arabic', () {
      for (var i = 0; i < arabic.length; i++) {
        expect(azySortChoiceFor(arabic[i], arabic), AzySortChoice.values[i]);
      }
    });

    test('an unknown or missing label is no choice', () {
      expect(azySortChoiceFor(null, english), isNull);
      expect(azySortChoiceFor('Cheapest', english), isNull);
    });
  });

  group('azySortChoiceOf', () {
    test('nothing set means Newer', () {
      expect(azySortChoiceOf(sortSet: false), AzySortChoice.newer);
      expect(
        azySortChoiceOf(sortSet: false, popular: true),
        AzySortChoice.newer,
      );
    });

    test('reads back the flag that was stored', () {
      expect(azySortChoiceOf(sortSet: true, popular: true),
          AzySortChoice.popular);
      expect(azySortChoiceOf(sortSet: true, recommended: true),
          AzySortChoice.recommended);
      expect(azySortChoiceOf(sortSet: true, lowToHigh: true),
          AzySortChoice.priceLowToHigh);
      expect(azySortChoiceOf(sortSet: true, highToLow: true),
          AzySortChoice.priceHighToLow);
      expect(azySortChoiceOf(sortSet: true), AzySortChoice.newer);
    });
  });

  group('azyFlaggedFirst', () {
    test('flagged items come first', () {
      final items = [
        ('a', false),
        ('b', true),
        ('c', false),
        ('d', true),
      ];
      expect(
        azyFlaggedFirst(items, (e) => e.$2).map((e) => e.$1).toList(),
        ['b', 'd', 'a', 'c'],
      );
    });

    test('keeps the incoming order inside each half, however long the list',
        () {
      final items = List.generate(200, (i) => (i, i % 3 == 0));
      final sorted = azyFlaggedFirst(items, (e) => e.$2);
      final flagged = sorted.where((e) => e.$2).map((e) => e.$1).toList();
      final rest = sorted.where((e) => !e.$2).map((e) => e.$1).toList();
      expect(sorted.take(flagged.length).every((e) => e.$2), isTrue);
      expect(flagged, [...flagged]..sort());
      expect(rest, [...rest]..sort());
      expect(sorted.length, 200);
    });

    test('nothing flagged leaves the list as it was', () {
      expect(azyFlaggedFirst([3, 1, 2], (e) => false), [3, 1, 2]);
    });
  });
}
