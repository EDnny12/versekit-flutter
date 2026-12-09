import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:material_ui/material_ui.dart';

class FindingAction extends StatelessWidget {
  const FindingAction({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.prominent = false,
  });
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool prominent;
  @override
  Widget build(BuildContext context) {
    if (Theme.of(context).platform != TargetPlatform.iOS) {
      if (prominent) {
        return FilledButton(onPressed: onPressed, child: Text(label));
      }
      return OutlinedButton.icon(
        onPressed: onPressed,
        icon: Icon(icon),
        label: Text(label),
      );
    }
    return GlassButton.custom(
      label: label,
      onTap: onPressed ?? () {},
      enabled: onPressed != null,
      surfaceStyle: GlassSurfaceStyle.solid,
      shape: const LiquidRoundedSuperellipse(borderRadius: 16),
      style: prominent ? GlassButtonStyle.prominent : GlassButtonStyle.filled,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[Icon(icon), const SizedBox(width: 8)],
              Flexible(child: Text(label)),
            ],
          ),
        ),
      ),
    );
  }
}
