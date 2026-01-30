import 'dart:async';
import 'dart:math';
import 'dart:typed_data';
import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// 手势类型枚举
enum GestureType {
  randomQuote, // 随机刷新名言
  cardRotateMode, // 进入/退出卡牌旋转模式
  nextQuote, // 下一条名言（保留兼容）
  previousQuote, // 上一条名言（保留兼容）
  favorite, // 收藏/取消收藏（保留兼容）
  comment, // 打开评论（保留兼容）
  characterView, // 打开角色解读（保留兼容）
  unknown // 未知手势
}

/// 手势方向枚举
enum SwipeDirection {
  left, // 向左
  right, // 向右
  up, // 向上
  down, // 向下
  unknown // 未知
}

/// 手势识别服务
class GestureRecognitionService {
  late CameraController _controller;
  bool _isRunning = false;
  bool _isInitialized = false;
  bool _isProcessing = false; // 防止处理过载

  // 性能优化：帧跳过计数
  int _frameCount = 0;
  static const int _frameSkip = 3; // 每3帧处理一次，减少计算量
  static const int _processInterval = 200; // 处理间隔（毫秒），约5帧/秒

  // 帧间差分法需要的上一帧数据
  Uint8List? _lastFrameBytes;

  Function(GestureType)? onGestureDetected;
  int _lastGestureTime = 0;
  static const int _gestureCooldown = 800; // 手势识别冷却时间（毫秒）

  // 捏合动作检测变量（基于亮度变化）
  List<double> _brightnessHistory = [];
  bool _pinchTriggered = false;
  static const int _brightnessHistorySize = 10; // 亮度历史记录数量
  static const double _brightnessChangeThreshold = 0.2; // 亮度变化阈值

  // 挥动动作检测变量
  List<double> _motionHistory = [];
  List<int> _timestamps = [];
  static const int _motionHistorySize = 8; // 保持最近8个点用于分析
  static const double _motionDistanceThreshold = 50.0; // 运动的最小变化阈值
  static const int _motionTimeThreshold = 500; // 运动的最大时间阈值（毫秒）
  static const double _motionSpeedThreshold = 0.1; // 运动的最小速度阈值

