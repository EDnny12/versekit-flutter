import 'dart:convert';

/// A model may select presentation only from these bounded choices. It never
/// supplies facts, IDs, URLs or write actions.
class CompositionPlan {
  const CompositionPlan({required this.layout, required this.reverse});
  final String layout;
  final bool reverse;

  static CompositionPlan? parse(String text, String expectedIntent) {
    if (text.length > 512) return null;
    try {
      final value = jsonDecode(text);
      if (value is! Map ||
          value.length != 3 ||
          value['intent'] != expectedIntent ||
          (value['layout'] != 'list' && value['layout'] != 'summary') ||
          (value['order'] != 'source' && value['order'] != 'reverse')) {
        return null;
      }
      return CompositionPlan(
        layout: value['layout'] as String,
        reverse: value['order'] == 'reverse',
      );
    } on FormatException {
      return null;
    }
  }
}
