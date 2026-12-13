import 'package:flutter/material.dart';

/// A circular completion indicator that animates between empty and filled.
class CircularProgressCheck extends StatelessWidget {
  const CircularProgressCheck({
    super.key,
    required this.completed,
    required this.progress,
    required this.color,
    this.size = 36,
    required this.onTap,
  });

  final bool completed;
  final double progress; // 0..1 for counter habits
  final Color color;
  final double size;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: size,
        height: size,
        child: Stack(
          alignment: Alignment.center,
          children: [
            SizedBox(
              width: size,
              height: size,
              child: CircularProgressIndicator(
                value: completed ? 1 : progress,
                strokeWidth: 3,
                backgroundColor: color.withOpacity(0.18),
                valueColor: AlwaysStoppedAnimation(color),
              ),
            ),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: completed
                  ? Icon(Icons.check_rounded,
                      key: const ValueKey('done'),
                      color: color,
                      size: size * 0.55)
                  : SizedBox(
                      key: const ValueKey('empty'),
                      width: size * 0.3,
                      height: size * 0.3,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: color.withOpacity(0.5),
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
