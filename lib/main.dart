import 'package:material_ui/material_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  Widget app = const ProviderScope(child: VerseKitApp());
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
    await LiquidGlassWidgets.initialize();
    app = wrapIosGlass(app);
  }
  runApp(app);
}

Widget wrapIosGlass(Widget child) => LiquidGlassWidgets.wrap(
  theme: const GlassThemeData.ios27(),
  brightnessResolver: Theme.maybeBrightnessOf,
  child: child,
);
