import 'dart:convert';
import 'dart:math';
import 'package:http/http.dart' as http;

class SentenceService {
  // 定义分类对应的 API 池
  final Map<String, List<String>> _categoryApiPool = {
    '诗词': [
      'https://v2.jinrishici.com/one.json',
    ],
    '二次元': [
      'https://v1.hitokoto.cn?c=b', // b 表示二次元分类
      'https://v1.hitokoto.cn?c=c', // c 表示哲学分类，也适合二次元
    ],
    '哲学': [
      'https://v1.hitokoto.cn?c=c', // c 表示哲学分类
      'https://v1.hitokoto.cn?c=f', // f 表示名言分类
    ],
    '双语': [
      'http://open.iciba.com/dsapi/', // 金山词霸自带英文和中文
    ],
  };

  Future<Map<String, String>> fetchSpecialSentence(
      [String category = '诗词']) async {
    // 获取对应分类的 API 池
    final apiPool = _categoryApiPool[category] ?? _categoryApiPool['诗词']!;

    // 随机选一个源
    String url = apiPool[Random().nextInt(apiPool.length)];

    try {
      final response = await http.get(
        Uri.parse(url),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json; charset=utf-8',
        },
      ).timeout(const Duration(seconds: 3));

      if (response.statusCode == 200) {
        // 使用 utf8.decode 解决乱码
        var data = jsonDecode(utf8.decode(response.bodyBytes));

        // 针对不同 API 进行字段适配
        if (url.contains('hitokoto')) {
          return {
            'content': data['hitokoto'],
            'from': data['from'] ?? data['from_who'] ?? '未知'
          };
        } else if (url.contains('jinrishici')) {
          return {
            'content': data['data']['content'],
            'from': data['data']['origin']['title']
          };
        } else if (url.contains('iciba')) {
          // 金山词霸自带英文和中文，非常适合丰富页面内容
          return {
            'content': data['content'],
            'from': '每日英语',
            'note': data['note']
          };
        }
      }
    } catch (e) {
      print('获取特殊句子失败: $e');
      return {'content': '窗外雨声潺潺，不如读句暖心。', 'from': '言溯'};
    }
    return {'content': '偶遇佳句，静候缘分。', 'from': '言溯'};
  }
}
