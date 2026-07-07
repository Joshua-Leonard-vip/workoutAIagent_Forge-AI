import 'package:flutter/material.dart';

/// Forge AI 品牌 Logo — 使用 forge.png
class ForgeLogo extends StatelessWidget {
  final double size;
  final bool showText;
  final EdgeInsetsGeometry? margin;

  const ForgeLogo({
    super.key,
    this.size = 60,
    this.showText = true,
    this.margin,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: margin,
      child: showText ? _buildWithText(context) : _buildIconOnly(context),
    );
  }

  Widget _buildIconOnly(BuildContext context) {
    return Image.asset(
      'assets/forge.png',
      width: size,
      height: size,
    );
  }

  Widget _buildWithText(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Image.asset(
          'assets/forge.png',
          width: size,
          height: size,
        ),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'FORGE',
              style: TextStyle(
                fontSize: size * 0.38,
                fontWeight: FontWeight.w800,
                letterSpacing: 4,
                color: Theme.of(context).textTheme.bodyLarge?.color,
                height: 1,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              'AI',
              style: TextStyle(
                fontSize: size * 0.24,
                fontWeight: FontWeight.w300,
                letterSpacing: 6,
                color: Theme.of(context).textTheme.bodyMedium?.color?.withAlpha(140),
                height: 1,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
