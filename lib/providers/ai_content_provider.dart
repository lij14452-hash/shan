import 'package:flutter/material.dart';
import '../services/ollama_service.dart';
import '../services/yan_su_ai_service.dart';

class AIContentProvider extends ChangeNotifier {
  final OllamaService _ollamaService = OllamaService(
    baseUrl: 'https://my-ai-proxy.vercel.app/api/chat',
    useCloudApi: true,
  );

  final YanSuAIService _yanSuAIService = YanSuAIService();

  String _rainySentence = '';
  bool _isGenerating = false;
  String _errorMessage = '';

  // 获取雨天金句
  String get rainySentence => _rainySentence;

  // 获取生成状态
  bool get isGenerating => _isGenerating;

  // 获取错误信息
  String get errorMessage => _errorMessage;

  /// 生成雨天金句
  /// [onStreamData] 流式数据回调函数
  Future<void> generateRainySentence({Function(String)? onStreamData}) async {
    setState(() {
      _isGenerating = true;
      _errorMessage = '';
    });

    try {
      final prompt = _ollamaService.generateRainyPrompt();
      final sentence = await _ollamaService.generateRainySentence(
        prompt: prompt,
        stream: onStreamData != null,
        onStreamData: onStreamData,
      );

      setState(() {
        _rainySentence = sentence;
        _isGenerating = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = '生成金句失败: $e';
        _isGenerating = false;
        // 使用默认句子
        _rainySentence = '雨落心宁，万物归寂。';
      });
    }
  }

  /// 生成灵感雨滴金句
  /// [onStreamData] 流式数据回调函数
  Future<String> generateInspirationSentence(
      {Function(String)? onStreamData}) async {
    try {
      final prompt = _ollamaService.generateInspirationPrompt();
      final sentence = await _ollamaService.generateRainySentence(
        prompt: prompt,
        stream: onStreamData != null,
        onStreamData: onStreamData,
      );

      return sentence;
    } catch (e) {
      print('生成灵感金句失败: $e');
      return '雨天的灵感，如泉涌般涌现。'; // 默认句子
    }
  }

  /// 生成角色解读
  /// [quote] 要解读的句子
  /// [onStreamData] 流式数据回调函数
  Future<String> generateCharacterView(
      {required String quote, Function(String)? onStreamData}) async {
    try {
      final sentence = await _ollamaService.generateCharacterView(
        quote: quote,
        stream: onStreamData != null,
        onStreamData: onStreamData,
      );

      return sentence;
    } catch (e) {
      print('生成角色解读失败: $e');
      return '从文学角度来看，这句话蕴含着深刻的人生哲理，值得我们细细品味。'; // 默认解读
    }
  }

  /// 生成言溯点评
  /// [quote] 要点评的句子
  /// [onStreamData] 流式数据回调函数
  Future<String> generateYansuComment(
      {required String quote, Function(String)? onStreamData}) async {
    try {
      final sentence = await _yanSuAIService.getYansuComment(quote);
      if (sentence != null) {
        print('获取言溯点评成功: $sentence');
        // 如果提供了流式数据回调，调用它
        if (onStreamData != null) {
          onStreamData(sentence);
        }
        return sentence;
      } else {
        final defaultComment = '言溯不想理你。';
        print('获取言溯点评失败: 返回默认点评');
        // 如果提供了流式数据回调，调用它
        if (onStreamData != null) {
          onStreamData(defaultComment);
        }
        return defaultComment;
      }
    } catch (e) {
      print('生成言溯点评失败: $e');
      final errorComment = '言溯不想理你。';
      // 如果提供了流式数据回调，调用它
      if (onStreamData != null) {
        onStreamData(errorComment);
      }
      return errorComment;
    }
  }

  // 设置状态并通知监听器
  void setState(VoidCallback callback) {
    callback();
    notifyListeners();
  }
}
