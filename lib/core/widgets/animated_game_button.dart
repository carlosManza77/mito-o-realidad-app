import 'package:flutter/material.dart';

class AnimatedGameButton extends StatefulWidget {
  final Widget child;
  final VoidCallback onTap;

  const AnimatedGameButton({
    super.key,
    required this.child,
    required this.onTap,
  });

  @override
  State<AnimatedGameButton> createState() =>
      _AnimatedGameButtonState();
}

class _AnimatedGameButtonState
    extends State<AnimatedGameButton> {

  double _scale = 1;

  Future<void> _handleTap() async {
    setState(() {
      _scale = 0.94;
    });

    await Future.delayed(
      const Duration(milliseconds: 80),
    );

    setState(() {
      _scale = 1;
    });

    widget.onTap();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedScale(
      duration: const Duration(milliseconds: 100),
      scale: _scale,
      child: GestureDetector(
        onTap: _handleTap,
        child: widget.child,
      ),
    );
  }
}