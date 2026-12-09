import 'dart:async';

import 'package:another_flushbar/flushbar.dart';
import 'package:material_ui/material_ui.dart';

import 'ios_header.dart';

/// Owns a passive overlay entry without adding a route to the navigator.
class LocalNotice {
  OverlayEntry? _entry;
  Timer? _timer;
  final _messages = <String>[];

  bool get isVisible => _entry != null;

  void show(BuildContext context, String message, {bool append = false}) {
    if (!append) _messages.clear();
    if (!_messages.contains(message)) _messages.add(message);
    if (_messages.length > 4) _messages.removeAt(0);
    _removeEntry();
    final reducedMotion =
        MediaQuery.disableAnimationsOf(context) ||
        MediaQuery.reduceMotionOf(context);
    final colors = Theme.of(context).colorScheme;
    final toolbarInset = Theme.of(context).platform == TargetPlatform.iOS
        ? iosToolbarHeight(context)
        : 0.0;
    final messages = List<String>.of(_messages);
    _entry = OverlayEntry(
      builder: (context) => Positioned(
        top: MediaQuery.paddingOf(context).top + toolbarInset + 12,
        left: 16,
        right: 16,
        child: IgnorePointer(
          child: Semantics(
            liveRegion: true,
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: reducedMotion
                  ? Duration.zero
                  : const Duration(milliseconds: 180),
              curve: Curves.easeOut,
              builder: (context, value, child) => Opacity(
                opacity: value,
                child: Transform.translate(
                  offset: Offset(0, -8 * (1 - value)),
                  child: child,
                ),
              ),
              child: Flushbar<void>(
                maxWidth: 560,
                backgroundColor: colors.inverseSurface,
                borderColor: colors.outlineVariant,
                icon: Icon(
                  Icons.info_outline_rounded,
                  color: colors.onInverseSurface,
                ),
                shouldIconPulse: false,
                borderRadius: BorderRadius.circular(16),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                messageText: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final text in messages)
                      Text(
                        text,
                        style: TextStyle(color: colors.onInverseSurface),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    Overlay.of(context, rootOverlay: true).insert(_entry!);
    _timer = Timer(const Duration(seconds: 5), clear);
  }

  void _removeEntry() {
    _timer?.cancel();
    _timer = null;
    _entry?.remove();
    _entry?.dispose();
    _entry = null;
  }

  void clear() {
    _removeEntry();
    _messages.clear();
  }
}
