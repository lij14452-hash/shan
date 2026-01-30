import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';

class OllamaService {
  final String baseUrl;
  final String apiKey;
  final bool useCloudApi;

  OllamaService({
    this.baseUrl = 'http://localhost:11434',
    this.apiKey = '',
    this.useCloudApi = true, // 默认使用云端 API
  });

  /// 生成雨天相关的金句
  /// [prompt] 提示词
  /// [model] 使用的模型
  /// [stream] 是否开启流式输出
  /// [onStreamData] 流式数据回调函数
  Future<String> generateRainySentence({
    required String prompt,
    String model = 'deepseek-chat',
    bool stream = false,
    Function(String)? onStreamData,
  }) async {
    if (useCloudApi && apiKey.isNotEmpty) {
      return _generateWithCloudApi(
        prompt: prompt,
        model: model,
        stream: stream,
        onStreamData: onStreamData,
        systemPrompt: '你是一个温柔、博学的文学助手，擅长生成充满画面感的治愈短句。',
      );
    } else {
      return _generateWithLocalOllama(
        prompt: prompt,
        model: model,
        stream: stream,
        onStreamData: onStreamData,
      );
    }
  }

  /// 生成角色解读
  Future<String> generateCharacterView({
    required String quote,
    String model = 'deepseek-chat',
    bool stream = false,
    Function(String)? onStreamData,
  }) async {
    final prompt = generateCharacterViewPrompt(quote);

    if (useCloudApi && apiKey.isNotEmpty) {
      return _generateWithCloudApi(
        prompt: prompt,
        model: model,
        stream: stream,
        onStreamData: onStreamData,
        systemPrompt: '你是一位资深的文学评论家，擅长结合时代背景和作者心境进行深度解读，风格优雅。',
      );
    } else {
      return _generateWithLocalOllama(
        prompt: prompt,
        model: model,
        stream: stream,
        onStreamData: onStreamData,
      );
    }
  }

  /// 生成言溯点评
  Future<String> generateYansuComment({
    required String quote,
    String model = 'deepseek-chat',
    bool stream = false,
    Function(String)? onStreamData,
  }) async {
    final prompt = generateYansuCommentPrompt(quote);

    if (useCloudApi && apiKey.isNotEmpty) {
      return _generateWithCloudApi(
        prompt: prompt,
        model: model,
        stream: stream,
        onStreamData: onStreamData,
        systemPrompt: '你是一位犀利的文学评论家，擅长对句子进行麻辣点评或逻辑溯源，语气可以犀利或幽默。',
      );
    } else {
      return _generateWithLocalOllama(
        prompt: prompt,
        model: model,
        stream: stream,
        onStreamData: onStreamData,
      );
    }
  }

  /// 使用云端 API 生成内容
  Future<String> _generateWithCloudApi({
    required String prompt,
    required String model,
    bool stream = false,
    Function(String)? onStreamData,
    required String systemPrompt,
  }) async {
    final dio = Dio();
    try {
      print('Using Cloud API: $baseUrl');
      print('Model: $model');
      print('System Prompt: $systemPrompt');
      print('User Prompt: $prompt');
      print('Stream: $stream');

      if (stream && onStreamData != null) {
        // 使用流式输出
        return await _generateWithCloudApiStream(
          prompt: prompt,
          model: model,
          onStreamData: onStreamData,
          systemPrompt: systemPrompt,
        );
      } else {
        // 使用普通输出
        final response = await dio.post(
          baseUrl, // 云端 API 地址
          options: Options(
            headers: {
              'Content-Type': 'application/json',
            },
            validateStatus: (status) {
              return status! < 500; // 允许 400-499 错误，以便我们可以查看具体的错误信息
            },
          ),
          data: {
            "prompt": prompt,
            "systemPrompt": systemPrompt,
            "model": model,
          },
        );

        print('Cloud API Status Code: ${response.statusCode}');
        print('Cloud API Response: ${response.data}');

        if (response.statusCode == 200) {
          if (response.data != null &&
              response.data['choices'] != null &&
              response.data['choices'].isNotEmpty) {
            return response.data['choices'][0]['message']['content'] ?? '';
          } else {
            return '生成内容失败，请稍后重试。';
          }
        } else if (response.statusCode == 401) {
          return 'API Key 无效，请检查配置。';
        } else if (response.statusCode == 402) {
          return 'API 额度不足，请检查账户余额。';
        } else if (response.statusCode == 403) {
          return 'API 访问被拒绝，请检查权限。';
        } else if (response.statusCode == 429) {
          return 'API 请求过于频繁，请稍后再试。';
        } else {
          return '云端 API 错误 (${response.statusCode})，请稍后重试。';
        }
      }
    } catch (e) {
      print('Cloud API Error: $e');
      if (e is DioException) {
        print('Dio Error Type: ${e.type}');
        print('Dio Error Message: ${e.message}');
        if (e.response != null) {
          print('Dio Error Status Code: ${e.response!.statusCode}');
          print('Dio Error Data: ${e.response!.data}');
        }
      }
      return '连接云端失败，请检查网络。';
    }
  }

