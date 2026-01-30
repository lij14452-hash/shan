import 'package:flutter/foundation.dart';
import '../models/user.dart';
import '../models/quote.dart';
import '../services/user_service.dart';

class UserProvider with ChangeNotifier {
  final UserService _userService = UserService();

  User? _currentUser;
  bool _isLoading = false;
  String? _error;
  Set<int> _favoriteQuoteIds = <int>{};
  int _unreadReplyCount = 0;

  User? get currentUser => _currentUser;
  bool get isLoggedIn => _currentUser != null;
  bool get isLoading => _isLoading;
  String? get error => _error;

  // 初始化用户状态
  Future<void> initialize() async {
    _setLoading(true);
    try {
      await _userService.init();
      _currentUser = _userService.currentUser;

      // 加载用户收藏列表到本地缓存
      if (_currentUser != null) {
        final favorites = await _userService.getUserFavorites();
        _favoriteQuoteIds = favorites.map((fav) => fav.quoteId).toSet();
      }
    } catch (e) {
      if (kDebugMode) print('初始化用户状态失败: $e');
    } finally {
      _setLoading(false);
    }
  }

  // 用户注册
  Future<bool> register({
    required String username,
    required String email,
    required String password,
    String? nickname,
    String? avatar,
  }) async {
    _setLoading(true);
    _clearError();

    try {
      final result = await _userService.register(
        username: username,
        email: email,
        password: password,
        nickname: nickname,
        avatar: avatar,
      );

      if (result.success) {
        _currentUser = result.user;
        _setLoading(false);
        notifyListeners();
        return true;
      } else {
        _setError(result.error);
        _setLoading(false);
        notifyListeners();
        return false;
      }
    } catch (e) {
      _setError('注册失败: $e');
      _setLoading(false);
      notifyListeners();
      return false;
    }
  }

  // 用户登录
  Future<bool> login(String username, String password) async {
    _setLoading(true);
    _clearError();

    try {
      final result = await _userService.login(username, password);

      if (result.success) {
        _currentUser = result.user;
        _setLoading(false);
        notifyListeners();
        return true;
      } else {
        _setError(result.error);
        _setLoading(false);
        notifyListeners();
        return false;
      }
    } catch (e) {
      _setError('登录失败: $e');
      _setLoading(false);
      notifyListeners();
      return false;
    }
  }

  // 用户登出
  void logout() {
    _userService.logout();
    _currentUser = null;
    notifyListeners();
  }

  // 更新用户资料
  Future<bool> updateProfile({
    String? nickname,
    String? avatar,
  }) async {
    _setLoading(true);
    _clearError();

    try {
      final success = await _userService.updateProfile(
        nickname: nickname,
        avatar: avatar,
      );

      if (success) {
        // 确保当前用户对象也被更新
        _currentUser = _userService.currentUser;
        _setLoading(false);
        notifyListeners();
        return true;
      } else {
        _setError('更新资料失败');
        _setLoading(false);
        notifyListeners();
        return false;
      }
    } catch (e) {
      _setError('更新资料失败: $e');
      _setLoading(false);
      notifyListeners();
      return false;
    }
  }

  // 获取用户偏好设置
  Future<UserPreferences?> getUserPreferences() async {
    try {
      return await _userService.getUserPreferences();
    } catch (e) {
      _setError('获取用户偏好失败: $e');
      return null;
    }
  }

  // 更新用户偏好设置
  Future<bool> updateUserPreferences(UserPreferences preferences) async {
    _setLoading(true);
    _clearError();

    try {
      final success = await _userService.updateUserPreferences(preferences);

      if (success) {
        _setLoading(false);
        notifyListeners();
        return true;
      } else {
        _setError('更新偏好设置失败');
        _setLoading(false);
        notifyListeners();
        return false;
      }
    } catch (e) {
      _setError('更新偏好设置失败: $e');
      _setLoading(false);
      notifyListeners();
      return false;
    }
  }

  // 添加收藏
  Future<bool> addFavorite(int quoteId) async {
    try {
      final success = await _userService.addFavorite(quoteId);
      notifyListeners();
      return success;
    } catch (e) {
      _setError('添加收藏失败: $e');
      return false;
    }
  }

  // 移除收藏
  Future<bool> removeFavorite(int quoteId) async {
    try {
      final success = await _userService.removeFavorite(quoteId);
      notifyListeners();
      return success;
    } catch (e) {
      _setError('移除收藏失败: $e');
      return false;
    }
  }

  // 检查是否已收藏（使用本地缓存提供即时反馈）
  bool isFavorite(int quoteId) {
    // 如果缓存为空，异步加载一次
    if (_favoriteQuoteIds.isEmpty && _currentUser != null) {
      _loadFavoritesCache();
    }
    return _favoriteQuoteIds.contains(quoteId);
  }

  // 异步加载收藏列表到本地缓存
  Future<void> _loadFavoritesCache() async {
    try {
      final favorites = await _userService.getUserFavorites();
      _favoriteQuoteIds = favorites.map((fav) => fav.quoteId).toSet();
      notifyListeners();
    } catch (e) {
      if (kDebugMode) print('加载收藏列表失败: $e');
    }
  }

