// Small rules shared by the Become a designer and Become a creator forms.
// Kept free of Flutter so they can be tested on their own.

/// The dial code and the number as one stored value. An empty number is stored
/// as nothing, and a missing dial code never turns into the word "null".
String joinDialCode(String? dialCode, String? number) {
  final digits = (number ?? '').trim();
  if (digits.isEmpty) return '';
  return '${(dialCode ?? '').trim()}$digits';
}

/// A stored phone number for showing in a field. Older records can hold the
/// word "null" where a dial code or number was missing; that is dropped.
String cleanStoredPhone(String? stored) =>
    (stored ?? '').replaceAll('null', '').trim();

/// The name a category is shown under in a list: its Arabic name when the app
/// is in Arabic and one exists, the plain name otherwise.
String categoryOptionLabel({
  required bool arabic,
  required String name,
  required String translatedAr,
  required String customAr,
}) {
  if (!arabic) return name;
  if (translatedAr.trim().isNotEmpty) return translatedAr;
  if (customAr.trim().isNotEmpty) return customAr;
  return name;
}

/// The message for a required text field left empty, or null when it is filled.
String? requiredText(String? value, String message) =>
    (value == null || value.trim().isEmpty) ? message : null;
