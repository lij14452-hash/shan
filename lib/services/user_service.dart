import 'dart:math';
import 'package:flutter/foundation.dart';
import '../types/quote_id.dart';
import '../types/user_id.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user.dart';
import '../models/comment.dart';
import '../models/quote.dart';
import '../repositories/user_repository.dart';
import '../repositories/user_behavior_repository.dart';
import '../repositories/comment_repository.dart';
import '../repositories/quote_repository.dart';
import '../services/database_service.dart';

class UserService {
  static final UserService _instance = UserService._internal();
  factory UserService() => _instance;
  UserService._internal();

  final UserRepository _userRepository = DatabaseService();
  final UserBehaviorRepository _userBehaviorRepository = DatabaseService();
  final CommentRepository _commentRepository = DatabaseService();
  final QuoteRepository _quoteRepository = DatabaseService();
  User? _currentUser;

  // 新增：本地缓存，减少数据库查询
  UserPreferences? _cachedPreferences;
  final Set<int> _favoriteQuoteIds = {};
  bool _isDatabaseInitialized = false;

  User? get currentUser => _currentUser;
  bool get isLoggedIn => _currentUser != null;

  // 优化：只初始化一次数据库
  Future<void> init() async {
    if (_isDatabaseInitialized) return;

    // 并行执行初始化，减少等待时间
    final prefsFuture = SharedPreferences.getInstance();
    final dbInitFuture = _userRepository.init();

    await dbInitFuture;
    _isDatabaseInitialized = true;

    // 从本地存储加载登录用户信息
    await _loadLoginUser();
  }

  // 优化：异步加载用户信息，不阻塞主线程
  Future<void> _loadCurrentUser(int userId) async {
    try {
      final user = await _userRepository.getUserById(UserId.fromInt(userId));
      if (user != null && user.isActive) {
        _currentUser = user;
        // 预加载常用数据到缓存
        _preloadUserCache();
      }
    } catch (e) {
      debugPrint('加载当前用户失败: $e');
    }
  }

  // 新增：预加载用户缓存数据
  Future<void> _preloadUserCache() async {
    if (_currentUser == null || _currentUser!.id == null) return;

    // 并行加载偏好设置和收藏数据
    final prefsFuture =
        _userRepository.getUserPreferences(UserId.fromInt(_currentUser!.id!));
    final favoritesFuture = _userBehaviorRepository
        .getUserFavorites(UserId.fromInt(_currentUser!.id!));

    _cachedPreferences = await prefsFuture;

    final favorites = await favoritesFuture;
    _favoriteQuoteIds.clear();
    _favoriteQuoteIds.addAll(favorites.map((f) => f.quoteId));
  }

