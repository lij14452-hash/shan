import 'package:flutter/foundation.dart';
import '../models/quote.dart';
import '../repositories/quote_repository.dart';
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

  final QuoteRepository _databaseService = DatabaseService();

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
      // 确保数据库已初始化并包含数据
      print('Initializing and migrating database...');
      await _databaseService.initAndMigrate();
      print('Database initialization and migration completed');

      // 从数据库加载数据
      print('Loading quotes from database...');
      final allQuotes = await _databaseService.getAllQuotes();
      print('Quotes loaded from database: ${allQuotes.length}');
      if (allQuotes.isNotEmpty) {
        print('First quote: ${allQuotes.first.text}');
      }
      _allQuotes.addAll(allQuotes);
      print('Total quotes in provider: ${_allQuotes.length}');

      // 如果数据库中没有名言，添加一些默认数据
      if (_allQuotes.isEmpty) {
        print('No quotes found in database, adding default quotes...');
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
        category: '心态调节',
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
        category: '幸福',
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
    final categorySet = <String>{};
    for (var quote in _allQuotes) {
      if (quote.category.isNotEmpty) {
        categorySet.add(quote.category);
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
      // 如果有搜索条件，使用数据库搜索（因为可能涉及到全文搜索优化）
      filtered = await _databaseService.searchQuotes(_searchQuery);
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
    return await _databaseService.getTotalQuotesCount();
  }

  int getFilteredQuotesCount() {
    final quotes = _filteredQuotes.isNotEmpty ? _filteredQuotes : _allQuotes;
    return quotes.length;
  }

  Future<List<Quote>> getQuotesByTag(String tag) async {
    return await _databaseService.getQuotesByTag(tag);
  }

  Future<List<String>> getAllTags() async {
    return await _databaseService.getAllTags();
  }
}
