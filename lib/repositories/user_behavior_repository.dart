import '../models/user.dart';
import '../types/user_id.dart';
import '../types/quote_id.dart';

/// 用户行为仓库接口
/// 定义所有用户行为相关的数据库操作方法
abstract class UserBehaviorRepository {
  // ===== 初始化相关 =====
  Future<void> init();
  Future<void> initAndMigrate();
  Future<bool> isDatabaseConnected();
  Future<bool> testBasicOperation();
  // ===== 用户收藏(UserFavorite)相关 =====
  /// 添加收藏
  Future<void> addUserFavorite(UserFavorite favorite);

  /// 移除收藏
  Future<void> removeUserFavorite(UserId userId, QuoteId quoteId);

  /// 检查名言是否被收藏
  Future<bool> isQuoteFavorite(UserId userId, QuoteId quoteId);

  /// 获取用户所有收藏
  Future<List<UserFavorite>> getUserFavorites(UserId userId);

  // ===== 阅读历史(UserReadingHistory)相关 =====
  /// 添加阅读历史
  Future<void> addReadingHistory(UserReadingHistory history);

  /// 获取用户阅读历史
  Future<List<UserReadingHistory>> getUserReadingHistory(UserId userId,
      {int? limit});

  /// 获取用户总阅读时长
  Future<int> getUserTotalReadingTime(UserId userId);

  /// 获取用户阅读次数
  Future<int> getUserReadingCount(UserId userId);
}