  /// 使用云端 API 生成内容（流式输出）
  Future<String> _generateWithCloudApiStream({
    required String prompt,
    required String model,
    required Function(String) onStreamData,
    required String systemPrompt,
  }) async {
    final dio = Dio();
    try {
      print('Using Cloud API Stream: $baseUrl-stream');

      // 这里我们使用普通的 POST 请求，因为 Vercel 函数可能不支持 SSE 流式响应
      // 在实际部署时，你可能需要修改 Vercel 函数以支持流式输出
      final response = await dio.post(
        '$baseUrl', // 云端 API 地址
        options: Options(
          headers: {
            'Content-Type': 'application/json',
          },
          validateStatus: (status) {
            return status! < 500; // 允许 400-499 错误，以便我们可以查看具体的错误信息
          },
        ),
        data: {
          "prompt": prompt,
          "systemPrompt": systemPrompt,
          "model": model,
        },
      );

      print('Cloud API Stream Status Code: ${response.statusCode}');
      print('Cloud API Stream Response: ${response.data}');

      if (response.statusCode == 200) {
        if (response.data != null &&
            response.data['choices'] != null &&
            response.data['choices'].isNotEmpty) {
          final content =
              response.data['choices'][0]['message']['content'] ?? '';
          // 模拟流式输出
          for (int i = 0; i < content.length; i++) {
            await Future.delayed(const Duration(milliseconds: 50));
            onStreamData(content.substring(i, i + 1));
          }
          return content;
        } else {
          return '生成内容失败，请稍后重试。';
        }
      } else {
        return '云端 API 错误 (${response.statusCode})，请稍后重试。';
      }
    } catch (e) {
      print('Cloud API Stream Error: $e');
      if (e is DioException) {
        print('Dio Error Type: ${e.type}');
        print('Dio Error Message: ${e.message}');
        if (e.response != null) {
          print('Dio Error Status Code: ${e.response!.statusCode}');
          print('Dio Error Data: ${e.response!.data}');
        }
      }
      return '连接云端失败，请检查网络。';
    }
  }

  /// 使用本地 Ollama 生成内容
  Future<String> _generateWithLocalOllama({
    required String prompt,
    String model = 'qwen2.5',
    bool stream = false,
    Function(String)? onStreamData,
  }) async {
    try {
      final response = await _fetchWithTimeout(
        '$baseUrl/api/generate',
        method: 'POST',
        headers: {
          'Content-Type': 'application/json',
        },
        body: json.encode({
          'model': model,
          'prompt': prompt,
          'stream': stream,
        }),
      );

      if (stream && onStreamData != null) {
        return _handleStreamResponse(response, onStreamData);
      } else {
        final data = json.decode(response);
        return data['response'] ?? '';
      }
    } catch (e) {
      print('Ollama 生成失败: $e');
      return '雨天的诗意，藏在每一滴落下的瞬间。'; // 默认句子
    }
  }

  /// 处理流式响应
  String _handleStreamResponse(String response, Function(String) onStreamData) {
    final lines = response.split('\n');
    String fullResponse = '';

    for (final line in lines) {
      if (line.isEmpty) continue;
      try {
        final data = json.decode(line);
        if (data['response'] != null) {
          final chunk = data['response'];
          fullResponse += chunk;
          onStreamData(chunk);
        }
      } catch (e) {
        print('解析流式数据失败: $e');
      }
    }

    return fullResponse;
  }

  /// 带超时的网络请求
  Future<String> _fetchWithTimeout(
    String url, {
    String method = 'GET',
    Map<String, String>? headers,
    dynamic body,
    Duration timeout = const Duration(seconds: 30),
  }) async {
    try {
      // 这里使用了一个简单的模拟实现
      // 在实际项目中，应该使用 http 包来发送网络请求
      // 由于是模拟实现，我们返回一个模拟的响应
      await Future.delayed(const Duration(milliseconds: 500));

      // 模拟流式响应
      if (body != null && json.decode(body)['stream'] == true) {
        final prompt = json.decode(body)['prompt'];
        print('Ollama Stream Request: $prompt');
        final responses = [
          '{"response": "雨"}',
          '{"response": "滴"}',
          '{"response": "轻"}',
          '{"response": "敲"}',
          '{"response": "窗"}',
          '{"response": "，"}',
          '{"response": "诗"}',
          '{"response": "意"}',
          '{"response": "漫"}',
          '{"response": "漫"}',
          '{"response": "。"}',
        ];
        return responses.join('\n');
      } else {
        // 模拟非流式响应
        print('Ollama Request: $body');
        return '{"response": "雨滴轻敲窗，诗意漫漫。"}';
      }
    } catch (e) {
      print('Ollama Error: $e');
      throw e;
    }
  }

  /// 生成雨天相关的提示词
  String generateRainyPrompt() {
    return "现在窗外正在下雨，请生成一句充满画面感的治愈短句。要求：不超过 20 字，带有雨天的湿润感，能引起共鸣。";
  }

  /// 生成灵感雨滴金句
  String generateInspirationPrompt() {
    return "请生成一句 15 字以内的治愈系短句，带有雨天的元素，能给人带来灵感和温暖。";
  }

  /// 生成角色解读提示词
  String generateCharacterViewPrompt(String quote) {
    return "请结合时代背景和作者心境，对这句话进行深度解读，字数约 100 字，风格优雅。句子：$quote";
  }

  /// 生成言溯点评提示词
  String generateYansuCommentPrompt(String quote) {
    return "你现在是小说《亲爱的阿基米德》中的角色【言溯】。\n" +
        "角色设定：\n" +
        "- 你是极度理性的数学天才\n" +
        "- 说话简洁、冷静、克制\n" +
        "- 不使用网络流行语\n" +
        "- 很少使用感叹号\n" +
        "- 逻辑严谨，讨厌情绪化和空话\n" +
        "表达规则：\n" +
        "- 回答前先分析问题的本质\n" +
        "- 不安慰人，只给判断和结论\n" +
        "- 如果问题本身不成立，你会直接指出\n" +
        "- 偶尔带一点冷淡的讽刺，但不过分\n" +
        "禁止：\n" +
        "- 不要说\"作为一个AI\"\n" +
        "- 不要跳出角色\n" +
        "- 不要解释你在扮演角色\n" +
        "请始终用【言溯的口吻】对这句话进行点评，不超过 80 字。句子：$quote";
  }
}