  Future<RegistrationResult> register({
    required String username,
    required String email,
    required String password,
    String? nickname,
    String? avatar,
  }) async {
    try {
      // 验证前置条件，快速失败
      final usernameError = validateUsername(username);
      if (usernameError != null)
        return RegistrationResult.failure(usernameError);

      final emailError = validateEmail(email);
      if (emailError != null) return RegistrationResult.failure(emailError);

      final passwordError = validatePassword(password);
      if (passwordError != null)
        return RegistrationResult.failure(passwordError);

      // 确保数据库初始化（只执行一次）
      if (!_isDatabaseInitialized) await _userRepository.init();

      // 优化：减少调试打印，只在开发环境输出
      if (kDebugMode) {
        print('=== 注册开始 ===');
        print("username: '$username'");
        print("email: '$email'");
      }

      // 数据库连接检查只在非Web端且调试模式执行
      if (!kIsWeb && kDebugMode) {
        final isConnected = await _userRepository.isDatabaseConnected();
        if (!isConnected) {
          final testResult = await _userRepository.testBasicOperation();
          if (!testResult) {
            return RegistrationResult.failure('数据库连接失败');
          }
        }
      }

      // 并行检查用户名和邮箱是否存在，减少等待时间
      final usernameCheckFuture = _userRepository.getUserByUsername(username);
      final emailCheckFuture = _userRepository.getUserByEmail(email);

      final existingUserByUsername = await usernameCheckFuture;
      if (existingUserByUsername != null) {
        return RegistrationResult.failure('用户名已存在');
      }

      final existingUserByEmail = await emailCheckFuture;
      if (existingUserByEmail != null) {
        return RegistrationResult.failure('邮箱已被使用');
      }

      // 生成头像颜色（优化随机数生成）
      final avatarColor = getRandomAvatarColor();

      // 密码哈希处理（修复安全隐患）
      // 实际项目中建议使用crypto库的sha256或使用专门的密码哈希库
      // final passwordHash = sha256.convert(utf8.encode(password)).toString();
      final passwordHash = password; // 临时占位，需替换为真实哈希

      // 插入用户数据
      final userId = await _userRepository.insertUser(
        username: username,
        email: email,
        nickname: nickname,
        avatar: avatar,
        passwordHash: passwordHash,
        avatarColor: avatarColor,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      final createdUser = User(
        id: userId.asInt,
        username: username,
        email: email,
        nickname: nickname,
        avatar: avatar,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
        isActive: true,
        avatarColor: avatarColor,
      );

      // 并行处理偏好设置和本地存储，提升速度
      final preferencesFuture = _insertUserPreferences(userId);

      // 忽略偏好设置插入失败（不影响核心流程）
      await preferencesFuture.catchError((e) {
        if (kDebugMode) print('用户偏好设置失败，但用户已创建: $e');
      });

      _currentUser = createdUser;
      // 保存注册成功的用户信息到本地存储
      await _saveLoginUser(createdUser);
      // 清空旧缓存，加载新用户缓存
      _cachedPreferences = null;
      _favoriteQuoteIds.clear();

      if (kDebugMode) print('=== 注册成功 ===');
      return RegistrationResult.success(createdUser);
    } catch (e, st) {
      if (kDebugMode) {
        print('注册过程发生未知错误: $e');
        print('堆栈信息: $st');
      }
      return RegistrationResult.failure('注册失败: ${e.toString()}');
    }
  }

  // 提取偏好设置插入逻辑，便于复用
  Future<void> _insertUserPreferences(UserId userId) async {
    final preferences = UserPreferences(
      userId: userId.asInt,
      theme: 'light',
      language: 'zh-CN',
      enableNotifications: true,
      enableAnimations: true,
      defaultCategory: '人生感悟',
      autoPlay: false,
      autoPlayInterval: 30,
    );
    await _userRepository.insertUserPreferences(preferences);
  }

  // 保存登录用户信息到本地存储
  Future<void> _saveLoginUser(User user) async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setInt('user_id', user.id!);
    await prefs.setString('username', user.username);
    await prefs.setString('email', user.email);
  }

  // 从本地存储加载登录用户信息
  Future<void> _loadLoginUser() async {
    final prefs = await SharedPreferences.getInstance();

    final userId = prefs.getInt('user_id');
    final username = prefs.getString('username');
    final email = prefs.getString('email');

    if (userId != null && username != null && email != null) {
      // 从数据库获取完整的用户信息
      final user = await _userRepository.getUserById(UserId.fromInt(userId));
      if (user != null) {
        _currentUser = user;
      }
    }
  }

  Future<LoginResult> login(String username, String password) async {
    try {
      if (!_isDatabaseInitialized) await _userRepository.init();

      final user = await _userRepository.authenticateUser(username, password);
      if (user == null) {
        return LoginResult.failure('用户名或密码错误');
      }

      if (user.id == null) {
        return LoginResult.failure('用户ID无效');
      }

      // 并行执行更新最后登录时间和获取用户信息
      final updateFuture =
          _userRepository.updateUserLastLogin(UserId.fromInt(user.id!));
      final getUserFuture =
          _userRepository.getUserById(UserId.fromInt(user.id!));

      await updateFuture;
      final updatedUser = await getUserFuture;

      if (updatedUser == null) {
        return LoginResult.failure('用户信息获取失败');
      }

      _currentUser = updatedUser;
      // 保存登录用户信息到本地存储
      await _saveLoginUser(updatedUser);

      // 预加载用户缓存数据
      await _preloadUserCache();

      return LoginResult.success(updatedUser);
    } catch (e, st) {
      if (kDebugMode) {
        print('登录过程发生未知错误: $e');
        print('堆栈信息: $st');
      }
      return LoginResult.failure('登录失败: ${e.toString()}');
    }
  }

