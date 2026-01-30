import 'dart:math';
import 'package:flutter/foundation.dart';
import '../models/quote.dart';
import '../services/quote_service.dart';
import '../services/database_service.dart';

class QuoteProvider extends ChangeNotifier {
  final List<Quote> _allQuotes = [];
  List<Quote> _filteredQuotes = [];

  bool _initialized = false;
  bool _isLoading = false;

  int _currentIndex = 0;
  String _searchQuery = '';
  String _selectedCategory = '全部';
  List<String> _categories = [];

  final QuoteService _quoteService = QuoteService();

  // ===== 对外暴露 =====
  bool get isLoading => _isLoading;
  bool get isReady => _initialized;

  // 获取当前显示的名言
  List<Quote> get _currentQuotes =>
      _filteredQuotes.isNotEmpty ? _filteredQuotes : _allQuotes;

  Quote get currentQuote {
    if (_currentQuotes.isEmpty) {
      return Quote.empty();
    }
    if (_currentIndex >= _currentQuotes.length) {
      _currentIndex = 0;
    }
    return _currentQuotes[_currentIndex];
  }

  List<String> get categories => ['全部', ..._categories];
  String get selectedCategory => _selectedCategory;

  // 获取所有quotes（用于句子列表屏幕）
  List<Quote> get allQuotes => _currentQuotes;

  // ===== 初始化（只执行一次）=====
  Future<void> init() async {
    print('QuoteProvider.init() called');
    if (_initialized) {
      print('QuoteProvider already initialized, returning');
      return;
    }

    _isLoading = true;
    notifyListeners();
    print('QuoteProvider.isLoading set to true');

    await _loadQuotes();

    print('QuoteProvider._loadQuotes() completed');
    print('Total quotes loaded: ${_allQuotes.length}');
    print('Current index: $_currentIndex');
    print('Current quote: ${currentQuote.text}');

    _initialized = true;
    _isLoading = false;
    notifyListeners();
    print('QuoteProvider initialization completed');
  }

  // ===== 实际加载逻辑 =====
  Future<void> _loadQuotes() async {
    try {
      // 从后端API加载数据
      print('Loading quotes from backend API...');
      final allQuotes = await _quoteService.getAllQuotes();
      print('Quotes loaded from API: ${allQuotes.length}');
      if (allQuotes.isNotEmpty) {
        print('First quote: ${allQuotes.first.text}');
      }

      // 去重后添加到列表
      final uniqueQuotes = _removeDuplicates(allQuotes);
      print('Unique quotes after deduplication: ${uniqueQuotes.length}');
      _allQuotes.addAll(uniqueQuotes);
      print('Total quotes in provider: ${_allQuotes.length}');

      // 如果API中没有名言，添加一些默认数据
      if (_allQuotes.isEmpty) {
        print('No quotes found in API, adding default quotes...');
        _addDefaultQuotes();
      }

      await _extractCategories();
      print('Categories extracted: ${_categories.length}');

      _applyFilters();
      print('Filters applied, filtered quotes: ${_filteredQuotes.length}');

      _shuffleQuotes();
      print('Quotes shuffled, current index: $_currentIndex');
    } catch (e) {
      if (kDebugMode) {
        print('Error loading quotes: $e');
        // 打印完整的错误信息
        e.toString();
        // 如果发生错误，添加默认名言
        print('Adding default quotes due to error...');
        _addDefaultQuotes();
      }
    }
  }

  // 去重方法
  List<Quote> _removeDuplicates(List<Quote> quotes) {
    final seenTexts = <String>{};
    final uniqueQuotes = <Quote>[];

    for (final quote in quotes) {
      if (!seenTexts.contains(quote.text)) {
        seenTexts.add(quote.text);
        uniqueQuotes.add(quote);
      }
    }

    return uniqueQuotes;
  }

  // 添加默认名言
  void _addDefaultQuotes() {
    _allQuotes.addAll([
      Quote(
        id: 1,
        text: '人生没有彩排，每一天都是现场直播。',
        author: '未知',
        source: '网络格言',
        category: '人生感悟',
        tags: ['人生', '现实', '珍惜'],
        priority: 3,
      ),
      Quote(
        id: 2,
        text: '心若不动，风又奈何；你若不伤，岁月无恙。',
        author: '未知',
        source: '网络格言',
        category: '心态',
        tags: ['心境', '禅意', '平和'],
        priority: 2,
      ),
      Quote(
        id: 3,
        text: '努力是一种生活态度，和年龄无关。',
        author: '未知',
        source: '网络格言',
        category: '励志',
        tags: ['努力', '态度', '励志'],
        priority: 1,
      ),
      Quote(
        id: 4,
        text: '真正的幸福，不是活成别人那样，而是能够按照自己的意愿去生活。',
        author: '未知',
        source: '网络格言',
        category: '人生感悟',
        tags: ['幸福', '生活', '自我'],
        priority: 2,
      ),
      Quote(
        id: 5,
        text: '人生最大的敌人是自己，最大的失败是自大，最大的无知是欺骗，最大的悲哀是妒忌，最大的错误是自弃，最大的浪费是虚度年华。',
        author: '未知',
        source: '网络格言',
        category: '人生感悟',
        tags: ['人生', '自省', '哲理'],
        priority: 3,
      ),
    ]);
  }

