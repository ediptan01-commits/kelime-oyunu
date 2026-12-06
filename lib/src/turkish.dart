/// Turkish-aware text helpers.
library;

/// Upper-cases Turkish text correctly: i → İ and ı → I.
String trUpper(String text) =>
    text.replaceAll('i', 'İ').replaceAll('ı', 'I').toUpperCase();

/// Whether [word] can be spelled using each of [letters] at most once.
bool canForm(String word, String letters) {
  final counts = <String, int>{};
  for (final ch in letters.split('')) {
    counts[ch] = (counts[ch] ?? 0) + 1;
  }
  for (final ch in word.split('')) {
    final left = counts[ch] ?? 0;
    if (left == 0) return false;
    counts[ch] = left - 1;
  }
  return true;
}