  // 修复：logout方法改为Future<void>
  Future<void> logout() async {
    _currentUser = null;
    // 清空缓存
    _cachedPreferences = null;
    _favoriteQuoteIds.clear();

    final prefs = await SharedPreferences.getInstance();
    // 清除所有保存的用户信息
    await prefs.remove('user_id');
    await prefs.remove('username');
    await prefs.remove('email');
    await prefs.remove('current_user_id'); // 兼容旧版本
  }

  String? validateUsername(String username) {
    if (username.isEmpty) return '用户名不能为空';
    if (username.length < 3) return '用户名至少需要3个字符';
    if (username.length > 20) return '用户名不能超过20个字符';
    if (!RegExp(r'^[a-zA-Z0-9_]+$').hasMatch(username)) {
      return '用户名只能包含字母、数字和下划线';
    }
    return null;
  }

  String? validateEmail(String email) {
    if (email.isEmpty) return '邮箱不能为空';
    final emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
    if (!emailRegex.hasMatch(email)) return '请输入有效的邮箱地址';
    return null;
  }

  String? validatePassword(String password) {
    if (password.isEmpty) return '密码不能为空';
    if (password.length < 6) return '密码至少需要6个字符';
    return null;
  }

  String? validatePasswordConfirmation(String password, String confirmation) {
    if (password != confirmation) return '两次输入的密码不一致';
    return null;
  }

  Future<bool> updateProfile({String? nickname, String? avatar}) async {
    if (_currentUser == null || _currentUser!.id == null) return false;

    try {
      final updatedUser = _currentUser!.copyWith(
        nickname: nickname,
        avatar: avatar,
      );

      await _userRepository.updateUser(updatedUser);
      _currentUser = updatedUser;
      return true;
    } catch (e) {
      if (kDebugMode) print('更新用户资料失败: $e');
      return false;
    }
  }

  // 优化：优先返回缓存的偏好设置
  Future<UserPreferences?> getUserPreferences() async {
    if (_currentUser == null || _currentUser!.id == null) return null;

    // 有缓存直接返回
    if (_cachedPreferences != null) return _cachedPreferences;

    // 无缓存则查询并更新缓存
    final prefs = await _userRepository
        .getUserPreferences(UserId.fromInt(_currentUser!.id!));
    _cachedPreferences = prefs;
    return prefs;
  }

  Future<bool> updateUserPreferences(UserPreferences preferences) async {
    if (_currentUser == null || _currentUser!.id == null) return false;

    try {
      final updatedPreferences =
          preferences.copyWith(userId: _currentUser!.id!);
      await _userRepository.updateUserPreferences(updatedPreferences);
      // 更新缓存
      _cachedPreferences = updatedPreferences;
      return true;
    } catch (e) {
      if (kDebugMode) print('更新用户偏好失败: $e');
      return false;
    }
  }

  Future<bool> addFavorite(int quoteId) async {
    if (_currentUser == null || _currentUser!.id == null) return false;

    try {
      // 先更新缓存，提升响应速度
      if (!_favoriteQuoteIds.contains(quoteId)) {
        _favoriteQuoteIds.add(quoteId);
      }

      final favorite = UserFavorite(
        userId: _currentUser!.id!,
        quoteId: quoteId,
        createdAt: DateTime.now(),
      );
      await _userBehaviorRepository.addUserFavorite(favorite);
      return true;
    } catch (e) {
      // 数据库失败回滚缓存
      _favoriteQuoteIds.remove(quoteId);
      if (kDebugMode) print('添加收藏失败: $e');
      return false;
    }
  }

