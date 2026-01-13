import '../models/user.dart';
import '../types/user_id.dart';
import '../types/user_preferences_id.dart';

/// 用户仓库接口
/// 定义所有用户相关的数据库操作方法
abstract class UserRepository {
  // ===== 初始化相关 =====
  Future<void> init();
  Future<void> initAndMigrate();
  Future<bool> isDatabaseConnected();
  Future<bool> testBasicOperation();

  // ===== 用户(User)相关 =====
  /// 根据ID获取用户
  Future<User?> getUserById(UserId id);

  /// 根据用户名获取用户
  Future<User?> getUserByUsername(String username);

  /// 根据邮箱获取用户
  Future<User?> getUserByEmail(String email);

  /// 用户认证（用户名+密码）
  Future<User?> authenticateUser(String username, String password);

  /// 插入用户
  Future<UserId> insertUser({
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
  Future<void> updateUserLastLogin(UserId userId);

  // ===== 用户偏好(UserPreferences)相关 =====
  /// 获取用户偏好设置
  Future<UserPreferences?> getUserPreferences(UserId userId);

  /// 插入用户偏好设置
  Future<UserPreferencesId> insertUserPreferences(UserPreferences preferences);

  /// 更新用户偏好设置
  Future<bool> updateUserPreferences(UserPreferences preferences);
}
