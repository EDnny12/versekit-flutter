import 'package:material_ui/material_ui.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

/// Bounded navigation chrome; the research content itself stays opaque.
class IosHeader extends StatelessWidget {
  const IosHeader({
    super.key,
    required this.title,
    this.leading,
    this.trailing,
  });
  final String title;
  final Widget? leading;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final reduced =
        MediaQuery.highContrastOf(context) ||
        GlassAccessibilityData.of(context).reduceTransparency;
    final toolbarHeight = iosToolbarHeight(context);
    return SizedBox(
      height: MediaQuery.paddingOf(context).top + toolbarHeight,
      child: Stack(
        fit: StackFit.expand,
        children: [
          ClipRect(
            child: reduced
                ? ColoredBox(color: Theme.of(context).scaffoldBackgroundColor)
                : Stack(
                    fit: StackFit.expand,
                    children: [
                      const ProgressiveBlur(maxSigma: 18, falloff: 1),
                      ColoredBox(
                        color: Theme.of(context).scaffoldBackgroundColor
                            .withValues(alpha: .8),
                      ),
                    ],
                  ),
          ),
          GlassAppBar(
            surfaceStyle: GlassAppBarSurfaceStyle.transparent,
            title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
            leading: leading,
            actions: trailing == null ? null : [trailing!],
            centerTitle: trailing == null,
            toolbarHeight: toolbarHeight,
          ),
        ],
      ),
    );
  }
}

/// Space reserved inside scroll views while their content can pass under chrome.
double iosToolbarHeight(BuildContext context) =>
    (MediaQuery.textScalerOf(context).scale(20) + 24).clamp(44.0, 120.0);

EdgeInsetsGeometry iosScrollPadding(
  BuildContext context,
  EdgeInsets padding, {
  bool bottomBar = true,
}) {
  if (Theme.of(context).platform != TargetPlatform.iOS) return padding;
  return padding.add(
    EdgeInsets.only(
      top: MediaQuery.paddingOf(context).top + iosToolbarHeight(context),
      bottom: bottomBar
          ? MediaQuery.paddingOf(context).bottom + 70
          : MediaQuery.paddingOf(context).bottom,
    ),
  );
}