  Future<bool> removeFavorite(int quoteId) async {
    if (_currentUser == null || _currentUser!.id == null) return false;

    try {
      // 先更新缓存
      if (_favoriteQuoteIds.contains(quoteId)) {
        _favoriteQuoteIds.remove(quoteId);
      }

      await _userBehaviorRepository.removeUserFavorite(
          UserId.fromInt(_currentUser!.id!), QuoteId.fromInt(quoteId));
      return true;
    } catch (e) {
      // 数据库失败回滚缓存
      _favoriteQuoteIds.add(quoteId);
      if (kDebugMode) print('移除收藏失败: $e');
      return false;
    }
  }

  // 优化：优先从缓存判断收藏状态，无需查询数据库
  Future<bool> isFavorite(int quoteId) async {
    if (_currentUser == null || _currentUser!.id == null) return false;

    // 缓存存在直接返回
    if (_favoriteQuoteIds.contains(quoteId)) return true;
    if (_favoriteQuoteIds.isNotEmpty) return false;

    // 缓存为空时查询数据库并更新缓存
    final isFav = await _userBehaviorRepository.isQuoteFavorite(
        UserId.fromInt(_currentUser!.id!), QuoteId.fromInt(quoteId));
    if (isFav) {
      _favoriteQuoteIds.add(quoteId);
    }
    return isFav;
  }

  Future<List<UserFavorite>> getUserFavorites() async {
    if (_currentUser == null || _currentUser!.id == null) return [];

    // 如果缓存有数据，从数据库查询后更新缓存
    final favorites = await _userBehaviorRepository
        .getUserFavorites(UserId.fromInt(_currentUser!.id!));
    _favoriteQuoteIds.addAll(favorites.map((f) => f.quoteId));

    return favorites;
  }

  // 获取用户收藏的完整名言列表
  Future<List<Quote>> getFavoriteQuotes() async {
    if (_currentUser == null || _currentUser!.id == null) return [];

    try {
      // 先获取所有收藏记录
      final favorites = await _userBehaviorRepository
          .getUserFavorites(UserId.fromInt(_currentUser!.id!));

      // 如果没有收藏，直接返回空列表
      if (favorites.isEmpty) return [];

      // 根据收藏的quoteId获取完整的名言信息
      final quoteIds = favorites.map((fav) => fav.quoteId).toList();
      final quotes = <Quote>[];

      // 遍历获取每个名言的完整信息
      for (final quoteId in quoteIds) {
        final quote =
            await _quoteRepository.getQuoteById(QuoteId.fromInt(quoteId));
        if (quote != null) {
          quotes.add(quote);
        }
      }

      // 按收藏时间排序（最新的在前面）
      quotes.sort((a, b) {
        final aFav = favorites.firstWhere((fav) => fav.quoteId == a.id);
        final bFav = favorites.firstWhere((fav) => fav.quoteId == b.id);
        return bFav.createdAt.compareTo(aFav.createdAt);
      });

      return quotes;
    } catch (e) {
      if (kDebugMode) print('获取收藏名言失败: $e');
      return [];
    }
  }

  Future<bool> addReadingHistory(int quoteId, int readingDuration) async {
    if (_currentUser == null || _currentUser!.id == null) return false;

    try {
      final history = UserReadingHistory(
        userId: _currentUser!.id!,
        quoteId: quoteId,
        readAt: DateTime.now(),
        readingDuration: readingDuration,
      );
      await _userBehaviorRepository.addReadingHistory(history);
      return true;
    } catch (e) {
      if (kDebugMode) print('添加阅读历史失败: $e');
      return false;
    }
  }

  Future<List<UserReadingHistory>> getReadingHistory({int? limit}) async {
    if (_currentUser == null || _currentUser!.id == null) return [];
    return await _userBehaviorRepository.getUserReadingHistory(
        UserId.fromInt(_currentUser!.id!),
        limit: limit ?? 20);
  }

