import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class AnimatedGameButton extends StatefulWidget {
  final Widget child;
  final FutureOr<void> Function()? onTap;
  final bool enabled;
  final bool hapticFeedback;
  final Duration animationDuration;

  const AnimatedGameButton({
    super.key,
    required this.child,
    required this.onTap,
    this.enabled = true,
    this.hapticFeedback = true,
    this.animationDuration = const Duration(milliseconds: 110),
  });

  @override
  State<AnimatedGameButton> createState() => _AnimatedGameButtonState();
}

class _AnimatedGameButtonState extends State<AnimatedGameButton> {
  double _scale = 1;
  bool _isPressed = false;
  bool _isRunning = false;

  Future<void> _handleTap() async {
    if (!widget.enabled || widget.onTap == null || _isRunning) {
      return;
    }

    _isRunning = true;

    if (widget.hapticFeedback) {
      HapticFeedback.lightImpact();
    }

    setState(() {
      _isPressed = true;
      _scale = 0.95;
    });

    await Future.delayed(const Duration(milliseconds: 80));

    if (!mounted) {
      return;
    }

    setState(() {
      _isPressed = false;
      _scale = 1;
    });

    await Future.delayed(const Duration(milliseconds: 40));

    if (!mounted) {
      return;
    }

    try {
      await widget.onTap?.call();
    } finally {
      _isRunning = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final disabled = !widget.enabled || widget.onTap == null;

    return AnimatedOpacity(
      duration: widget.animationDuration,
      opacity: disabled ? 0.55 : 1,
      child: AnimatedScale(
        duration: widget.animationDuration,
        curve: Curves.easeOutBack,
        scale: _scale,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: disabled ? null : _handleTap,
          child: AnimatedContainer(
            duration: widget.animationDuration,
            curve: Curves.easeOut,
            transform: Matrix4.translationValues(
              0,
              _isPressed ? 2 : 0,
              0,
            ),
            child: widget.child,
          ),
        ),
      ),
    );
  }
}