  /// 初始化相机和手势识别器
  Future<void> init() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        throw Exception('没有可用的相机');
      }

      // 使用前置摄像头
      final frontCamera = cameras.firstWhere(
        (camera) => camera.lensDirection == CameraLensDirection.front,
        orElse: () => cameras.first,
      );

      _controller = CameraController(
        frontCamera,
        ResolutionPreset.medium, // 使用中等分辨率以平衡性能和质量
        enableAudio: false,
      );

      await _controller.initialize();
      _isInitialized = true;
    } catch (e) {
      print('手势识别服务初始化失败: $e');
      rethrow;
    }
  }

  /// 开始手势识别
  Future<void> startRecognizing() async {
    if (!_isInitialized || _isRunning) return;
    _isRunning = true;

    // 检查相机是否支持图像流
    if (_controller.value.isInitialized &&
        _controller.supportsImageStreaming()) {
      _controller.startImageStream((CameraImage image) {
        // 异步处理图像，避免阻塞主线程
        _processImage(image);
      });
    }
  }

  /// 停止手势识别
  Future<void> stopRecognizing() async {
    if (!_isRunning) return;
    _isRunning = false;

    // 停止图像流
    if (_controller.supportsImageStreaming() &&
        _controller.value.isStreamingImages) {
      await _controller.stopImageStream();
    }

    // 清空历史数据
    _clearGestureHistory();
  }

  /// 暂停手势识别（保持状态但停止处理图像）
  Future<void> pause() async {
    if (!_isRunning) return;

    // 停止图像流但保持_isRunning状态
    if (_controller.supportsImageStreaming() &&
        _controller.value.isStreamingImages) {
      await _controller.stopImageStream();
    }
  }

  /// 恢复手势识别
  Future<void> resume() async {
    if (!_isRunning) return;

    // 重新启动图像流
    if (_controller.supportsImageStreaming() &&
        !_controller.value.isStreamingImages) {
      _controller.startImageStream((CameraImage image) {
        _processImage(image);
      });
    }
  }

  /// 处理相机图像并识别手势
  void _processImage(CameraImage image) {
    // 防止处理过载
    if (_isProcessing) {
      return;
    }

    // 帧跳过优化：每_n帧处理一次
    _frameCount++;
    if (_frameCount % _frameSkip != 0) {
      return;
    }

    // 降低处理频率到约5帧/秒，给3D动画留出CPU空间
    final now = DateTime.now().millisecondsSinceEpoch;
    if (now - _lastGestureTime < _processInterval) {
      return;
    }

    // 添加冷却时间，避免频繁触发相同手势
    if (now - _lastGestureTime < _gestureCooldown) {
      return;
    }

    _isProcessing = true;

    // 开启微任务处理，避免阻塞当前UI绘制帧
    Future.microtask(() {
      try {
        // 获取当前帧数据
        final plane = image.planes[0];
        final currentBytes = plane.bytes;

        // 检测亮度变化（捏合动作）
        final brightness = _calculateImageBrightness(image);
        _detectPinchGesture(brightness, now);

        // 检测帧间差分（挥动手势）
        if (_lastFrameBytes != null) {
          final motionValue =
              _calculateFrameDifference(currentBytes, _lastFrameBytes!);
          _detectSwipeGesture(motionValue, now);
        }

        // 保存当前帧作为下一帧的参考
        _lastFrameBytes = Uint8List.fromList(currentBytes);
      } catch (e) {
        print('图像处理错误: $e');
      } finally {
        _isProcessing = false;
      }
    });
  }

  /// 计算图像亮度
  double _calculateImageBrightness(CameraImage image) {
    try {
      // 获取YUV图像的亮度通道
      final plane = image.planes[0];
      final bytes = plane.bytes;

      // 计算平均亮度（采样计算，避免处理所有像素）
      int sum = 0;
      int count = 0;
      // 加大采样步长，只采样200个点，减少计算量
      final step = bytes.length ~/ 200;

      for (int i = 0; i < bytes.length; i += step) {
        sum += bytes[i];
        count++;
      }

      // 归一化到0-1范围
      return (sum / count) / 255.0;
    } catch (e) {
      print('计算亮度错误: $e');
      return 0.5; // 默认中间亮度
    }
  }

  /// 计算帧间差分（用于检测挥动手势）
  double _calculateFrameDifference(
      Uint8List currentBytes, Uint8List lastBytes) {
    try {
      // 确保两帧数据长度相同
      if (currentBytes.length != lastBytes.length) {
        return 0.0;
      }

      // 计算两帧之间的差异
      double diff = 0;
      int sampleCount = 200; // 只采样200个点
      int stride = currentBytes.length ~/ sampleCount;

      for (int i = 0; i < currentBytes.length; i += stride) {
        diff += (currentBytes[i] - lastBytes[i]).abs();
      }

      // 计算平均差异并归一化到0-1范围
      double motionFactor = diff / sampleCount / 255.0;
      return motionFactor;
    } catch (e) {
      print('计算帧间差分错误: $e');
      return 0.0;
    }
  }

  /// 检测捏合手势（基于亮度快速变化）
  void _detectPinchGesture(double brightness, int timestamp) {
    // 添加到亮度历史记录
    _brightnessHistory.add(brightness);

    // 保持历史记录大小
    if (_brightnessHistory.length > _brightnessHistorySize) {
      _brightnessHistory.removeAt(0);
    }

    if (kDebugMode) {
      print('亮度值: $brightness, 历史记录长度: ${_brightnessHistory.length}');
    }

    // 只有当有足够的历史记录时才检测
    if (_brightnessHistory.length == _brightnessHistorySize &&
        !_pinchTriggered) {
      // 计算亮度变化率
      final firstHalf =
          _brightnessHistory.sublist(0, _brightnessHistorySize ~/ 2);
      final secondHalf =
          _brightnessHistory.sublist(_brightnessHistorySize ~/ 2);

      final firstAvg = firstHalf.reduce((a, b) => a + b) / firstHalf.length;
      final secondAvg = secondHalf.reduce((a, b) => a + b) / secondHalf.length;

      final brightnessChange = (secondAvg - firstAvg).abs();

      if (kDebugMode) {
        print('亮度变化: $brightnessChange, 阈值: $_brightnessChangeThreshold');
      }

      // 如果亮度快速变化（捏合动作）
      if (brightnessChange > _brightnessChangeThreshold) {
        _pinchTriggered = true;
        _lastGestureTime = DateTime.now().millisecondsSinceEpoch;
        onGestureDetected?.call(GestureType.randomQuote);

        // 清空历史记录，等待下一次捏合
        _brightnessHistory.clear();
      }
    }

    // 如果亮度变化很小，重置触发状态（手张开）
    if (_brightnessHistory.length > 3) {
      final recentBrightness =
          _brightnessHistory.sublist(_brightnessHistory.length - 3);
      final maxBrightness = recentBrightness.reduce((a, b) => a > b ? a : b);
      final minBrightness = recentBrightness.reduce((a, b) => a < b ? a : b);

      if ((maxBrightness - minBrightness) < _brightnessChangeThreshold / 2) {
        _pinchTriggered = false;
      }
    }
  }

  /// 检测挥动手势（基于帧间差分）
  void _detectSwipeGesture(double motionValue, int timestamp) {
    if (kDebugMode) {
      print('运动值: $motionValue');
    }

    // 帧间差分法：直接使用motionValue判断是否有挥动手势
    // 由于motionValue已经是两帧之间的差异值，越大表示运动越剧烈
    const motionThreshold = 0.2; // 调整阈值以适应实际情况

    if (motionValue > motionThreshold) {
      // 检测到挥动手势
      final direction = SwipeDirection.right; // 简化版：默认向右挥动
      _triggerSwipeGesture(direction);

      // 清空历史数据，避免重复触发
      _clearSwipeHistory();
    }
  }

  /// 根据挥动方向触发手势
  void _triggerSwipeGesture(SwipeDirection direction) {
    _lastGestureTime = DateTime.now().millisecondsSinceEpoch;

    switch (direction) {
      case SwipeDirection.right:
        // 向右挥动 - 进入卡牌旋转模式
        onGestureDetected?.call(GestureType.cardRotateMode);
        break;
      case SwipeDirection.left:
        // 向左挥动 - 可以扩展其他功能
        // onGestureDetected?.call(GestureType.previousQuote);
        break;
      case SwipeDirection.up:
        // 向上挥动 - 可以扩展其他功能
        // onGestureDetected?.call(GestureType.nextQuote);
        break;
      case SwipeDirection.down:
        // 向下挥动 - 可以扩展其他功能
        break;
      case SwipeDirection.unknown:
      default:
        break;
    }
  }

  /// 清空挥动历史数据
  void _clearSwipeHistory() {
    _motionHistory.clear();
    _timestamps.clear();
  }

  /// 清空所有手势历史数据
  void _clearGestureHistory() {
    _clearSwipeHistory();
    _brightnessHistory.clear();
    _pinchTriggered = false;
    _lastFrameBytes = null; // 清空上一帧数据，避免内存泄漏
  }

  /// 获取相机预览
  Widget getCameraPreview() {
    if (!_isInitialized) {
      return const Center(child: CircularProgressIndicator());
    }

    return CameraPreview(
      _controller,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white, width: 2),
        ),
      ),
    );
  }

  /// 释放资源
  Future<void> dispose() async {
    if (_isRunning) {
      await stopRecognizing();
    }
    if (_isInitialized) {
      await _controller.dispose();
      _isInitialized = false;
    }
  }

  /// 获取手势识别状态
  bool get isRunning => _isRunning;

  /// 获取初始化状态
  bool get isInitialized => _isInitialized;
}
