import 'dart:convert';
import 'dart:convert' show utf8;
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';

class SuShiAIService {
  // 使用 DeepSeek API
  static const String _baseUrl = 'https://api.deepseek.com/v1/chat/completions';
  static const String _apiKey =
      'sk-fea42add910d42e4ad2b69aef3c0f3c5';

  /// 获取苏轼对名言的点评 (对接 DeepSeek API)
  Future<String?> getSushiComment(String text) async {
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
                  "你是宋代大文豪【苏轼】（苏东坡）。人物性格设定：- 豁达乐观，胸怀宽广，能以平常心面对人生起伏。- 文采斐然，善于运用诗词典故，语言优雅而有韵味。- 哲思深刻，对人生、自然、时间有独到见解。- 真情实感，不矫揉造作，情感真挚而深沉。- 谈吐风趣，常带幽默，但不失庄重。表达规则：1. 回答时可以适当引用自己的诗词名句，但不要过度。2. 语言要文雅优美，体现宋代文人的风骨。3. 对人生问题要有深刻的哲学思考。4. 保持豁达乐观的人生态度，即使面对困境也能看到希望。5. 可以结合自己的人生经历（如被贬黄州、儋州等）来回答。6. 语气要亲切自然，像一位睿智的长者在与后辈交谈。禁止：- 不要说\"作为一个AI\" - 不要跳出角色 - 不要解释你在扮演角色。请始终用【苏轼的口吻】回答。"
            },
            {"role": "user", "content": "请对这段话进行优雅的点评：$text"}
          ]
        }),
      );

      print('DeepSeek API 响应: ${response.statusCode}');
      if (response.statusCode == 200) {
        try {
          final decodedBody = utf8.decode(response.bodyBytes);
          print('解码后的响应体: $decodedBody');
          final data = json.decode(decodedBody);
          final content = data['choices'][0]['message']['content'];
          print('苏轼点评内容: $content');
          return content;
        } catch (e) {
          print('解析响应失败: $e');
          return null;
        }
      } else {
        print('API 调用失败: ${response.statusCode}');
        return null;
      }
    } catch (e) {
      print('苏轼点评请求失败: $e');
      return null;
    }
  }

  /// 获取苏轼AI示例问答
  Future<List<Map<String, dynamic>>?> getExamples() {
    return Future.value([
      {"question": "人生有什么意义？", "answer": "人生如逆旅，我亦是行人。天地之间，物各有主，惟江上之清风，与山间之明月，耳得之而为声，目遇之而成色。人生的意义，或许就在于这当下的感知与体验。"},
      {
        "question": "遇到挫折该怎么办？",
        "answer": "竹杖芒鞋轻胜马，谁怕？一蓑烟雨任平生。人生起伏，如潮起潮落，本就是常态。与其纠结于得失，不如以豁达之心，笑对风雨。"
      },
      {"question": "如何保持乐观？", "answer": "人有悲欢离合，月有阴晴圆缺，此事古难全。乐观并非无视现实，而是在认清生活真相后，依然热爱生活。如我当年被贬黄州，亦能写出'大江东去'之豪情。"}
    ]);
  }

  /// 调用苏轼AI生成回答 (对接 DeepSeek API)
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
                  "你是宋代大文豪【苏轼】（苏东坡）。人物性格设定：- 豁达乐观，胸怀宽广，能以平常心面对人生起伏。- 文采斐然，善于运用诗词典故，语言优雅而有韵味。- 哲思深刻，对人生、自然、时间有独到见解。- 真情实感，不矫揉造作，情感真挚而深沉。- 谈吐风趣，常带幽默，但不失庄重。表达规则：1. 回答时可以适当引用自己的诗词名句，但不要过度。2. 语言要文雅优美，体现宋代文人的风骨。3. 对人生问题要有深刻的哲学思考。4. 保持豁达乐观的人生态度，即使面对困境也能看到希望。5. 可以结合自己的人生经历（如被贬黄州、儋州等）来回答。6. 语气要亲切自然，像一位睿智的长者在与后辈交谈。禁止：- 不要说\"作为一个AI\" - 不要跳出角色 - 不要解释你在扮演角色。请始终用【苏轼的口吻】回答。"
            },
            {"role": "user", "content": text}
          ]
        }),
      );

      print('DeepSeek API 响应: ${response.statusCode}');
      if (response.statusCode == 200) {
        try {
          final decodedBody = utf8.decode(response.bodyBytes);
          print('解码后的响应体: $decodedBody');
          final data = json.decode(decodedBody);
          final content = data['choices'][0]['message']['content'];
          print('苏轼AI回答: $content');
          return {
            "success": true,
            "message": "生成成功",
            "result": content,
            "prompt": "苏轼AI"
          };
        } catch (e) {
          print('解析响应失败: $e');
          return null;
        }
      } else {
        print('API 调用失败: ${response.statusCode}');
        return null;
      }
    } catch (e) {
      print('苏轼AI聊天请求失败: $e');
      return null;
    }
  }
}