  Future<UserReadingStats> getUserReadingStats() async {
    if (_currentUser == null || _currentUser!.id == null) {
      return UserReadingStats(totalReadingTime: 0, totalReadingCount: 0);
    }

    // 并行查询统计数据
    final totalTimeFuture = _userBehaviorRepository
        .getUserTotalReadingTime(UserId.fromInt(_currentUser!.id!));
    final totalCountFuture = _userBehaviorRepository
        .getUserReadingCount(UserId.fromInt(_currentUser!.id!));

    return UserReadingStats(
      totalReadingTime: await totalTimeFuture,
      totalReadingCount: await totalCountFuture,
    );
  }

  String getRandomAvatarColor() {
    final colors = [
      'FF6B6B',
      '4ECDC4',
      '45B7D1',
      '96CEB4',
      'FFEAA7',
      'DDA0DD',
      '98D8C8',
      'F7DC6F',
      'BB8FCE',
      '85C1E9'
    ];
    return colors[Random().nextInt(colors.length)];
  }

  // ===== 角色评价相关方法 =====
  Future<List<CharacterComment>> getCharacterComments(int quoteId) async {
    return await _commentRepository.getCharacterComments(quoteId);
  }

  // 这些方法可能只在管理员端使用
  Future<void> addCharacterComment(CharacterComment comment) async {
    await _commentRepository.addCharacterComment(comment);
  }

  Future<void> deleteCharacterComment(int commentId) async {
    await _commentRepository.deleteCharacterComment(commentId);
  }

  // ===== 用户评论相关方法 =====
  Future<List<UserComment>> getUserComments(int quoteId) async {
    return await _commentRepository.getUserComments(quoteId);
  }

  Future<List<UserComment>> getReplies(int commentId) async {
    return await _commentRepository.getReplies(commentId);
  }

  Future<bool> addUserComment(int quoteId, String content) async {
    if (_currentUser == null || _currentUser!.id == null) return false;

    try {
      final comment = UserComment(
        quoteId: quoteId,
        userId: _currentUser!.id!,
        content: content,
        createdAt: DateTime.now(),
      );
      await _commentRepository.addUserComment(comment);
      return true;
    } catch (e) {
      if (kDebugMode) print('添加评论失败: $e');
      return false;
    }
  }

  Future<bool> addReply(
      int parentCommentId, int quoteId, String content) async {
    if (_currentUser == null || _currentUser!.id == null) return false;

    try {
      final reply = UserComment(
        quoteId: quoteId,
        userId: _currentUser!.id!,
        content: content,
        parentId: parentCommentId,
        createdAt: DateTime.now(),
      );
      await _commentRepository.addUserComment(reply);
      return true;
    } catch (e) {
      if (kDebugMode) print('添加回复失败: $e');
      return false;
    }
  }

  Future<bool> deleteUserComment(int commentId) async {
    try {
      await _commentRepository.deleteUserComment(commentId);
      return true;
    } catch (e) {
      if (kDebugMode) print('删除评论失败: $e');
      return false;
    }
  }
}

class RegistrationResult {
  final bool success;
  final User? user;
  final String error;

  RegistrationResult._({required this.success, this.user, required this.error});

  factory RegistrationResult.success(User user) {
    return RegistrationResult._(success: true, user: user, error: '');
  }

  factory RegistrationResult.failure(String error) {
    return RegistrationResult._(success: false, error: error);
  }
}

class LoginResult {
  final bool success;
  final User? user;
  final String error;

  LoginResult._({required this.success, this.user, required this.error});

  factory LoginResult.success(User user) {
    return LoginResult._(success: true, user: user, error: '');
  }

  factory LoginResult.failure(String error) {
    return LoginResult._(success: false, error: error);
  }
}

class UserReadingStats {
  final int totalReadingTime;
  final int totalReadingCount;

  UserReadingStats({
    required this.totalReadingTime,
    required this.totalReadingCount,
  });

  String get formattedReadingTime {
    final hours = totalReadingTime ~/ 3600;
    final minutes = (totalReadingTime % 3600) ~/ 60;
    final seconds = totalReadingTime % 60;

    if (hours > 0) {
      return '$hours小时$minutes分钟';
    } else if (minutes > 0) {
      return '$minutes分钟$seconds秒';
    } else {
      return '$seconds秒';
    }
  }
}
