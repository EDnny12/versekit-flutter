import 'dart:convert';

/// A model may select presentation only from these bounded choices. It never
/// supplies facts, IDs, URLs or write actions.
class CompositionPlan {
  const CompositionPlan({
    required this.layout,
    required this.reverse,
    this.statusInsight = 'none',
  });
  final String layout;
  final bool reverse;
  final String statusInsight;

  static CompositionPlan? parse(String text, String expectedIntent) {
    if (text.length > 512) return null;
    try {
      final value = jsonDecode(text);
      if (value is! Map ||
          (value.length != 3 && value.length != 4) ||
          value['intent'] != expectedIntent ||
          (value['layout'] != 'list' && value['layout'] != 'summary') ||
          (value['order'] != 'source' && value['order'] != 'reverse') ||
          (value.containsKey('statusInsight') &&
              !const {
                'none',
                'single_alive',
                'single_dead',
                'single_unknown',
                'same_alive',
                'same_dead',
                'different',
                'unknown',
              }.contains(value['statusInsight'])) ||
          value.keys.any(
            (key) => !const {
              'intent',
              'layout',
              'order',
              'statusInsight',
            }.contains(key),
          )) {
        return null;
      }
      return CompositionPlan(
        layout: value['layout'] as String,
        reverse: value['order'] == 'reverse',
        statusInsight: value['statusInsight'] as String? ?? 'none',
      );
    } on FormatException {
      return null;
    }
  }
}
