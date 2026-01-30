import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:provider/provider.dart';
import '../providers/ai_content_provider.dart';

class InspirationRaindrop extends StatefulWidget {
  final double size;
  final Offset position;
  final Function(String) onGenerateComplete;

  const InspirationRaindrop({
    super.key,
    required this.size,
    required this.position,
    required this.onGenerateComplete,
  });

  @override
  State<InspirationRaindrop> createState() => _InspirationRaindropState();
}

class _InspirationRaindropState extends State<InspirationRaindrop>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _rotationAnimation;
  late Animation<double> _opacityAnimation;

  bool _isTapped = false;
  bool _isGenerating = false;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      duration: const Duration(seconds: 3),
      vsync: this,
    )..repeat();

    _scaleAnimation = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );

    _rotationAnimation = Tween<double>(begin: 0, end: 2 * pi).animate(
      CurvedAnimation(parent: _controller, curve: Curves.linear),
    );

    _opacityAnimation = Tween<double>(begin: 0.6, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleTap() {
    if (_isTapped || _isGenerating) return;

    setState(() {
      _isTapped = true;
      _isGenerating = true;
    });

    // 停止动画
    _controller.stop();

    // 播放破裂动画
    final burstController = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );

    final burstAnimation = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(parent: burstController, curve: Curves.easeOut),
    );

    burstController.forward().then((_) {
      // 生成 AI 金句
      final aiContentProvider =
          Provider.of<AIContentProvider>(context, listen: false);
      aiContentProvider.generateInspirationSentence(
        onStreamData: (chunk) {
          // 流式输出回调
        },
      ).then((sentence) {
        widget.onGenerateComplete(sentence);
        setState(() {
          _isGenerating = false;
        });
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isTapped) {
      return const SizedBox.shrink();
    }

    return Positioned(
      left: widget.position.dx,
      top: widget.position.dy,
      child: AnimatedBuilder(
        animation: Listenable.merge(
            [_scaleAnimation, _rotationAnimation, _opacityAnimation]),
        builder: (context, child) {
          return Transform(
            transform: Matrix4.identity()
              ..translate(-widget.size / 2, -widget.size / 2)
              ..scale(_scaleAnimation.value)
              ..rotateZ(_rotationAnimation.value),
            alignment: Alignment.center,
            child: Opacity(
              opacity: _opacityAnimation.value,
              child: GestureDetector(
                onTap: _handleTap,
                child: Container(
                  width: widget.size,
                  height: widget.size * 1.5,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: [
                        Colors.yellow.withOpacity(0.8),
                        Colors.orange.withOpacity(0.6),
                      ],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.yellow.withOpacity(0.5),
                        blurRadius: 10,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: Center(
                    child: Icon(
                      Icons.lightbulb_outline,
                      color: Colors.white,
                      size: widget.size * 0.5,
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class InspirationRaindropManager extends StatefulWidget {
  final bool isActive;
  final Function(String) onGenerateComplete;

  const InspirationRaindropManager({
    super.key,
    required this.isActive,
    required this.onGenerateComplete,
  });

  @override
  State<InspirationRaindropManager> createState() =>
      _InspirationRaindropManagerState();
}

class _InspirationRaindropManagerState
    extends State<InspirationRaindropManager> {
  final List<InspirationRaindrop> _raindrops = [];
  final Random _random = Random();
  bool _isInitialized = false;

  @override
  void initState() {
    super.initState();
    if (widget.isActive) {
      _initializeRaindrops();
    }
  }

  @override
  void didUpdateWidget(covariant InspirationRaindropManager oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isActive && !oldWidget.isActive) {
      _initializeRaindrops();
    } else if (!widget.isActive && oldWidget.isActive) {
      _clearRaindrops();
    }
  }

  void _initializeRaindrops() {
    if (_isInitialized) return;

    _isInitialized = true;

    // 延迟初始化，确保获取到正确的屏幕尺寸
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      final size = MediaQuery.of(context).size;

      // 创建 3-5 个灵感雨滴
      final count = _random.nextInt(3) + 3;
      for (int i = 0; i < count; i++) {
        final raindropSize = _random.nextDouble() * 20 + 30;
        final position = Offset(
          _random.nextDouble() * (size.width - raindropSize),
          _random.nextDouble() * (size.height * 0.6),
        );

        setState(() {
          _raindrops.add(InspirationRaindrop(
            size: raindropSize,
            position: position,
            onGenerateComplete: widget.onGenerateComplete,
          ));
        });
      }
    });
  }

  void _clearRaindrops() {
    setState(() {
      _raindrops.clear();
      _isInitialized = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.isActive) {
      return const SizedBox.shrink();
    }

    return Stack(
      children: _raindrops,
    );
  }
}
