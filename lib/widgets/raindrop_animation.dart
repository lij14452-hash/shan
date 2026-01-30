import 'package:flutter/material.dart';
import 'dart:math';

class RaindropAnimation extends StatefulWidget {
  final bool isActive;
  const RaindropAnimation({super.key, required this.isActive});

  @override
  RaindropAnimationState createState() => RaindropAnimationState();
}

class RaindropAnimationState extends State<RaindropAnimation> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  final List<Raindrop> _raindrops = [];
  final Random _random = Random();

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(seconds: 1),
      vsync: this,
    )..repeat();

    // 初始化雨滴
    for (int i = 0; i < 100; i++) {
      _raindrops.add(Raindrop(_random));
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant RaindropAnimation oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isActive != oldWidget.isActive) {
      if (widget.isActive) {
        _controller.repeat();
      } else {
        _controller.stop();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.isActive) {
      return Container();
    }

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        // 更新所有雨滴的位置
        for (var raindrop in _raindrops) {
          raindrop.update(_controller.value);
        }

        return Stack(
          children: _raindrops.map((raindrop) => IgnorePointer(
            child: raindrop.build(context),
          )).toList(),
        );
      },
    );
  }
}

class Raindrop {
  final Random _random;
  double x;
  double y;
  double length;
  double speed;
  double opacity;
  final double width;

  Raindrop(this._random) : 
    x = _random.nextDouble() * 100,
    y = _random.nextDouble() * 100,
    length = 5 + _random.nextDouble() * 15,
    speed = 0.01 + _random.nextDouble() * 0.03,
    opacity = 0.3 + _random.nextDouble() * 0.5,
    width = 1 + _random.nextDouble() * 2;

  void update(double animationValue) {
    // 更新雨滴位置
    y += speed * 60; // 调整速度
    
    // 如果雨滴超出屏幕，重置位置
    if (y > 100) {
      y = -10;
      x = _random.nextDouble() * 100;
      length = 5 + _random.nextDouble() * 15;
      speed = 0.01 + _random.nextDouble() * 0.03;
      opacity = 0.3 + _random.nextDouble() * 0.5;
    }
  }

  Widget build(BuildContext context) {
    return Positioned(
      left: x * MediaQuery.of(context).size.width / 100,
      top: y * MediaQuery.of(context).size.height / 100,
      child: Container(
        width: width,
        height: length,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.transparent,
              Colors.blue.withOpacity(opacity),
              Colors.blue.withOpacity(opacity * 0.8),
            ],
          ),
          borderRadius: BorderRadius.circular(width / 2),
        ),
      ),
    );
  }
}
