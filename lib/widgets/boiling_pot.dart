import 'dart:math';
import 'package:flutter/material.dart';

class BoilingPot extends StatefulWidget {
  final String potImage;
  final bool isCooking;

  const BoilingPot({
    super.key,
    required this.potImage,
    required this.isCooking,
  });

  @override
  State<BoilingPot> createState() => _BoilingPotState();
}

class _BoilingPotState extends State<BoilingPot>
    with SingleTickerProviderStateMixin {
  late AnimationController controller;

  @override
  void initState() {
    super.initState();

    controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 360,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [

          // Burner
          if (widget.isCooking)
            Positioned(
              bottom: 0,
              child: Image.asset(
                'assets/burner/burner.png',
                width: 260,
              ),
            ),

          // Entire pot image animation
          AnimatedBuilder(
            animation: controller,
            builder: (_, child) {
              return Transform.rotate(
  angle: widget.isCooking
      ? sin(controller.value * 2 * pi) * 0.02
      : 0,
                child: child,
              );
            },
            child: AnimatedSwitcher(
  duration: const Duration(milliseconds: 500),
  child: Image.asset(
    widget.potImage,
    key: ValueKey(widget.potImage),
    width: 340,
  ),
)
          ),

          // Bubbles only while cooking
          if (widget.isCooking)
            ...List.generate(12, (i) {
              return AnimatedBuilder(
                animation: controller,
                builder: (_, __) {
                  final y =
                      120 - ((controller.value * 200) + i * 20) % 180;

                  return Positioned(
                    left: 110 + (i * 12 % 100),
                    bottom: y,
                    child: Container(
                      width: 10,
                      height: 10,
                      decoration: const BoxDecoration(
                        color: Colors.white70,
                        shape: BoxShape.circle,
                      ),
                    ),
                  );
                },
              );
            }),
        ],
      ),
    );
  }
}