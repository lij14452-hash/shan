import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import '../services/tflite_gesture_service.dart';

class TFLiteGestureExample extends StatefulWidget {
  const TFLiteGestureExample({super.key});

  @override
  State<TFLiteGestureExample> createState() => _TFLiteGestureExampleState();
}

class _TFLiteGestureExampleState extends State<TFLiteGestureExample> {
  CameraController? _controller;
  List<CameraDescription>? _cameras;
  bool _isCameraInitialized = false;
  final TFLiteGestureService _gestureService = TFLiteGestureService();
  String _gestureResult = '等待手势识别...';

  @override
  void initState() {
    super.initState();
    _initializeCamera();
    _initializeGestureService();
  }

  @override
  void dispose() {
    _controller?.dispose();
    _gestureService.dispose();
    super.dispose();
  }

  /// 初始化相机
  Future<void> _initializeCamera() async {
    try {
      // 获取可用相机
      _cameras = await availableCameras();
      
      // 使用前置摄像头
      final frontCamera = _cameras?.firstWhere(
        (camera) => camera.lensDirection == CameraLensDirection.front,
        orElse: () => _cameras![0],
      );
      
      // 初始化相机控制器
      _controller = CameraController(
        frontCamera!, 
        ResolutionPreset.medium, // 使用中等分辨率
      );
      
      // 初始化相机
      await _controller!.initialize();
      
      setState(() {
        _isCameraInitialized = true;
      });
      
      // 配置手势识别服务的相机
      await _gestureService.configureCamera(_controller!);
      
      // 开始手势识别
      await _gestureService.startRecognizing();
    } catch (e) {
      print('相机初始化失败: $e');
    }
  }

  /// 初始化手势识别服务
  Future<void> _initializeGestureService() async {
    try {
      // 初始化手势识别服务
      await _gestureService.init();
      
      // 设置手势识别回调
      _gestureService.onGestureDetected = (gesture) {
        setState(() {
          switch (gesture) {
            case GestureType.randomQuote:
              _gestureResult = '识别到捏合手势 - 随机刷新名言';
              // 这里可以添加随机刷新名言的逻辑
              break;
            case GestureType.cardRotateMode:
              _gestureResult = '识别到挥动手势 - 进入/退出卡牌旋转模式';
              // 这里可以添加进入/退出卡牌旋转模式的逻辑
              break;
            default:
              _gestureResult = '未识别到手势';
          }
        });
      };
    } catch (e) {
      print('手势识别服务初始化失败: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('TFLite手势识别示例'),
      ),
      body: Column(
        children: [
          // 相机预览
          if (_isCameraInitialized && _controller != null)
            Expanded(
              child: CameraPreview(_controller!),
            )
          else
            const Expanded(
              child: Center(
                child: CircularProgressIndicator(),
              ),
            ),
          
          // 手势识别结果
          Container(
            padding: const EdgeInsets.all(16.0),
            child: Text(
              _gestureResult,
              style: const TextStyle(
                fontSize: 18.0,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
          ),
          
          // 操作按钮
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                ElevatedButton(
                  onPressed: () async {
                    if (_isCameraInitialized && _controller != null) {
                      await _gestureService.startRecognizing();
                      setState(() {
                        _gestureResult = '开始手势识别...';
                      });
                    }
                  },
                  child: const Text('开始识别'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    await _gestureService.stopRecognizing();
                    setState(() {
                      _gestureResult = '已停止手势识别';
                    });
                  },
                  child: const Text('停止识别'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
