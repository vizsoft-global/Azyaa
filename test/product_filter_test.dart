// Unit tests for the shop filter's matching rule.
//
// Pure Dart: no Flutter binding, no Firebase, no network. Run with
//   flutter test test/product_filter_test.dart
//
// The rule: inside one group (colours, say) a product matches if it has ANY
// of the chosen values; across groups (category, each attribute, style,
// price) it must match EVERY group that has something chosen.

import 'dart:io';

import 'package:azyaa/backend/filter/product_filter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // Five dresses. Colours and sizes are attribute values that list the
  // products carrying them, the way `brands.brand_product_id` does.
  const products = [
    AzyFilterProduct(id: 'p1', price: 40.0, type: 'ready'),
    AzyFilterProduct(id: 'p2', price: 100.0, type: 'ready'),
    AzyFilterProduct(id: 'p3', price: 180.0, type: 'custom'),
    AzyFilterProduct(id: 'p4', price: 250.0, type: 'custom'),
    AzyFilterProduct(id: 'p5', price: 900.0, type: 'ready'),
  ];
  const attributeValues = {
    'colour': ['black', 'white', 'red'],
    'size': ['m', 'xxxl'],
  };
  const valueProducts = {
    'black': ['p1', 'p2'],
    'white': ['p3'],
    'red': ['p4', 'p5'],
    'm': ['p2', 'p4'],
    'xxxl': ['p1', 'p3', 'p5'],
  };

  List<Set<String>> attributeGroups(List<String> selected) =>
      azyAttributeGroups(
        selectedValueIds: selected,
        attributeValueIds: attributeValues,
        valueProductIds: valueProducts,
      );

  group('azyAttributeGroups', () {
    test('values of one attribute fall into one group, joined as OR', () {
      expect(attributeGroups(['black', 'white']), [
        {'p1', 'p2', 'p3'},
      ]);
    });

    test('values of different attributes make separate groups', () {
      expect(attributeGroups(['black', 'white', 'xxxl']), [
        {'p1', 'p2', 'p3'},
        {'p1', 'p3', 'p5'},
      ]);
    });

    test('nothing selected makes no groups', () {
      expect(attributeGroups([]), isEmpty);
    });

    test('a value with no products still makes a group, an empty one', () {
      expect(
        azyAttributeGroups(
          selectedValueIds: ['gold'],
          attributeValueIds: {
            'colour': ['gold'],
          },
          valueProductIds: {},
        ),
        [<String>{}],
      );
    });

    test('values that belong to no known attribute share one group', () {
      expect(
        azyAttributeGroups(
          selectedValueIds: ['black', 'stray1', 'stray2'],
          attributeValueIds: attributeValues,
          valueProductIds: {
            ...valueProducts,
            'stray1': ['p4'],
            'stray2': ['p5'],
          },
        ),
        [
          {'p1', 'p2'},
          {'p4', 'p5'},
        ],
      );
    });
  });

  group('azyFilterProductIds', () {
    test('nothing selected returns everything', () {
      expect(
        azyFilterProductIds(products: products),
        ['p1', 'p2', 'p3', 'p4', 'p5'],
      );
    });

    test('Black + White with XXXL: (Black or White) AND XXXL only', () {
      expect(
        azyFilterProductIds(
          products: products,
          groups: attributeGroups(['black', 'white', 'xxxl']),
        ),
        ['p1', 'p3'],
      );
    });

    test('one group alone is a plain OR', () {
      expect(
        azyFilterProductIds(
          products: products,
          groups: attributeGroups(['black', 'white']),
        ),
        ['p1', 'p2', 'p3'],
      );
    });

    test('category AND colour AND size', () {
      expect(
        azyFilterProductIds(
          products: products,
          groups: [
            {'p1', 'p2', 'p5'}, // the chosen categories' products
            ...attributeGroups(['black', 'red', 'xxxl']),
          ],
        ),
        ['p1', 'p5'],
      );
    });

    test('price only, both ends inclusive', () {
      expect(
        azyFilterProductIds(
          products: products,
          priceMinimum: 100.0,
          priceMaximum: 250.0,
        ),
        ['p2', 'p3', 'p4'],
      );
    });

    test('price below a ceiling', () {
      expect(
        azyFilterProductIds(
          products: products,
          priceMinimum: 0.0,
          priceMaximum: 100.0,
        ),
        ['p1', 'p2'],
      );
    });

    test('style only', () {
      expect(
        azyFilterProductIds(products: products, productType: 'custom'),
        ['p3', 'p4'],
      );
    });

    test('colour AND style AND price together', () {
      expect(
        azyFilterProductIds(
          products: products,
          groups: attributeGroups(['red', 'white']),
          productType: 'custom',
          priceMinimum: 100.0,
          priceMaximum: 250.0,
        ),
        ['p3', 'p4'],
      );
    });

    test('a selection that matches nothing returns nothing', () {
      expect(
        azyFilterProductIds(
          products: products,
          groups: attributeGroups(['white', 'm']),
        ),
        isEmpty,
      );
      expect(
        azyFilterProductIds(
          products: products,
          priceMinimum: 1000.0,
          priceMaximum: 5000.0,
        ),
        isEmpty,
      );
    });

    test('ids a group lists but the shop no longer sells are left out', () {
      expect(
        azyFilterProductIds(
          products: products,
          groups: [
            {'p1', 'gone'},
          ],
        ),
        ['p1'],
      );
    });
  });

  group('azyFilterHasSelection', () {
    test('false when nothing is chosen', () {
      expect(azyFilterHasSelection(), isFalse);
    });

    test('true for any one kind of choice', () {
      expect(azyFilterHasSelection(categoryIds: ['c1']), isTrue);
      expect(azyFilterHasSelection(valueIds: ['black']), isTrue);
      expect(azyFilterHasSelection(productType: 'ready'), isTrue);
      expect(azyFilterHasSelection(priceRange: 'Below 100KD'), isTrue);
    });
  });

  // Source checks for the filter sheet that feeds the rule above.
  group('filter sheet wiring', () {
    final sheet = File(
      'lib/azyaa_group_a/home/components/product_filter_popup/product_filter_popup_widget.dart',
    ).readAsStringSync();
    final apply = sheet.substring(
      sheet.indexOf('final filter = FFAppState().UserFilter;'),
    );

    test('only Apply switches the filter on', () {
      // Ticking a value and closing the sheet must not leave the shop
      // filtering on a product list that was never worked out.
      expect(RegExp(r"filterStatus\s*=\s*'set'").hasMatch(sheet), isFalse);
      expect(apply.contains('..filterStatus = azyFilterHasSelection('), isTrue);
    });

    test('Custom Range starts from zero', () {
      final custom = sheet.indexOf("'Custom Range'\n");
      expect(custom, greaterThan(0));
      final minimum = sheet.indexOf('..priceMinimum = ', custom);
      expect(sheet.substring(minimum, sheet.indexOf('\n', minimum)),
          '..priceMinimum = 0.0');
    });

    test('Apply reads only the active attributes the sheet lists', () {
      final read = apply.indexOf('queryAttributesRecordOnce(');
      expect(read, greaterThan(0));
      final call = apply.substring(read, apply.indexOf(';', read));
      expect(call.contains("'status'"), isTrue);
      expect(call.contains("isEqualTo: 'active'"), isTrue);
    });

    test('Apply drops its result when the filter was reset meanwhile', () {
      final guard =
          apply.indexOf('!identical(filter, FFAppState().UserFilter)');
      expect(guard, greaterThan(apply.indexOf('queryAttributesRecordOnce(')));
      expect(guard, lessThan(apply.indexOf('updateUserFilterStruct(')));
    });
  });
}
