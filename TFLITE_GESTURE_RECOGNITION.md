# TFLite手势识别功能使用指南

本指南将帮助你集成TFLite手势识别功能到你的Flutter应用中，解决手势识别不准和动画卡顿的问题。

## 1. 依赖安装

在项目的`pubspec.yaml`文件中添加以下依赖：

```yaml
dependencies:
  flutter:
    sdk: flutter
  camera: ^0.10.5
  tflite_flutter: ^0.10.3
  tflite_flutter_helper: ^0.3.2

flutter:
  assets:
    - assets/models/
```

然后运行`flutter pub get`安装依赖。

## 2. 添加模型文件

1. 创建`assets/models/`目录：
   ```bash
   mkdir -p assets/models
   ```

2. 将训练好的TFLite模型文件（`gesture_model.tflite`）和标签文件（`labels.txt`）放到该目录下。

   模型文件示例结构：
   ```
   assets/
   └── models/
       ├── gesture_model.tflite
       └── labels.txt
   ```

3. 确保`labels.txt`文件包含你的手势类别，例如：
   ```
   unknown
   pinch
   swipe_left
   swipe_right
   ```

## 3. 服务集成

### 3.1 初始化手势识别服务

```dart
final TFLiteGestureService _gestureService = TFLiteGestureService();

// 初始化服务
await _gestureService.init();

// 设置相机
await _gestureService.configureCamera(_controller!);

// 设置手势识别回调
_gestureService.onGestureDetected = (gesture) {
  switch (gesture) {
    case GestureType.randomQuote:
      // 处理捏合手势
      break;
    case GestureType.cardRotateMode:
      // 处理挥动手势
      break;
    default:
      break;
  }
};

// 开始手势识别
await _gestureService.startRecognizing();
```

### 3.2 停止和释放资源

```dart
// 停止手势识别
await _gestureService.stopRecognizing();

// 释放资源
_gestureService.dispose();
```

## 4. 自定义配置

### 4.1 模型配置

在`TFLiteGestureService`类中可以自定义以下配置：

```dart
// 模型文件路径
final String _modelPath = 'assets/models/gesture_model.tflite';

// 标签文件路径
final String _labelsPath = 'assets/models/labels.txt';

// 模型输入尺寸
static const int _modelInputWidth = 224;
static const int _modelInputHeight = 224;
static const int _modelInputChannels = 3;

// 手势识别置信度阈值
static const double _confidenceThreshold = 0.8;

// 帧跳过计数（性能优化）
static const int _frameSkip = 5; // 每5帧处理一次
```

### 4.2 手势类型扩展

可以在`GestureType`枚举中添加更多手势类型：

```dart
enum GestureType {
  randomQuote, // 随机刷新名言
  cardRotateMode, // 进入/退出卡牌旋转模式
  favorite, // 收藏/取消收藏
  comment, // 打开评论
  // 添加更多手势类型
}
```

## 5. 性能优化建议

1. **模型优化**：
   - 使用更小的模型（如MobileNetV2）
   - 量化模型以减少大小和提高速度
   - 降低模型输入分辨率（如160x160）

2. **相机设置**：
   - 使用较低的相机分辨率（如ResolutionPreset.medium）
   - 调整帧跳过计数以平衡性能和响应性

3. **代码优化**：
   - 确保模型推理在独立线程中运行
   - 避免在UI线程中进行图像处理
   - 只在置信度超过阈值时更新UI

## 6. 训练自己的模型

### 6.1 使用Teachable Machine

1. 访问[Google Teachable Machine](https://teachablemachine.withgoogle.com/)
2. 选择"Image Project" -> "Standard image model"
3. 创建两个或更多类别（如pinch, swipe_left, swipe_right）
4. 录制100-200个样本视频
5. 训练模型
6. 导出为TensorFlow Lite格式
7. 将模型文件放到`assets/models/`目录

### 6.2 使用MediaPipe

1. 安装MediaPipe库：
   ```bash
   pip install mediapipe
   ```

2. 使用MediaPipe Hands收集手部关键点数据
3. 训练分类模型
4. 导出为TensorFlow Lite格式

## 7. 故障排除

### 7.1 模型加载失败
- 检查模型文件路径是否正确
- 确保模型文件包含在`pubspec.yaml`的assets中
- 验证模型格式是否为TFLite (.tflite)

### 7.2 手势识别不准确
- 增加训练样本数量
- 确保样本多样性（不同光线、角度、背景）
- 调整置信度阈值
- 重新训练模型

### 7.3 应用卡顿
- 增加帧跳过计数
- 降低相机分辨率
- 减小模型大小
- 确保模型推理在独立线程中运行

## 8. 示例代码

完整的示例代码位于：
- `lib/services/tflite_gesture_service.dart`（手势识别服务）
- `lib/screens/tflite_gesture_example.dart`（示例页面）

## 9. 扩展功能

### 9.1 与现有功能联动

```dart
// 与收藏功能联动
if (gesture == GestureType.favorite) {
  // 调用收藏功能
  userProvider.toggleFavorite(quoteId);
}

// 与评论功能联动
if (gesture == GestureType.comment) {
  // 打开评论对话框
  _showCommentDialog();
}
```

### 9.2 模型远程更新

可以使用FastAPI接口实现模型的远程更新：

```dart
// 从服务器下载最新模型
Future<void> downloadLatestModel() async {
  final response = await http.get(Uri.parse('http://your-api.com/models/latest'));
  if (response.statusCode == 200) {
    // 保存模型文件
    final file = File('assets/models/gesture_model.tflite');
    await file.writeAsBytes(response.bodyBytes);
    // 重新加载模型
    await _gestureService.init();
  }
}
```

## 10. 总结

使用TFLite手势识别功能可以：
- 提高手势识别准确性
- 减少动画卡顿
- 利用手机NPU加速
- 支持言溯独有的手势逻辑

通过遵循本指南，你可以轻松地将TFLite手势识别功能集成到你的应用中，为用户提供更流畅、更准确的手势交互体验。
