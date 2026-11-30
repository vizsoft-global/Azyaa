// The shop filter's matching rule.
//
// Pure Dart: no Flutter, no Firebase. The filter sheet gathers the records
// and calls these, so the rule can be tested on its own.
//
// The rule: inside one group (colours, say) a product matches if it has ANY
// of the chosen values; across groups (category, each attribute, style,
// price) it must match EVERY group that has something chosen.

/// What the rule needs to know about one product.
class AzyFilterProduct {
  const AzyFilterProduct({
    required this.id,
    this.price = 0.0,
    this.type = '',
  });

  final String id;

  /// The price the customer pays, the one the listing shows.
  final double price;

  /// 'ready' or 'custom'.
  final String type;
}

/// True when the customer has chosen anything at all in the filter sheet.
bool azyFilterHasSelection({
  Iterable<String> categoryIds = const [],
  Iterable<String> valueIds = const [],
  String productType = '',
  String priceRange = '',
}) {
  return categoryIds.isNotEmpty ||
      valueIds.isNotEmpty ||
      productType.isNotEmpty ||
      priceRange.isNotEmpty;
}

/// Turns the chosen attribute values into one group per attribute.
///
/// Each group is the set of products carrying ANY of that attribute's chosen
/// values. [attributeValueIds] maps an attribute to its value ids
/// (`attributes.attribute_brand_id`); [valueProductIds] maps a value to the
/// products that have it (`brands.brand_product_id`).
///
/// An attribute with nothing chosen makes no group. A chosen value that no
/// product has still makes a group, an empty one, so it matches nothing
/// rather than everything. Chosen values that belong to no known attribute
/// are kept together in one last group.
List<Set<String>> azyAttributeGroups({
  required Iterable<String> selectedValueIds,
  required Map<String, Iterable<String>> attributeValueIds,
  required Map<String, Iterable<String>> valueProductIds,
}) {
  final selected = selectedValueIds.toSet();
  final placed = <String>{};
  final groups = <Set<String>>[];

  Set<String> productsOf(Iterable<String> valueIds) => {
        for (final valueId in valueIds) ...?valueProductIds[valueId],
      };

  for (final values in attributeValueIds.values) {
    final chosen = values.where(selected.contains).toSet();
    if (chosen.isEmpty) {
      continue;
    }
    placed.addAll(chosen);
    groups.add(productsOf(chosen));
  }

  final strays = selected.difference(placed);
  if (strays.isNotEmpty) {
    groups.add(productsOf(strays));
  }
  return groups;
}

/// Ids of the [products] that pass every part of the filter, in the order
/// [products] has them.
///
/// [groups] holds one set of allowed product ids per group that has a
/// selection: the chosen categories' products, then one per attribute (see
/// [azyAttributeGroups]). A product must be in every one of them.
/// [productType] is the chosen style, empty for none. The price range applies
/// when [priceMinimum] or [priceMaximum] is given, both ends inclusive.
List<String> azyFilterProductIds({
  required Iterable<AzyFilterProduct> products,
  Iterable<Set<String>> groups = const [],
  String productType = '',
  double? priceMinimum,
  double? priceMaximum,
}) {
  final matched = <String>[];
  for (final product in products) {
    if (!groups.every((group) => group.contains(product.id))) {
      continue;
    }
    if (productType.isNotEmpty && product.type != productType) {
      continue;
    }
    if (priceMinimum != null && product.price < priceMinimum) {
      continue;
    }
    if (priceMaximum != null && product.price > priceMaximum) {
      continue;
    }
    matched.add(product.id);
  }
  return matched;
}
