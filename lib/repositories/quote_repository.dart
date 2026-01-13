import '../models/quote.dart';
import '../types/quote_id.dart';

/// 名言仓库接口
/// 定义所有名言相关的数据库操作方法
abstract class QuoteRepository {
  // ===== 初始化相关 =====
  Future<void> init();
  Future<void> initAndMigrate();
  Future<bool> isDatabaseConnected();
  Future<bool> testBasicOperation();

  // ===== 名言(Quote)相关 =====
  /// 获取所有名言
  Future<List<Quote>> getAllQuotes();

  /// 根据ID获取名言
  Future<Quote?> getQuoteById(QuoteId id);

  /// 搜索名言（支持全文搜索）
  Future<List<Quote>> searchQuotes(String query);

  /// 根据标签获取名言
  Future<List<Quote>> getQuotesByTag(String tag);

  /// 获取所有标签
  Future<List<String>> getAllTags();

  /// 获取名言总数
  Future<int> getTotalQuotesCount();

  /// 插入名言
  Future<QuoteId> insertQuote(Quote quote);

  /// 更新名言
  Future<bool> updateQuote(Quote quote);

  /// 删除名言
  Future<bool> deleteQuote(QuoteId id);
}