  Future<void> _extractCategories() async {
    // 定义常用分类列表
    final commonCategories = {'人生感悟', '励志', '心态'};
    final categorySet = <String>{};

    for (var quote in _allQuotes) {
      if (quote.category.isNotEmpty) {
        // 只添加常用分类
        if (commonCategories.contains(quote.category)) {
          categorySet.add(quote.category);
        } else {
          // 其他分类统一为'其他'
          categorySet.add('其他');
        }
      }
    }
    _categories = categorySet.toList()..sort();
  }

  Future<void> _applyFilters() async {
    if (_selectedCategory == '全部' && _searchQuery.isEmpty) {
      // 如果是全部且没有搜索条件，使用所有引号
      _filteredQuotes = List.from(_allQuotes);
      return;
    }

    // 优先使用内存中的数据进行过滤，提高性能
    List<Quote> filtered = List.from(_allQuotes);

    if (_searchQuery.isNotEmpty) {
      // 如果有搜索条件，使用内存搜索
      filtered = filtered
          .where((quote) =>
              quote.text.toLowerCase().contains(_searchQuery.toLowerCase()) ||
              quote.author.toLowerCase().contains(_searchQuery.toLowerCase()) ||
              quote.source.toLowerCase().contains(_searchQuery.toLowerCase()) ||
              quote.category
                  .toLowerCase()
                  .contains(_searchQuery.toLowerCase()) ||
              quote.tags.any((tag) =>
                  tag.toLowerCase().contains(_searchQuery.toLowerCase())))
          .toList();
    }

    if (_selectedCategory != '全部') {
      // 进一步根据分类过滤
      filtered = filtered
          .where((quote) => quote.category == _selectedCategory)
          .toList();
    }

    _filteredQuotes = filtered;
    _filteredQuotes.sort((a, b) => b.priority.compareTo(a.priority));
  }

  // ===== 业务逻辑 =====
  void nextQuote() {
    final quotes = _filteredQuotes.isNotEmpty ? _filteredQuotes : _allQuotes;
    if (quotes.isEmpty) return;
    _currentIndex = (_currentIndex + 1) % quotes.length;
    notifyListeners();
  }

  void previousQuote() {
    final quotes = _filteredQuotes.isNotEmpty ? _filteredQuotes : _allQuotes;
    if (quotes.isEmpty) return;
    _currentIndex = (_currentIndex - 1 + quotes.length) % quotes.length;
    notifyListeners();
  }

  void randomQuote() {
    final quotes = _filteredQuotes.isNotEmpty ? _filteredQuotes : _allQuotes;
    if (quotes.isEmpty) return;
    // 生成一个随机索引
    final random = Random();
    _currentIndex = random.nextInt(quotes.length);
    notifyListeners();
  }

  Future<void> setSearchQuery(String query) async {
    _searchQuery = query;
    await _applyFilters();
    _currentIndex = 0;
    notifyListeners();
  }

  Future<void> setSelectedCategory(String category) async {
    _selectedCategory = category;
    await _applyFilters();
    _currentIndex = 0;
    notifyListeners();
  }

  void resetFilters() {
    _searchQuery = '';
    _selectedCategory = '全部';
    _filteredQuotes = List.from(_allQuotes);
    _currentIndex = 0;
    notifyListeners();
  }

  void _shuffleQuotes() {
    // 确保我们只洗牌_filteredQuotes，不修改原始数据
    if (_filteredQuotes.isNotEmpty) {
      _filteredQuotes.shuffle();
    } else {
      // 如果_filteredQuotes为空，先复制_allQuotes，然后洗牌
      _filteredQuotes = List.from(_allQuotes);
      _filteredQuotes.shuffle();
    }
    _currentIndex = 0;
  }

  Future<int> getTotalQuotesCount() async {
    return _allQuotes.length;
  }

  // 从hitokoto API获取句子
  Future<Quote?> getHitokotoQuote() async {
    try {
      final quote = await _quoteService.getHitokotoQuote();
      if (quote != null) {
        // 将hitokoto的句子保存到数据库
        final dbService = DatabaseService();
        await dbService.init();
        await dbService.insertQuote(quote);
        print('hitokoto句子已保存到数据库');

        // 将hitokoto的句子添加到列表中
        _allQuotes.insert(0, quote);
        _filteredQuotes.insert(0, quote);
        _currentIndex = 0;
        notifyListeners();
      }
      return quote;
    } catch (e) {
      if (kDebugMode) print('从hitokoto API获取句子失败: $e');
      return null;
    }
  }

  int getFilteredQuotesCount() {
    final quotes = _filteredQuotes.isNotEmpty ? _filteredQuotes : _allQuotes;
    return quotes.length;
  }

  Future<List<Quote>> getQuotesByTag(String tag) async {
    return _allQuotes.where((quote) => quote.tags.contains(tag)).toList();
  }

  Future<List<String>> getAllTags() async {
    final tagSet = <String>{};
    for (var quote in _allQuotes) {
      tagSet.addAll(quote.tags);
    }
    return tagSet.toList()..sort();
  }

  // 刷新数据，从数据库重新加载所有名言
  Future<void> refresh() async {
    print('QuoteProvider.refresh() called');

    _isLoading = true;
    notifyListeners();

    try {
      // 清空现有数据
      _allQuotes.clear();
      _filteredQuotes.clear();
      _categories.clear();
      _currentIndex = 0;

      // 重新加载数据
      await _loadQuotes();

      print('QuoteProvider.refresh() completed successfully');
    } catch (e) {
      if (kDebugMode) {
        print('Error refreshing quotes: $e');
      }
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
