import '../models/quote.dart';
import '../models/user.dart';

/// 数据库操作抽象接口
/// 定义所有需要的数据库操作方法，便于后续扩展不同的数据库实现
abstract class DatabaseInterface {
  // ===== 初始化相关 =====
  /// 初始化数据库
  Future<void> init();
  
  /// 检查数据库连接状态
  Future<bool> isDatabaseConnected();
  
  /// 测试基本数据库操作
  Future<bool> testBasicOperation();

  // ===== 名言(Quote)相关 =====
  /// 获取所有名言
  Future<List<Quote>> getAllQuotes();
  
  /// 根据ID获取名言
  Future<Quote?> getQuoteById(int id);
  
  /// 搜索名言（支持全文搜索）
  Future<List<Quote>> searchQuotes(String query);
  
  /// 根据标签获取名言
  Future<List<Quote>> getQuotesByTag(String tag);
  
  /// 获取所有标签
  Future<List<String>> getAllTags();
  
  /// 获取名言总数
  Future<int> getTotalQuotesCount();
  
  /// 插入名言
  Future<int> insertQuote(Quote quote);
  
  /// 更新名言
  Future<bool> updateQuote(Quote quote);
  
  /// 删除名言
  Future<bool> deleteQuote(int id);

  // ===== 用户(User)相关 =====
  /// 根据ID获取用户
  Future<User?> getUserById(int id);
  
  /// 根据用户名获取用户
  Future<User?> getUserByUsername(String username);
  
  /// 根据邮箱获取用户
  Future<User?> getUserByEmail(String email);
  
  /// 用户认证（用户名+密码）
  Future<User?> authenticateUser(String username, String password);
  
  /// 插入用户
  Future<int> insertUser({
    required String username,
    required String email,
    String? nickname,
    String? avatar,
    required String passwordHash,
    required String avatarColor,
    required DateTime createdAt,
    required DateTime updatedAt,
  });
  
  /// 更新用户
  Future<bool> updateUser(User user);
  
  /// 更新用户最后登录时间
  Future<void> updateUserLastLogin(int userId);

  // ===== 用户偏好(UserPreferences)相关 =====
  /// 获取用户偏好设置
  Future<UserPreferences?> getUserPreferences(int userId);
  
  /// 插入用户偏好设置
  Future<int> insertUserPreferences(UserPreferences preferences);
  
  /// 更新用户偏好设置
  Future<bool> updateUserPreferences(UserPreferences preferences);

  // ===== 用户收藏(UserFavorite)相关 =====
  /// 添加收藏
  Future<void> addUserFavorite(UserFavorite favorite);
  
  /// 移除收藏
  Future<void> removeUserFavorite(int userId, int quoteId);
  
  /// 检查名言是否被收藏
  Future<bool> isQuoteFavorite(int userId, int quoteId);
  
  /// 获取用户所有收藏
  Future<List<UserFavorite>> getUserFavorites(int userId);

  // ===== 阅读历史(UserReadingHistory)相关 =====
  /// 添加阅读历史
  Future<void> addReadingHistory(UserReadingHistory history);
  
  /// 获取用户阅读历史
  Future<List<UserReadingHistory>> getUserReadingHistory(int userId, {int? limit});
  
  /// 获取用户总阅读时长
  Future<int> getUserTotalReadingTime(int userId);
  
  /// 获取用户阅读次数
  Future<int> getUserReadingCount(int userId);
}