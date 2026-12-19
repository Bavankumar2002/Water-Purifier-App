import 'package:flutter/material.dart';
import '../core/theme.dart';

class AquaPureLogo extends StatelessWidget {
  final double size;
  final bool lightMode;

  const AquaPureLogo({
    super.key,
    this.size = 88,
    this.lightMode = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: lightMode
              ? [Colors.white, const Color(0xFFE0F2FE)]
              : [const Color(0xFF0EA5E9), AppTheme.primarySky, AppTheme.navy],
        ),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primarySky.withValues(alpha: 0.35),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Icon(
            Icons.water_drop_rounded,
            size: size * 0.56,
            color: lightMode ? AppTheme.primarySky : Colors.white,
          ),
          Positioned(
            bottom: size * 0.22,
            right: size * 0.22,
            child: Container(
              padding: EdgeInsets.all(size * 0.05),
              decoration: BoxDecoration(
                color: lightMode ? AppTheme.primarySky : Colors.white,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.verified_rounded,
                size: size * 0.18,
                color: lightMode ? Colors.white : AppTheme.primarySky,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
