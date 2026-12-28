import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../utils/haptics.dart';

enum AppButtonVariant { primary, secondary, lime, outline, ghost }

/// Tombol aksi utama: lebar mengikuti induk atau [width], pil dengan bayangan padat ala poster hellens.
class AppButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final IconData? icon;
  final bool isLoading;
  final double? width;
  final double height;
  final EdgeInsetsGeometry padding;

  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = AppButtonVariant.primary,
    this.icon,
    this.isLoading = false,
    this.width,
    this.height = 52,
    this.padding = const EdgeInsets.symmetric(horizontal: 20),
  });

  @override
  Widget build(BuildContext context) {
    final (bg, fg, side) = switch (variant) {
      AppButtonVariant.primary => (APColors.blue, Colors.white, null),
      AppButtonVariant.secondary => (APColors.navy, Colors.white, null),
      AppButtonVariant.lime => (APColors.lime, APColors.onLime, null),
      AppButtonVariant.outline => (APColors.surface, APColors.blue, const BorderSide(color: APColors.blue, width: 1.5)),
      AppButtonVariant.ghost => (Colors.transparent, APColors.blue, null),
    };
    final drop = switch (variant) {
      AppButtonVariant.lime => APColors.limeDark,
      AppButtonVariant.primary => APColors.blueDeep,
      _ => null,
    };
    return Container(
      width: width,
      height: height,
      decoration: drop == null || onPressed == null
          ? null
          : ShapeDecoration(shape: const StadiumBorder(), shadows: [BoxShadow(color: drop, offset: const Offset(0, 4))]),
      child: FilledButton(
        onPressed: onPressed == null || isLoading
            ? null
            : () {
                APHaptics.medium();
                onPressed!();
              },
        style: FilledButton.styleFrom(
          backgroundColor: bg,
          foregroundColor: fg,
          disabledBackgroundColor: APColors.line,
          disabledForegroundColor: APColors.slate,
          side: onPressed == null ? null : side,
          padding: padding,
          minimumSize: Size(48, height),
        ),
        child: isLoading
            ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4))
            : Row(mainAxisSize: MainAxisSize.min, children: [
                if (icon != null) ...[Icon(icon, size: 18), const SizedBox(width: 8)],
                Flexible(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis)),
              ]),
      ),
    );
  }
}
