import 'dart:math';
import 'package:flutter/material.dart';

class PremiumRainWrapper extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // 建议背景放一个深蓝/深灰色调的图片
        Container(color: const Color(0xFF0F172A)),
        const DynamicRain(count: 60), // 前景雨，较亮
        const DynamicRain(count: 40, isBackground: true), // 背景雨，较暗较小
      ],
    );
  }
}

class DynamicRain extends StatefulWidget {
  final int count;
  final bool isBackground;

  const DynamicRain({this.count = 50, this.isBackground = false});

  @override
  _DynamicRainState createState() => _DynamicRainState();
}

class _DynamicRainState extends State<DynamicRain> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late List<DropModel> _drops;
  final Random _random = Random();

  @override
  void initState() {
    super.initState();
    _drops = List.generate(widget.count, (index) => _createDrop());
    _controller = AnimationController(vsync: this, duration: const Duration(seconds: 1))
      ..addListener(_updateDrops)
      ..repeat();
  }

  DropModel _createDrop() {
    return DropModel(
      x: _random.nextDouble(),
      y: _random.nextDouble() * 2 - 1, // 初始位置分散开
      speed: widget.isBackground ? 0.015 + _random.nextDouble() * 0.01 : 0.03 + _random.nextDouble() * 0.02,
      length: widget.isBackground ? 10.0 : 25.0,
      opacity: widget.isBackground ? 0.1 : 0.3,
    );
  }

  void _updateDrops() {
    setState(() {
      for (var drop in _drops) {
        drop.y += drop.speed;
        if (drop.y > 1.1) {
          drop.y = -0.1;
          drop.x = _random.nextDouble();
        }
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: RainPainter(drops: _drops),
      size: Size.infinite,
    );
  }
}

class DropModel {
  double x, y, speed, length, opacity;
  DropModel({required this.x, required this.y, required this.speed, required this.length, required this.opacity});
}

class RainPainter extends CustomPainter {
  final List<DropModel> drops;
  RainPainter({required this.drops});

  @override
  void paint(Canvas canvas, Size size) {
    for (var drop in drops) {
      final double startX = drop.x * size.width;
      final double startY = drop.y * size.height;
      
      // 这里的斜度设置为 x+2，营造一种微风吹拂的感觉
      final Paint paint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white.withOpacity(0),
            Colors.white.withOpacity(drop.opacity),
          ],
        ).createShader(Rect.fromLTWH(startX, startY, 2, drop.length))
        ..strokeWidth = drop.opacity * 5 // 越亮的雨滴稍微粗一点
        ..strokeCap = StrokeCap.round;

      canvas.drawLine(
        Offset(startX, startY),
        Offset(startX + 2, startY + drop.length),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