  // 切换收藏状态
  Future<bool> toggleFavorite(int quoteId) async {
    try {
      // 先检查本地缓存
      final isFav = _favoriteQuoteIds.contains(quoteId);

      // 立即更新本地缓存并通知UI，提供即时反馈
      if (isFav) {
        _favoriteQuoteIds.remove(quoteId);
      } else {
        _favoriteQuoteIds.add(quoteId);
      }
      notifyListeners();

      // 异步更新数据库
      if (isFav) {
        await removeFavorite(quoteId);
      } else {
        await addFavorite(quoteId);
      }

      // 再次通知监听器，确保所有页面都能同步更新
      notifyListeners();
      return !isFav;
    } catch (e) {
      // 如果数据库操作失败，回滚本地缓存
      if (_favoriteQuoteIds.contains(quoteId)) {
        _favoriteQuoteIds.remove(quoteId);
      } else {
        _favoriteQuoteIds.add(quoteId);
      }
      notifyListeners();

      _setError('切换收藏状态失败: $e');
      return false;
    }
  }

  // 获取用户收藏列表
  Future<List<UserFavorite>> getUserFavorites() async {
    try {
      return await _userService.getUserFavorites();
    } catch (e) {
      _setError('获取收藏列表失败: $e');
      return [];
    }
  }

  // 获取用户收藏的完整名言列表
  Future<List<Quote>> getFavoriteQuotes() async {
    try {
      final quotes = await _userService.getFavoriteQuotes();

      // 更新本地缓存，确保数据同步
      if (quotes.isNotEmpty) {
        _favoriteQuoteIds.clear();
        _favoriteQuoteIds.addAll(quotes.map((quote) => quote.id!));
        notifyListeners();
      }

      return quotes;
    } catch (e) {
      _setError('获取收藏名言失败: $e');
      return [];
    }
  }

  // 添加阅读历史
  Future<bool> addReadingHistory(int quoteId, int readingDuration) async {
    try {
      final success =
          await _userService.addReadingHistory(quoteId, readingDuration);
      notifyListeners();
      return success;
    } catch (e) {
      _setError('添加阅读历史失败: $e');
      return false;
    }
  }

  // 获取用户阅读历史
  Future<List<UserReadingHistory>> getReadingHistory({int? limit}) async {
    try {
      return await _userService.getReadingHistory(limit: limit);
    } catch (e) {
      _setError('获取阅读历史失败: $e');
      return [];
    }
  }

  // 获取用户阅读统计
  Future<UserReadingStats> getUserReadingStats() async {
    try {
      return await _userService.getUserReadingStats();
    } catch (e) {
      _setError('获取阅读统计失败: $e');
      return UserReadingStats(totalReadingTime: 0, totalReadingCount: 0);
    }
  }

  // 生成随机头像颜色
  String getRandomAvatarColor() {
    return _userService.getRandomAvatarColor();
  }

  // 获取当前用户的评论列表
  Future<List<dynamic>> getMyComments() async {
    _setLoading(true);
    _clearError();

    try {
      final comments = await _userService.getMyComments();
      _setLoading(false);
      return comments;
    } catch (e) {
      _setError('获取评论列表失败: $e');
      _setLoading(false);
      return [];
    }
  }

  // 获取当前用户收到的回复列表
  Future<List<dynamic>> getReceivedReplies() async {
    _setLoading(true);
    _clearError();

    try {
      final replies = await _userService.getReceivedReplies();
      _setLoading(false);
      return replies;
    } catch (e) {
      _setError('获取回复列表失败: $e');
      _setLoading(false);
      return [];
    }
  }

  // ===== 言溯AI相关方法 =====
  /// 调用言溯AI生成回答
  Future<Map<String, dynamic>?> chatWithYanSu(String text) async {
    _setLoading(true);
    _clearError();

    try {
      final result = await _userService.chatWithYanSu(text);
      _setLoading(false);
      return result;
    } catch (e) {
      _setError('言溯AI聊天失败: $e');
      _setLoading(false);
      return null;
    }
  }

  /// 获取言溯AI示例问答
  Future<List<Map<String, dynamic>>?> getYanSuExamples() async {
    _setLoading(true);
    _clearError();

    try {
      final examples = await _userService.getYanSuExamples();
      _setLoading(false);
      return examples;
    } catch (e) {
      _setError('获取言溯AI示例失败: $e');
      _setLoading(false);
      return null;
    }
  }

  // ===== 苏轼AI相关方法 =====
  /// 调用苏轼AI生成回答
  Future<Map<String, dynamic>?> chatWithSuShi(String text) async {
    _setLoading(true);
    _clearError();

    try {
      final result = await _userService.chatWithSuShi(text);
      _setLoading(false);
      return result;
    } catch (e) {
      _setError('苏轼AI聊天失败: $e');
      _setLoading(false);
      return null;
    }
  }

  /// 获取苏轼AI示例问答
  Future<List<Map<String, dynamic>>?> getSuShiExamples() async {
    _setLoading(true);
    _clearError();

    try {
      final examples = await _userService.getSuShiExamples();
      _setLoading(false);
      return examples;
    } catch (e) {
      _setError('获取苏轼AI示例失败: $e');
      _setLoading(false);
      return null;
    }
  }

  // 验证方法
  String? validateUsername(String username) {
    return _userService.validateUsername(username);
  }

  String? validateEmail(String email) {
    return _userService.validateEmail(email);
  }

  String? validatePassword(String password) {
    return _userService.validatePassword(password);
  }

  String? validatePasswordConfirmation(String password, String confirmation) {
    return _userService.validatePasswordConfirmation(password, confirmation);
  }

  // 私有方法
  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  void _setError(String error) {
    _error = error;
  }

  void _clearError() {
    _error = null;
  }

  // 清除错误
  void clearError() {
    _clearError();
    notifyListeners();
  }
}
