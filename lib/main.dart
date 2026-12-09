import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_displaymode/flutter_displaymode.dart';

import 'app.dart';
import 'features/research/presentation/providers/findings_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  Widget app = const ProviderScope(
    child: FindingRecoveryBootstrap(child: VerseKitApp()),
  );
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
    await LiquidGlassWidgets.initialize();
    app = wrapIosGlass(app);
  }
  runApp(app);
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    unawaited(_requestHighRefreshRate());
  }
}

Future<void> _requestHighRefreshRate() async {
  try {
    await FlutterDisplayMode.setHighRefreshRate();
  } on MissingPluginException {
    // The display-mode plugin may be unavailable in some Android hosts.
  } on PlatformException {
    // Devices or platform versions may reject the requested display mode.
  } catch (_) {
    // Refresh-rate selection is best-effort and must not interrupt startup.
  }
}

class FindingRecoveryBootstrap extends ConsumerStatefulWidget {
  const FindingRecoveryBootstrap({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<FindingRecoveryBootstrap> createState() =>
      _FindingRecoveryBootstrapState();
}

class _FindingRecoveryBootstrapState
    extends ConsumerState<FindingRecoveryBootstrap>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        !kIsWeb &&
        defaultTargetPlatform == TargetPlatform.android) {
      ref.invalidate(findingRecoveryProvider);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(findingRecoveryProvider);
    return widget.child;
  }
}

Widget wrapIosGlass(Widget child) => LiquidGlassWidgets.wrap(
  theme: const GlassThemeData.ios27(),
  brightnessResolver: Theme.maybeBrightnessOf,
  child: child,
);
