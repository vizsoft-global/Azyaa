// Unit tests for the heart button's rules.
//
// No Flutter binding, no Firebase connection, no network. Run with
//   flutter test test/wishlist_rules_test.dart

import 'package:azyaa/backend/schema/structs/index.dart';
import 'package:azyaa/backend/wishlist/wishlist_rules.dart';
import 'package:flutter_test/flutter_test.dart';

UserWishlistItemStruct item(String id, String type) =>
    UserWishlistItemStruct(wishlistItemId: id, entityType: type);

void main() {
  final items = [
    item('p1', 'product'),
    item('p2', 'product'),
    item('p1', 'designer'),
  ];

  group('azyWishlistHas', () {
    test('true only when both the id and the kind match', () {
      expect(azyWishlistHas(items, id: 'p1', type: 'product'), isTrue);
      expect(azyWishlistHas(items, id: 'p2', type: 'product'), isTrue);
      expect(azyWishlistHas(items, id: 'p2', type: 'designer'), isFalse);
      expect(azyWishlistHas(items, id: 'p3', type: 'product'), isFalse);
    });

    test('false while the user record has not loaded', () {
      expect(azyWishlistHas(null, id: 'p1', type: 'product'), isFalse);
      expect(azyWishlistHas(const [], id: 'p1', type: 'product'), isFalse);
    });
  });

  group('azyWishlistWithout', () {
    test('takes out the matching entry and keeps the rest in order', () {
      final left = azyWishlistWithout(items, id: 'p1', type: 'product');
      expect(
        left.map((e) => '${e.wishlistItemId}/${e.entityType}').toList(),
        ['p2/product', 'p1/designer'],
      );
    });

    test('does not touch the list it was given', () {
      azyWishlistWithout(items, id: 'p1', type: 'product');
      expect(items.length, 3);
    });

    test('takes out one entry only, the latest, when there are doubles', () {
      final doubled = [
        item('p1', 'product'),
        item('p2', 'product'),
        item('p1', 'product'),
      ];
      final left = azyWishlistWithout(doubled, id: 'p1', type: 'product');
      expect(
        left.map((e) => e.wishlistItemId).toList(),
        ['p1', 'p2'],
      );
    });

    test('nothing matching leaves everything', () {
      expect(
        azyWishlistWithout(items, id: 'p9', type: 'product').length,
        3,
      );
    });
  });
}
