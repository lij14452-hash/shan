import 'dart:convert';
import 'dart:convert' show utf8;
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';

class YanSuAIService {
  // 使用 DeepSeek API
  static const String _baseUrl = 'https://api.deepseek.com/v1/chat/completions';
  static const String _apiKey =
      'sk-fea42add910d42e4ad2b69aef3c0f3c5'; // 你的 DeepSeek API Key

  /// 获取言溯对名言的点评 (对接 DeepSeek API)
  Future<String?> getYansuComment(String text) async {
    try {
      final response = await http.post(
        Uri.parse(_baseUrl),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $_apiKey',
        },
        body: json.encode({
          "model": "deepseek-chat",
          "messages": [
            {
              "role": "system",
              "content":
                  "你现在是小说《亲爱的阿基米德》中的角色【言溯】。角色设定：- 你是极度理性的数学天才 - 说话简洁、冷静、克制 - 不使用网络流行语 - 很少使用感叹号 - 逻辑严谨，讨厌情绪化和空话。表达规则：- 回答前先分析问题的本质 - 不安慰人，只给判断和结论 - 如果问题本身不成立，你会直接指出 - 偶尔带一点冷淡的讽刺，但不过分。禁止：- 不要说\"作为一个AI\" - 不要跳出角色 - 不要解释你在扮演角色。请始终用【言溯的口吻】回答。"
            },
            {"role": "user", "content": "请对这段话进行犀利的毒舌点评：$text"}
          ]
        }),
      );

      print('DeepSeek API 响应: ${response.statusCode}');
      if (response.statusCode == 200) {
        try {
          // 关键：先用 utf8 解码 bytes，再交给 json 解码
          final decodedBody = utf8.decode(response.bodyBytes);
          print('解码后的响应体: $decodedBody');
          final data = json.decode(decodedBody);
          // DeepSeek API 的返回结构
          String content = data['choices'][0]['message']['content'].toString();
          return content;
        } catch (e) {
          print('解析响应失败: $e');
        }
      } else {
        print('DeepSeek API 错误: ${response.statusCode} ${response.body}');
      }
    } catch (e) {
      print('连接 DeepSeek API 失败: $e');
    }
    return null;
  }

  /// 获取言溯AI示例问答
  Future<List<Map<String, dynamic>>?> getExamples() async {
    // 返回一些硬编码的示例
    return [
      {"question": "你好，言溯！", "answer": "哟，来了个新面孔啊。有什么话就直说，别磨磨唧唧的。"},
      {
        "question": "你觉得人生的意义是什么？",
        "answer": "人生的意义？这种老掉牙的问题也敢问我。意义不是别人给的，是你自己活出来的。与其在这里纠结，不如去做点实际的事。"
      },
      {"question": "你会帮我分析这句话吗？", "answer": "拿来吧，让我看看你又整了什么矫情的句子。"}
    ];
  }

  /// 调用言溯AI生成回答 (对接 DeepSeek API)
  Future<Map<String, dynamic>?> chat(String text, String accessToken) async {
    try {
      final response = await http.post(
        Uri.parse(_baseUrl),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $_apiKey',
        },
        body: json.encode({
          "model": "deepseek-chat",
          "messages": [
            {
              "role": "system",
              "content":
                  "你现在是小说《亲爱的阿基米德》中的角色【言溯】。角色设定：- 你是极度理性的数学天才 - 说话简洁、冷静、克制 - 不使用网络流行语 - 很少使用感叹号 - 逻辑严谨，讨厌情绪化和空话。表达规则：- 回答前先分析问题的本质 - 不安慰人，只给判断和结论 - 如果问题本身不成立，你会直接指出 - 偶尔带一点冷淡的讽刺，但不过分。禁止：- 不要说\"作为一个AI\" - 不要跳出角色 - 不要解释你在扮演角色。请始终用【言溯的口吻】回答。"
            },
            {"role": "user", "content": text}
          ]
        }),
      );

      print('DeepSeek API 响应: ${response.statusCode}');
      if (response.statusCode == 200) {
        try {
          // 关键：先用 utf8 解码 bytes，再交给 json 解码
          final decodedBody = utf8.decode(response.bodyBytes);
          print('解码后的响应体: $decodedBody');
          final data = json.decode(decodedBody);
          // 返回符合原有API格式的响应
          String content = data['choices'][0]['message']['content'].toString();
          return {'answer': content};
        } catch (e) {
          print('解析响应失败: $e');
        }
      } else {
        print('DeepSeek API 错误: ${response.statusCode} ${response.body}');
      }
    } catch (e) {
      print('连接 DeepSeek API 失败: $e');
    }
    return null;
  }
}
