import 'dart:ui' show SemanticsRole;

import 'package:material_ui/material_ui.dart';

/// An indeterminate platform indicator with equivalent loading semantics.
class AdaptiveLoadingIndicator extends StatelessWidget {
  const AdaptiveLoadingIndicator({super.key, this.label});

  final String? label;

  @override
  Widget build(BuildContext context) {
    const indicator = CircularProgressIndicator.adaptive();
    final isApple = switch (Theme.of(context).platform) {
      TargetPlatform.iOS || TargetPlatform.macOS => true,
      _ => false,
    };
    if (isApple) {
      return Semantics(
        role: SemanticsRole.loadingSpinner,
        label: label,
        child: indicator,
      );
    }
    return label == null
        ? indicator
        : Semantics(label: label, child: indicator);
  }
}
