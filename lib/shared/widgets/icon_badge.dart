import 'package:flutter/material.dart';

import '../../core/constants/app_spacing.dart';

class IconBadge extends StatelessWidget {
  const IconBadge({
    super.key,
    required this.icon,
    required this.backgroundColor,
    required this.foregroundColor,
    this.size = 40,
    this.iconSize = 20,
    this.radius = AppRadius.sm,
  });

  final IconData icon;
  final Color backgroundColor;
  final Color foregroundColor;
  final double size;
  final double iconSize;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(radius),
      ),
      alignment: Alignment.center,
      child: Icon(icon, color: foregroundColor, size: iconSize),
    );
  }
}
