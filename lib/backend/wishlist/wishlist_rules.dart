// Rules behind the heart (wishlist) button.
//
// Plain Dart over the wishlist entries stored on the user record
// (`users/{uid}.user_wishlist_item[]`), so they can be tested on their own.

import '/backend/schema/structs/index.dart';

/// True when [items] has an entry for this [id] of this [type].
///
/// [items] is null while the user record has not loaded; that counts as "not
/// in the wishlist".
bool azyWishlistHas(
  Iterable<UserWishlistItemStruct>? items, {
  required String? id,
  required String? type,
}) {
  if (items == null) {
    return false;
  }
  return items.any((e) => e.entityType == type && e.wishlistItemId == id);
}

/// A copy of [items] with the entry for this [id] of this [type] taken out.
///
/// Takes out one entry, the latest, which is what the button has always
/// done. [items] itself is left as it was.
List<UserWishlistItemStruct> azyWishlistWithout(
  Iterable<UserWishlistItemStruct>? items, {
  required String? id,
  required String? type,
}) {
  final left = [...?items];
  final index = left
      .lastIndexWhere((e) => e.entityType == type && e.wishlistItemId == id);
  if (index >= 0) {
    left.removeAt(index);
  }
  return left;
}
