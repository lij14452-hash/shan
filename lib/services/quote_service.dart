import 'dart:convert';
import 'dart:async';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../models/quote.dart';
import '../services/user_service.dart';
import '../services/database_service.dart';
import '../types/quote_id.dart';

class QuoteService {
  static final QuoteService _instance = QuoteService._internal();
  factory QuoteService() => _instance;
  QuoteService._internal();

  final Random _random = Random();
  final Set<String> _processedTexts = {}; // 内存去重池

  // API 列表：混合电影、诗词和综合一言
  final List<String> _apiPool = [
    'https://v1.hitokoto.cn?c=h', // 一言 - 电影分类
    'https://v1.hitokoto.cn?c=d', // 一言 - 文学分类
    'https://v2.jinrishici.com/one.json', // 今日诗词 API
  ];

  // 缓存配置
  static const int MIN_CACHE_SIZE = 15;
  static const int TARGET_CACHE_SIZE = 40;

  /// ---------------------------------------------------------
  /// 核心抓取逻辑：多源混合 + 强制解码 + 去重
  /// ---------------------------------------------------------
  Future<Quote?> fetchMixedQuote() async {
    // 随机选一个 API 源
    final url = _apiPool[_random.nextInt(_apiPool.length)];

    try {
      final response =
          await http.get(Uri.parse(url)).timeout(const Duration(seconds: 4));

      if (response.statusCode == 200) {
        // 【关键】强制 UTF-8 解码字节流，防止乱码
        final String decodedBody = utf8.decode(response.bodyBytes);
        final Map<String, dynamic> data = json.decode(decodedBody);

        String text = "";
        String author = "佚名";
        String source = "未知";

        // 根据不同 API 格式解析
        if (url.contains('jinrishici')) {
          text = data['data']['content'] ?? "";
          author = data['data']['origin']['author'] ?? "佚名";
          source = data['data']['origin']['title'] ?? "今日诗词";
        } else {
          // 一言格式
          text = data['hitokoto'] ?? "";
          author = data['from_who'] ?? "未知";
          source = data['from'] ?? "一言";
        }

        // 内存级去重：如果本次运行已经出现过，则放弃
        if (_processedTexts.contains(text) || text.isEmpty) return null;
        _processedTexts.add(text);

        return Quote(
          id: DateTime.now().millisecondsSinceEpoch + _random.nextInt(1000),
          text: text,
          author: author,
          source: source,
          category: url.contains('c=h') ? '电影台词' : '人生感悟',
          priority: 1,
        );
      }
    } catch (e) {
      if (kDebugMode) print('API 请求失败 ($url): $e');
    }
    return null;
  }

  /// ---------------------------------------------------------
  /// 缓存管理逻辑
  /// ---------------------------------------------------------

  Future<void> preloadCache() async {
    try {
      final dbService = DatabaseService();
      await dbService.init();
      final int currentCount = await dbService.getQuoteCount() ?? 0;

      if (currentCount < TARGET_CACHE_SIZE) {
        int needToLoad = TARGET_CACHE_SIZE - currentCount;
        print('正在预加载 $needToLoad 条新句子...');

        for (int i = 0; i < needToLoad; i++) {
          final quote = await fetchMixedQuote();
          if (quote != null) {
            // 插入时会自动去重，所以这里直接调用即可
            await dbService.insertQuote(quote);
          }
          // 稍微延迟，防止被 API 封禁
          await Future.delayed(const Duration(milliseconds: 300));
        }
      }
    } catch (e) {
      if (kDebugMode) print('预加载失败: $e');
    }
  }

  // 获取所有名言（优先本地，本地不足则补充）
  Future<List<Quote>> getAllQuotes() async {
    try {
      final dbService = DatabaseService();
      await dbService.init();
      List<Quote> localQuotes = await dbService.getAllQuotes();

      // 如果本地太少，立即补充几条并返回
      if (localQuotes.length < MIN_CACHE_SIZE) {
        print('本地数据不足，正在补充内容...');
        await preloadCache();
        localQuotes = await dbService.getAllQuotes();
      }

      // 过滤掉乱码数据
      localQuotes = localQuotes.where((quote) {
        // 检查是否包含乱码字符（通常是无法识别的UTF-8序列）
        final text = quote.text;
        final hasValidText = text.isNotEmpty && !text.contains(RegExp(r'[\x00-\x1F\x7F-\xFF]'));
        return hasValidText;
      }).toList();

      // 随机打乱展示，避免每次进来看到的一样
      localQuotes.shuffle();
      return localQuotes;
    } catch (e) {
      if (kDebugMode) print('获取数据失败: $e');
      return [];
    }
  }

  // 获取随机名言
  Future<Quote?> getRandomQuote() async {
    try {
      final dbService = DatabaseService();
      await dbService.init();
      final quotes = await dbService.getAllQuotes();

      if (quotes.isNotEmpty) {
        // 异步检查缓存
        if (quotes.length < MIN_CACHE_SIZE) {
          scheduleMicrotask(() => preloadCache());
        }
        return quotes[_random.nextInt(quotes.length)];
      }

      // 如果本地完全没有，紧急请求一条
      return await fetchMixedQuote();
    } catch (e) {
      return null;
    }
  }

  // 根据 ID 获取（通常用于分享页或详情页）
  Future<Quote?> getQuoteById(int id) async {
    try {
      final dbService = DatabaseService();
      await dbService.init();
      final quote = await dbService.getQuoteById(QuoteId.fromInt(id));
      if (quote != null) return quote;

      // 如果本地 ID 找不到（比如清理了缓存），重新拿一条新的顶替
      return await getRandomQuote();
    } catch (e) {
      return null;
    }
  }

  /// ---------------------------------------------------------
  /// 辅助工具
  /// ---------------------------------------------------------

  // 搜索功能
  Future<List<Quote>> searchQuotes(String query) async {
    try {
      final dbService = DatabaseService();
      await dbService.init();
      return await dbService.searchQuotes(query);
    } catch (e) {
      return [];
    }
  }

  // 从hitokoto API获取句子
  Future<Quote?> getHitokotoQuote() async {
    return await fetchMixedQuote();
  }
}
