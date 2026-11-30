// Rules behind the shop "Sort By" sheet.
//
// Pure Dart: no Flutter, no Firebase. The sheet and the product list call
// these so the rules can be tested on their own.

/// The sort options, in the order the sheet lists them.
enum AzySortChoice {
  newer,
  popular,
  recommended,
  priceLowToHigh,
  priceHighToLow,
}

/// Which option [value] is, going by its position in [options].
///
/// The sheet shows translated labels, so the label text differs per language;
/// its position does not. Returns null when [value] is not one of [options].
AzySortChoice? azySortChoiceFor(String? value, List<String> options) {
  if (value == null) {
    return null;
  }
  final index = options.indexOf(value);
  if (index < 0 || index >= AzySortChoice.values.length) {
    return null;
  }
  return AzySortChoice.values[index];
}

/// The option the stored sort flags stand for. Nothing stored means Newer.
AzySortChoice azySortChoiceOf({
  required bool sortSet,
  bool popular = false,
  bool recommended = false,
  bool lowToHigh = false,
  bool highToLow = false,
}) {
  if (!sortSet) {
    return AzySortChoice.newer;
  }
  if (popular) {
    return AzySortChoice.popular;
  }
  if (recommended) {
    return AzySortChoice.recommended;
  }
  if (lowToHigh) {
    return AzySortChoice.priceLowToHigh;
  }
  if (highToLow) {
    return AzySortChoice.priceHighToLow;
  }
  return AzySortChoice.newer;
}

/// [items] with the ones [flagged] picks moved to the front.
///
/// The incoming order is kept inside each half, so a list that already has
/// sold-out products last keeps them last within the popular ones.
List<T> azyFlaggedFirst<T>(Iterable<T> items, bool Function(T) flagged) {
  final first = <T>[];
  final rest = <T>[];
  for (final item in items) {
    (flagged(item) ? first : rest).add(item);
  }
  return [...first, ...rest];
}
