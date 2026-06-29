import 'package:flutter/material.dart';

class AnimatedCharacter extends StatefulWidget {
  final String asset;
  final double size;

  const AnimatedCharacter({
    super.key,
    required this.asset,
    this.size = 90,
  });

  @override
  State<AnimatedCharacter> createState() => _AnimatedCharacterState();
}

class _AnimatedCharacterState extends State<AnimatedCharacter>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      child: Image.asset(
        widget.asset,
        width: widget.size,
        height: widget.size,
        fit: BoxFit.contain,
        errorBuilder: (_, _, _) => SizedBox(
          width: widget.size,
          height: widget.size,
          child: const Center(
            child: Text(
              '✨',
              style: TextStyle(fontSize: 42),
            ),
          ),
        ),
      ),
      builder: (context, child) {
        final offset = (_controller.value - 0.5) * 8;

        return Transform.translate(
          offset: Offset(0, offset),
          child: child,
        );
      },
    );
  }
}