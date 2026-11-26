import 'package:material_ui/material_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import 'core/theme/app_theme.dart';

import 'features/research/presentation/screens/research_screen.dart';

class VerseKitApp extends StatelessWidget {
  const VerseKitApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'VerseKit',
    debugShowCheckedModeBanner: false,
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    supportedLocales: const [Locale('es')],
    theme: verseKitTheme,
    builder: (context, child) =>
        !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS
        ? _TransparencyScope(child: child!)
        : child!,
    home: const ResearchApp(),
  );
}

class _TransparencyScope extends StatefulWidget {
  const _TransparencyScope({required this.child});
  final Widget child;
  @override
  State<_TransparencyScope> createState() => _TransparencyScopeState();
}

class _TransparencyScopeState extends State<_TransparencyScope> {
  static const _events = EventChannel('versekit/reduce_transparency');
  late final _stream = _events.receiveBroadcastStream();
  @override
  Widget build(BuildContext context) => StreamBuilder<dynamic>(
    stream: _stream,
    builder: (context, snapshot) => GlassAccessibilityScope(
      reduceTransparency: snapshot.data is bool ? snapshot.data as bool : null,
      child: widget.child,
    ),
  );
}
