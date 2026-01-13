import 'package:flutter/foundation.dart';
import '../models/quote.dart';
import '../services/database_service.dart';
import '../services/migration_service.dart';

class QuoteProvider {
  List<Quote> _quotes = [];
  List<Quote> _filteredQuotes = [];
  int _currentIndex = 0;
  String _searchQuery = '';
  String _selectedCategory = '全部';
  List<String> _categories = [];

  final DatabaseService _databaseService = DatabaseService();
  final MigrationService _migrationService = MigrationService();

  List<Quote> get quotes => _filteredQuotes.isEmpty ? _quotes : _filteredQuotes;
  int get currentIndex => _currentIndex;
  Quote get currentQuote =>
      quotes.isNotEmpty ? quotes[_currentIndex] : _quotes.first;
  List<String> get categories => ['全部', ..._categories];
  String get searchQuery => _searchQuery;
  String get selectedCategory => _selectedCategory;

  Future<void> loadQuotes() async {
    try {
      // 确保数据库已初始化并包含数据
      await _migrationService.performMigrationIfNeeded();

      // 从数据库加载数据
      _quotes = await _databaseService.getAllQuotes();
      await _extractCategories();
      _applyFilters();
      _shuffleQuotes();
    } catch (e) {
      debugPrint('Error loading quotes: $e');
      _quotes = [];
    }
  }

  Future<void> _extractCategories() async {
    final categorySet = <String>{};
    for (var quote in _quotes) {
      if (quote.category.isNotEmpty) {
        categorySet.add(quote.category);
      }
    }
    _categories = categorySet.toList()..sort();
  }

  Future<void> _applyFilters() async {
    if (_selectedCategory == '全部' && _searchQuery.isEmpty) {
      _filteredQuotes = [];
      return;
    }

    if (_searchQuery.isNotEmpty) {
      _filteredQuotes = await _databaseService.searchQuotes(_searchQuery);

      // 如果有选中的分类，进一步过滤
      if (_selectedCategory != '全部') {
        _filteredQuotes = _filteredQuotes
            .where((quote) => quote.category == _selectedCategory)
            .toList();
      }
    } else if (_selectedCategory != '全部') {
      _filteredQuotes =
          await _databaseService.getQuotesByCategory(_selectedCategory);
    } else {
      _filteredQuotes = List.from(_quotes);
    }

    _filteredQuotes.sort((a, b) => b.priority.compareTo(a.priority));
  }

  Future<void> setSearchQuery(String query) async {
    _searchQuery = query;
    await _applyFilters();
    _currentIndex = 0;
  }

  Future<void> setSelectedCategory(String category) async {
    _selectedCategory = category;
    await _applyFilters();
    _currentIndex = 0;
  }

  void _shuffleQuotes() {
    quotes.shuffle();
    _currentIndex = 0;
  }

  Quote getNextQuote() {
    if (quotes.isEmpty) {
      return Quote(
          id: 0, text: '暂无名言', author: '', source: '', category: '人生感悟');
    }
    _currentIndex = (_currentIndex + 1) % quotes.length;
    return currentQuote;
  }

  Quote getRandomQuote() {
    if (quotes.isEmpty) {
      return Quote(
          id: 0, text: '暂无名言', author: '', source: '', category: '人生感悟');
    }
    final randomIndex = DateTime.now().millisecondsSinceEpoch % quotes.length;
    _currentIndex = randomIndex;
    return currentQuote;
  }

  Future<Quote> getQuoteByCategory(String category) async {
    final categoryQuotes = await _databaseService.getQuotesByCategory(category);
    if (categoryQuotes.isEmpty) {
      return Quote(
          id: 0,
          text: '暂无$category分类名言',
          author: '',
          source: '',
          category: category);
    }
    final randomIndex =
        DateTime.now().millisecondsSinceEpoch % categoryQuotes.length;
    return categoryQuotes[randomIndex];
  }

  String getFullQuoteText() {
    final quote = currentQuote;
    return '"${quote.text}"\n\n— ${quote.author}${quote.source.isNotEmpty ? '《${quote.source}》' : ''}';
  }

  Future<int> getTotalQuotesCount() async {
    return await _databaseService.getTotalQuotesCount();
  }

  int getFilteredQuotesCount() {
    return quotes.length;
  }

  Future<List<Quote>> getQuotesByTag(String tag) async {
    return await _databaseService.getQuotesByTag(tag);
  }

  Future<List<String>> getAllTags() async {
    return await _databaseService.getAllTags();
  }

  void resetFilters() {
    _searchQuery = '';
    _selectedCategory = '全部';
    _filteredQuotes.clear();
    _currentIndex = 0;
  }
}
