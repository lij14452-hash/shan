import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../types/user_id.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user.dart';
import '../models/quote.dart';
import '../models/comment.dart';
import 'yan_su_ai_service.dart';
import 'su_shi_ai_service.dart';

class UserService {
  static final UserService _instance = UserService._internal();
  factory UserService() => _instance;
  UserService._internal();

  // 后端API配置
  static const String _baseUrl = 'http://47.110.236.24/api/v1';

  // API端点
  static const String _registerEndpoint = '$_baseUrl/register';
  static const String _loginEndpoint = '$_baseUrl/login';
  static const String _userProfileEndpoint = '$_baseUrl/users/me';
  static const String _userPreferencesEndpoint =
      '$_baseUrl/users/me/preferences';
  static const String _favoritesEndpoint = '$_baseUrl/favorites';

  User? _currentUser;
  String? _accessToken;

  // 新增：本地缓存，减少数据库查询
  UserPreferences? _cachedPreferences;
  final Set<int> _favoriteQuoteIds = {};

  // 言溯AI服务
  final YanSuAIService _yanSuAIService = YanSuAIService();
  // 苏轼AI服务
  final SuShiAIService _suShiAIService = SuShiAIService();

  User? get currentUser => _currentUser;
  bool get isLoggedIn => _currentUser != null;

  // 初始化
  Future<void> init() async {
    // 从本地存储加载登录用户信息和访问令牌
    await _loadLoginUser();
  }

  // 新增：预加载用户缓存数据
  Future<void> _preloadUserCache() async {
    if (_currentUser == null || _accessToken == null) return;

    // 并行加载偏好设置和收藏数据
    final prefsFuture = _getUserPreferences();
    final favoritesFuture = _getUserFavorites();

    _cachedPreferences = await prefsFuture;

    final favorites = await favoritesFuture;
    _favoriteQuoteIds.clear();
    _favoriteQuoteIds.addAll(favorites);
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

      // 优化：减少调试打印，只在开发环境输出
      if (kDebugMode) {
        print('=== 注册开始 ===');
        print("username: '$username'");
        print("email: '$email'");
      }

      final requestBody = {
        'username': username,
        'email': email,
        'password': password,
        'nickname': nickname ?? username,
        'avatar': avatar ?? '',
      };

      // 发送注册请求到后端API
      final response = await http.post(
        Uri.parse(_registerEndpoint),
        headers: {
          'Content-Type': 'application/json',
        },
        body: json.encode(requestBody),
      );

      // 打印原始响应内容，便于调试
      if (kDebugMode) {
        print('注册请求状态码: ${response.statusCode}');
        print('注册请求原始响应: ${response.body}');
      }

      if (response.statusCode == 200) {
        try {
          // 解析响应数据，使用utf8.decode处理编码
          final responseBody = utf8.decode(response.bodyBytes);
          final responseData = json.decode(responseBody);
          final accessToken = responseData['access_token'];
          final userData = responseData['user'];

          // 创建用户对象
          final savedUser = User(
            id: userData['id'],
            username: userData['username'],
            email: userData['email'],
            nickname: userData['nickname'],
            avatar: userData['avatar'],
            avatarColor: userData['avatar_color'],
            createdAt: DateTime.parse(userData['created_at']),
            updatedAt: DateTime.parse(userData['updated_at']),
          );

          // 保存访问令牌和用户信息
          _currentUser = savedUser;
          _accessToken = accessToken;
          await _saveLoginUser(savedUser);
          await _saveAccessToken(accessToken);

          // 清空旧缓存，加载新用户缓存
          _cachedPreferences = null;
          _favoriteQuoteIds.clear();

          if (kDebugMode) print('=== 注册成功 ===');
          return RegistrationResult.success(savedUser);
        } catch (jsonError) {
          if (kDebugMode) {
            print('注册响应JSON解析失败: $jsonError');
          }
          return RegistrationResult.failure('注册响应格式错误，请检查后端服务');
        }
      } else {
        try {
          // 解析错误响应
          final responseBody = utf8.decode(response.bodyBytes);
          final errorData = json.decode(responseBody);
          final errorMessage = errorData['detail'] ?? '注册失败';
          if (kDebugMode) {
            print('注册失败，状态码: ${response.statusCode}');
            print('错误信息: $errorMessage');
          }
          return RegistrationResult.failure(errorMessage);
        } catch (error) {
          if (kDebugMode) {
            print('错误响应解析失败: $error');
            print('原始错误响应: ${response.body}');
          }
          return RegistrationResult.failure('服务器返回错误: ${response.statusCode}');
        }
      }
    } catch (e, st) {
      if (kDebugMode) {
        print('注册过程发生未知错误: $e');
        print('堆栈信息: $st');
      }
      return RegistrationResult.failure('注册失败: ${e.toString()}');
    }
  }

  // 从后端获取用户偏好设置
  Future<UserPreferences?> _getUserPreferences() async {
    if (_accessToken == null) return null;

    try {
      final response = await http.get(
        Uri.parse(_userPreferencesEndpoint),
        headers: {
          'Authorization': 'Bearer $_accessToken',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final responseBody = utf8.decode(response.bodyBytes);
        final prefsData = json.decode(responseBody);
        return UserPreferences(
          userId: prefsData['user_id'],
          theme: prefsData['theme'],
          language: prefsData['language'],
          enableNotifications: prefsData['enable_notifications'],
          enableAnimations: prefsData['enable_animations'],
          defaultCategory: prefsData['default_category'],
          autoPlay: prefsData['auto_play'],
          autoPlayInterval: prefsData['auto_play_interval'],
        );
      }
    } catch (e) {
      if (kDebugMode) print('获取用户偏好设置失败: $e');
    }
    return null;
  }

  // 从后端获取用户收藏的语录ID列表
  Future<List<int>> _getUserFavorites() async {
    if (_accessToken == null) return [];

    try {
      final response = await http.get(
        Uri.parse(_favoritesEndpoint),
        headers: {
          'Authorization': 'Bearer $_accessToken',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final responseBody = utf8.decode(response.bodyBytes);
        final favoritesData = json.decode(responseBody);
        return List<int>.from(favoritesData.map((f) => f['quote_id']));
      }
    } catch (e) {
      if (kDebugMode) print('获取用户收藏失败: $e');
    }
    return [];
  }

  // 保存登录用户信息到本地存储
  Future<void> _saveLoginUser(User user) async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setInt('user_id', user.id!);
    await prefs.setString('username', user.username);
    await prefs.setString('email', user.email);
  }

  // 保存访问令牌到本地存储
  Future<void> _saveAccessToken(String accessToken) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('access_token', accessToken);
  }

  // 从本地存储加载登录用户信息
  Future<void> _loadLoginUser() async {
    final prefs = await SharedPreferences.getInstance();

    final userId = prefs.getInt('user_id');
    final username = prefs.getString('username');
    final email = prefs.getString('email');
    final accessToken = prefs.getString('access_token');

    if (userId != null &&
        username != null &&
        email != null &&
        accessToken != null) {
      try {
        // 从后端API获取完整的用户信息
        final response = await http.get(
          Uri.parse(_userProfileEndpoint),
          headers: {
            'Authorization': 'Bearer $accessToken',
            'Content-Type': 'application/json',
          },
        );

        if (response.statusCode == 200) {
          final responseBody = utf8.decode(response.bodyBytes);
          final userData = json.decode(responseBody);
          final user = User(
            id: userData['id'],
            username: userData['username'],
            email: userData['email'],
            nickname: userData['nickname'],
            avatar: userData['avatar'],
            avatarColor: userData['avatar_color'],
            createdAt: DateTime.parse(userData['created_at']),
            updatedAt: DateTime.parse(userData['updated_at']),
          );

          _currentUser = user;
          _accessToken = accessToken;
          // 预加载用户缓存数据
          await _preloadUserCache();
        } else {
          // 后端API查询失败，清除本地存储的无效信息
          await prefs.remove('user_id');
          await prefs.remove('username');
          await prefs.remove('email');
          await prefs.remove('access_token');
          if (kDebugMode) print('从后端加载用户信息失败，已清除本地存储');
        }
      } catch (e) {
        // API请求失败，清除本地存储的无效信息
        await prefs.remove('user_id');
        await prefs.remove('username');
        await prefs.remove('email');
        await prefs.remove('access_token');
        if (kDebugMode) print('加载用户信息失败，已清除本地存储: $e');
      }
    }
  }

  Future<LoginResult> login(String username, String password) async {
    try {
      // 发送登录请求到后端API
      final response = await http.post(
        Uri.parse(_loginEndpoint),
        headers: {
          'Content-Type': 'application/x-www-form-urlencoded',
        },
        body: {
          'username': username,
          'password': password,
        },
      );

      // 打印原始响应内容，便于调试
      if (kDebugMode) {
        print('登录请求状态码: ${response.statusCode}');
        print('登录请求原始响应: ${response.body}');
      }

      if (response.statusCode == 200) {
        try {
          // 解析响应数据，使用utf8.decode处理编码
          final responseBody = utf8.decode(response.bodyBytes);
          final responseData = json.decode(responseBody);
          final accessToken = responseData['access_token'];

          // 使用token获取用户信息
          final userResponse = await http.get(
            Uri.parse(_userProfileEndpoint),
            headers: {
              'Authorization': 'Bearer $accessToken',
              'Content-Type': 'application/json',
            },
          );

          if (userResponse.statusCode == 200) {
            try {
              final userResponseBody = utf8.decode(userResponse.bodyBytes);
              final userData = json.decode(userResponseBody);

              // 创建用户对象
              final user = User(
                id: userData['id'],
                username: userData['username'],
                email: userData['email'],
                nickname: userData['nickname'],
                avatar: userData['avatar'],
                avatarColor: userData['avatar_color'],
                createdAt: DateTime.parse(userData['created_at']),
                updatedAt: DateTime.parse(userData['updated_at']),
              );

              // 保存访问令牌和用户信息
              _currentUser = user;
              _accessToken = accessToken;
              await _saveLoginUser(user);
              await _saveAccessToken(accessToken);

              // 预加载用户缓存数据
              await _preloadUserCache();

              return LoginResult.success(user);
            } catch (userJsonError) {
              if (kDebugMode) {
                print('用户信息JSON解析失败: $userJsonError');
                print('原始用户信息响应: ${userResponse.body}');
              }
              return LoginResult.failure('用户信息格式错误');
            }
          } else {
            return LoginResult.failure('获取用户信息失败');
          }
        } catch (jsonError) {
          if (kDebugMode) {
            print('登录响应JSON解析失败: $jsonError');
          }
          return LoginResult.failure('登录响应格式错误，请检查后端服务');
        }
      } else if (response.statusCode == 401) {
        return LoginResult.failure('用户名或密码错误');
      } else {
        try {
          // 解析错误响应
          final responseBody = utf8.decode(response.bodyBytes);
          final errorData = json.decode(responseBody);
          final errorMessage = errorData['detail'] ?? '登录失败';
          return LoginResult.failure(errorMessage);
        } catch (error) {
          if (kDebugMode) {
            print('错误响应解析失败: $error');
            print('原始错误响应: ${response.body}');
          }
          return LoginResult.failure('服务器返回错误: ${response.statusCode}');
        }
      }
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
    _accessToken = null;
    // 清空缓存
    _cachedPreferences = null;
    _favoriteQuoteIds.clear();

    final prefs = await SharedPreferences.getInstance();
    // 清除所有保存的用户信息和访问令牌
    await prefs.remove('user_id');
    await prefs.remove('username');
    await prefs.remove('email');
    await prefs.remove('access_token');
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
    if (_currentUser == null || _accessToken == null) return false;

    try {
      // 检查是否需要上传头像文件
      if (avatar != null && File(avatar).existsSync()) {
        // 使用MultipartRequest上传头像文件
        final request = http.MultipartRequest(
          'POST',
          Uri.parse(_userProfileEndpoint),
        );

        // 添加认证头
        request.headers['Authorization'] = 'Bearer $_accessToken';

        // 添加昵称字段（如果提供）
        if (nickname != null) {
          request.fields['nickname'] = nickname;
        }

        // 添加头像文件
        request.files.add(await http.MultipartFile.fromPath('avatar', avatar));

        // 发送请求
        final response = await request.send();
        final responseBody = await response.stream.bytesToString();

        if (kDebugMode) {
          print('上传头像响应状态码: ${response.statusCode}');
          print('上传头像响应内容: $responseBody');
        }

        if (response.statusCode == 200) {
          // 解析响应
          final responseData = json.decode(responseBody);
          final updatedAvatar = responseData['avatar'] ?? avatar;

          // 更新本地用户信息
          final updatedUser = _currentUser!.copyWith(
            nickname: nickname ?? _currentUser!.nickname,
            avatar: updatedAvatar,
          );
          _currentUser = updatedUser;

          // 更新本地存储
          await _saveLoginUser(updatedUser);

          return true;
        } else {
          if (kDebugMode) {
            print('更新用户资料失败: ${response.statusCode}');
            print('响应内容: $responseBody');
          }
          return false;
        }
      } else {
        // 普通JSON更新（用于昵称或网络头像URL）
        final updateData = {
          if (nickname != null) 'nickname': nickname,
          if (avatar != null) 'avatar': avatar,
        };

        // 发送更新请求到后端API
        final response = await http.put(
          Uri.parse(_userProfileEndpoint),
          headers: {
            'Authorization': 'Bearer $_accessToken',
            'Content-Type': 'application/json',
          },
          body: json.encode(updateData),
        );

        if (kDebugMode) {
          print('更新资料响应状态码: ${response.statusCode}');
          print('更新资料响应内容: ${response.body}');
        }

        if (response.statusCode == 200) {
          // 更新本地用户信息
          final updatedUser = _currentUser!.copyWith(
            nickname: nickname ?? _currentUser!.nickname,
            avatar: avatar ?? _currentUser!.avatar,
          );
          _currentUser = updatedUser;

          // 更新本地存储
          await _saveLoginUser(updatedUser);

          return true;
        } else {
          if (kDebugMode) {
            print('更新用户资料失败: ${response.statusCode}');
            print('响应内容: ${response.body}');
          }
          return false;
        }
      }
    } catch (e) {
      if (kDebugMode) print('更新用户资料失败: $e');
      return false;
    }
  }

  // 优化：优先返回缓存的偏好设置
  Future<UserPreferences?> getUserPreferences() async {
    if (_currentUser == null || _accessToken == null) return null;

    // 有缓存直接返回
    if (_cachedPreferences != null) return _cachedPreferences;

    // 无缓存则从后端API查询并更新缓存
    final prefs = await _getUserPreferences();
    _cachedPreferences = prefs;
    return prefs;
  }

  Future<bool> updateUserPreferences(UserPreferences preferences) async {
    if (_currentUser == null || _accessToken == null) return false;

    try {
      final updatedPreferences =
          preferences.copyWith(userId: _currentUser!.id!);

      // 发送更新请求到后端API
      final response = await http.put(
        Uri.parse(_userPreferencesEndpoint),
        headers: {
          'Authorization': 'Bearer $_accessToken',
          'Content-Type': 'application/json',
        },
        body: json.encode({
          'theme': updatedPreferences.theme,
          'language': updatedPreferences.language,
          'enable_notifications': updatedPreferences.enableNotifications,
          'enable_animations': updatedPreferences.enableAnimations,
          'default_category': updatedPreferences.defaultCategory,
          'auto_play': updatedPreferences.autoPlay,
          'auto_play_interval': updatedPreferences.autoPlayInterval,
        }),
      );

      if (response.statusCode == 200) {
        // 更新缓存
        _cachedPreferences = updatedPreferences;
        return true;
      } else {
        if (kDebugMode) {
          print('更新用户偏好失败: ${response.statusCode}');
          print('响应内容: ${response.body}');
        }
        return false;
      }
    } catch (e) {
      if (kDebugMode) print('更新用户偏好失败: $e');
      return false;
    }
  }

  Future<bool> addFavorite(int quoteId) async {
    if (_currentUser == null || _accessToken == null) return false;

    try {
      // 先更新缓存，提升响应速度
      if (!_favoriteQuoteIds.contains(quoteId)) {
        _favoriteQuoteIds.add(quoteId);
      }

      // 发送添加收藏请求到后端API
      final response = await http.post(
        Uri.parse('$_favoritesEndpoint/$quoteId'),
        headers: {
          'Authorization': 'Bearer $_accessToken',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        return true;
      } else {
        // API失败回滚缓存
        _favoriteQuoteIds.remove(quoteId);
        if (kDebugMode) {
          print('添加收藏失败: ${response.statusCode}');
          print('响应内容: ${response.body}');
        }
        return false;
      }
    } catch (e) {
      // 网络失败回滚缓存
      _favoriteQuoteIds.remove(quoteId);
      if (kDebugMode) print('添加收藏失败: $e');
      return false;
    }
  }

  Future<bool> removeFavorite(int quoteId) async {
    if (_currentUser == null || _accessToken == null) return false;

    try {
      // 先更新缓存
      if (_favoriteQuoteIds.contains(quoteId)) {
        _favoriteQuoteIds.remove(quoteId);
      }

      // 发送移除收藏请求到后端API
      final response = await http.delete(
        Uri.parse('$_favoritesEndpoint/$quoteId'),
        headers: {
          'Authorization': 'Bearer $_accessToken',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        return true;
      } else {
        // API失败回滚缓存
        _favoriteQuoteIds.add(quoteId);
        if (kDebugMode) {
          print('移除收藏失败: ${response.statusCode}');
          print('响应内容: ${response.body}');
        }
        return false;
      }
    } catch (e) {
      // 网络失败回滚缓存
      _favoriteQuoteIds.add(quoteId);
      if (kDebugMode) print('移除收藏失败: $e');
      return false;
    }
  }

  // 优化：优先从缓存判断收藏状态，无需查询API
  Future<bool> isFavorite(int quoteId) async {
    if (_currentUser == null || _accessToken == null) return false;

    // 缓存存在直接返回
    if (_favoriteQuoteIds.contains(quoteId)) return true;
    if (_favoriteQuoteIds.isNotEmpty) return false;

    // 缓存为空时查询后端API并更新缓存
    try {
      final response = await http.get(
        Uri.parse('$_favoritesEndpoint/check/$quoteId'),
        headers: {
          'Authorization': 'Bearer $_accessToken',
          'Content-Type': 'application/json',
        },
      );

      final isFav = response.statusCode == 200;
      if (isFav) {
        _favoriteQuoteIds.add(quoteId);
      }
      return isFav;
    } catch (e) {
      if (kDebugMode) print('检查收藏状态失败: $e');
      return false;
    }
  }

  Future<List<UserFavorite>> getUserFavorites() async {
    if (_currentUser == null || _accessToken == null) return [];

    try {
      // 从后端API获取收藏的语录ID列表
      final response = await http.get(
        Uri.parse(_favoritesEndpoint),
        headers: {
          'Authorization': 'Bearer $_accessToken',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final responseBody = utf8.decode(response.bodyBytes);
        final favoritesData = json.decode(responseBody);
        final favoriteQuoteIds =
            List<int>.from(favoritesData.map((f) => f['quote_id']));

        // 更新本地缓存
        _favoriteQuoteIds.clear();
        _favoriteQuoteIds.addAll(favoriteQuoteIds);

        // 返回模拟的UserFavorite对象以保持兼容性
        return favoriteQuoteIds
            .map((quoteId) => UserFavorite(
                userId: _currentUser!.id!,
                quoteId: quoteId,
                createdAt: DateTime.now()))
            .toList();
      }
    } catch (e) {
      if (kDebugMode) print('获取用户收藏失败: $e');
    }
    return [];
  }

  // 获取用户收藏的完整名言列表
  Future<List<Quote>> getFavoriteQuotes() async {
    if (_currentUser == null || _accessToken == null) return [];

    try {
      // 1. 先获取收藏的quote_id列表
      final favoritesResponse = await http.get(
        Uri.parse(_favoritesEndpoint),
        headers: {
          'Authorization': 'Bearer $_accessToken',
          'Content-Type': 'application/json',
        },
      );

      if (favoritesResponse.statusCode == 200) {
        // 关键：先用 utf8 解码 response.bodyBytes
        final responseBody = utf8.decode(favoritesResponse.bodyBytes);
        final favoritesData = json.decode(responseBody);
        final favoriteQuoteIds =
            List<int>.from(favoritesData.map((f) => f['quote_id']));

        // 2. 逐个获取完整的名言信息
        final List<Quote> quotes = [];
        for (final quoteId in favoriteQuoteIds) {
          final quoteResponse = await http.get(
            Uri.parse('$_baseUrl/quotes/$quoteId'),
            headers: {
              'Authorization': 'Bearer $_accessToken',
              'Content-Type': 'application/json',
            },
          );

          if (quoteResponse.statusCode == 200) {
            // 关键：先用 utf8 解码 response.bodyBytes
            final responseBody = utf8.decode(quoteResponse.bodyBytes);
            final quoteData = json.decode(responseBody);
            quotes.add(Quote.fromJson(quoteData));
          }
        }

        return quotes;
      }
    } catch (e) {
      if (kDebugMode) print('获取收藏名言失败: $e');
    }
    return [];
  }

  Future<bool> addReadingHistory(int quoteId, int readingDuration) async {
    if (_currentUser == null || _accessToken == null) return false;

    try {
      // 发送添加阅读历史请求到后端API
      final response = await http.post(
        Uri.parse('$_baseUrl/reading-history'),
        headers: {
          'Authorization': 'Bearer $_accessToken',
          'Content-Type': 'application/json',
        },
        body: json.encode({
          'quote_id': quoteId,
          'reading_duration': readingDuration,
        }),
      );

      if (response.statusCode == 200) {
        return true;
      } else {
        if (kDebugMode) {
          print('添加阅读历史失败: ${response.statusCode}');
          print('响应内容: ${response.body}');
        }
        return false;
      }
    } catch (e) {
      if (kDebugMode) print('添加阅读历史失败: $e');
      return false;
    }
  }

  Future<List<UserReadingHistory>> getReadingHistory({int? limit}) async {
    if (_currentUser == null || _accessToken == null) return [];

    try {
      // 发送获取阅读历史请求到后端API
      final response = await http.get(
        Uri.parse('$_baseUrl/reading-history?limit=${limit ?? 20}'),
        headers: {
          'Authorization': 'Bearer $_accessToken',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final responseBody = utf8.decode(response.bodyBytes);
        final historyData = json.decode(responseBody);
        return historyData
            .map((hData) => UserReadingHistory.fromJson(hData))
            .toList()
            .cast<UserReadingHistory>();
      }
    } catch (e) {
      if (kDebugMode) print('获取阅读历史失败: $e');
    }
    return [];
  }

  Future<UserReadingStats> getUserReadingStats() async {
    if (_currentUser == null || _accessToken == null) {
      return UserReadingStats(totalReadingTime: 0, totalReadingCount: 0);
    }

    try {
      // 发送获取阅读统计请求到后端API
      final response = await http.get(
        Uri.parse('$_baseUrl/reading-stats'),
        headers: {
          'Authorization': 'Bearer $_accessToken',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final responseBody = utf8.decode(response.bodyBytes);
        final statsData = json.decode(responseBody);
        return UserReadingStats(
          totalReadingTime: statsData['total_reading_time'],
          totalReadingCount: statsData['total_reading_count'],
        );
      }
    } catch (e) {
      if (kDebugMode) print('获取阅读统计失败: $e');
    }
    return UserReadingStats(totalReadingTime: 0, totalReadingCount: 0);
  }

  String getRandomAvatarColor() {
    final colors = [
      '#FF6B6B',
      '#4ECDC4',
      '#45B7D1',
      '#96CEB4',
      '#FFEAA7',
      '#DDA0DD',
      '#98D8C8',
      '#F7DC6F',
      '#BB8FCE',
      '#85C1E9'
    ];
    return colors[Random().nextInt(colors.length)];
  }

  // ===== 角色评价相关方法 =====
  Future<List<CharacterComment>> getCharacterComments(int quoteId) async {
    try {
      // 发送获取角色评价请求到后端API
      final response = await http.get(
        Uri.parse('$_baseUrl/character-comments/$quoteId'),
        headers: {
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        // 关键：先用 utf8 解码 response.bodyBytes
        final responseBody = utf8.decode(response.bodyBytes);
        final commentsData = json.decode(responseBody);
        return commentsData
            .map((cData) => CharacterComment.fromJson(cData))
            .toList()
            .cast<CharacterComment>();
      }
    } catch (e) {
      if (kDebugMode) print('获取角色评价失败: $e');
    }
    return [];
  }

  // 这些方法可能只在管理员端使用
  Future<void> addCharacterComment(CharacterComment comment) async {
    if (_accessToken == null) return;

    try {
      // 发送添加角色评价请求到后端API
      await http.post(
        Uri.parse('$_baseUrl/character-comments'),
        headers: {
          'Authorization': 'Bearer $_accessToken',
          'Content-Type': 'application/json',
        },
        body: json.encode({
          'quote_id': comment.quoteId,
          'content': comment.content,
        }),
      );
    } catch (e) {
      if (kDebugMode) print('添加角色评价失败: $e');
    }
  }

  Future<void> deleteCharacterComment(int commentId) async {
    if (_accessToken == null) return;

    try {
      // 发送删除角色评价请求到后端API
      await http.delete(
        Uri.parse('$_baseUrl/character-comments/$commentId'),
        headers: {
          'Authorization': 'Bearer $_accessToken',
          'Content-Type': 'application/json',
        },
      );
    } catch (e) {
      if (kDebugMode) print('删除角色评价失败: $e');
    }
  }

  // ===== 用户评论相关方法 =====
  Future<List<UserComment>> getUserComments(int quoteId) async {
    try {
      // 发送获取用户评论请求到后端API
      final response = await http.get(
        Uri.parse('$_baseUrl/comments/$quoteId'),
        headers: {
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        // 关键：先用 utf8 解码 response.bodyBytes
        final responseBody = utf8.decode(response.bodyBytes);
        final commentsData = json.decode(responseBody);
        return commentsData
            .map((cData) => UserComment.fromJson(cData))
            .toList()
            .cast<UserComment>();
      }
    } catch (e) {
      if (kDebugMode) print('获取用户评论失败: $e');
    }
    return [];
  }

  // 获取当前用户的评论列表
  Future<List<UserComment>> getMyComments() async {
    if (_currentUser == null || _accessToken == null) return [];

    try {
      // 发送获取当前用户评论请求到后端API
      final response = await http.get(
        Uri.parse('$_baseUrl/comments/my'),
        headers: {
          'Authorization': 'Bearer $_accessToken',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final responseBody = utf8.decode(response.bodyBytes);
        final commentsData = json.decode(responseBody);
        return commentsData
            .map((cData) => UserComment.fromJson(cData))
            .toList()
            .cast<UserComment>();
      }
    } catch (e) {
      if (kDebugMode) print('获取我的评论失败: $e');
    }
    return [];
  }

  // 获取当前用户收到的回复列表
  Future<List<UserComment>> getReceivedReplies() async {
    if (_currentUser == null || _accessToken == null) return [];

    try {
      // 发送获取当前用户收到的回复请求到后端API
      final response = await http.get(
        Uri.parse('$_baseUrl/comments/replies'),
        headers: {
          'Authorization': 'Bearer $_accessToken',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final responseBody = utf8.decode(response.bodyBytes);
        final repliesData = json.decode(responseBody);
        return repliesData
            .map((rData) => UserComment.fromJson(rData))
            .toList()
            .cast<UserComment>();
      }
    } catch (e) {
      if (kDebugMode) print('获取收到的回复失败: $e');
    }
    return [];
  }

  Future<List<UserComment>> getReplies(int commentId) async {
    try {
      // 发送获取回复请求到后端API
      final response = await http.get(
        Uri.parse('$_baseUrl/comments/replies/$commentId'),
        headers: {
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final responseBody = utf8.decode(response.bodyBytes);
        final repliesData = json.decode(responseBody);
        return repliesData
            .map((rData) => UserComment.fromJson(rData))
            .toList()
            .cast<UserComment>();
      }
    } catch (e) {
      if (kDebugMode) print('获取回复失败: $e');
    }
    return [];
  }

  Future<bool> addUserComment(int quoteId, String content) async {
    if (_currentUser == null || _accessToken == null) {
      if (kDebugMode) print('添加评论失败: 用户未登录');
      return false;
    }

    try {
      // 打印调试信息
      if (kDebugMode) {
        print('=== 添加评论开始 ===');
        print('quoteId: $quoteId');
        print('content: $content');
        print('API URL: $_baseUrl/comments');
      }

      // 发送添加评论请求到后端API
      final response = await http.post(
        Uri.parse('$_baseUrl/comments'),
        headers: {
          'Authorization': 'Bearer $_accessToken',
          'Content-Type': 'application/json',
        },
        body: json.encode({
          'quote_id': quoteId,
          'content': content,
        }),
      );

      // 打印响应信息
      if (kDebugMode) {
        print('添加评论响应状态码: ${response.statusCode}');
        print('添加评论响应内容: ${response.body}');
      }

      if (response.statusCode == 200) {
        return true;
      } else {
        if (kDebugMode) {
          print('添加评论失败: ${response.statusCode}');
          print('响应内容: ${response.body}');
        }
        return false;
      }
    } catch (e) {
      if (kDebugMode) print('添加评论失败: $e');
      return false;
    }
  }

  Future<bool> addReply(
      int parentCommentId, int quoteId, String content) async {
    if (_currentUser == null || _accessToken == null) return false;

    try {
      // 发送添加回复请求到后端API
      final response = await http.post(
        Uri.parse('$_baseUrl/comments'),
        headers: {
          'Authorization': 'Bearer $_accessToken',
          'Content-Type': 'application/json',
        },
        body: json.encode({
          'quote_id': quoteId,
          'content': content,
          'parent_id': parentCommentId,
        }),
      );

      if (response.statusCode == 200) {
        return true;
      } else {
        if (kDebugMode) {
          print('添加回复失败: ${response.statusCode}');
          print('响应内容: ${response.body}');
        }
        return false;
      }
    } catch (e) {
      if (kDebugMode) print('添加回复失败: $e');
      return false;
    }
  }

  // ===== 言溯AI相关方法 =====
  /// 调用言溯AI生成回答
  Future<Map<String, dynamic>?> chatWithYanSu(String text) async {
    if (_currentUser == null || _accessToken == null) return null;

    try {
      final result = await _yanSuAIService.chat(text, _accessToken!);
      return result;
    } catch (e) {
      if (kDebugMode) print('言溯AI聊天失败: $e');
    }
    return null;
  }

  /// 获取言溯AI示例问答
  Future<List<Map<String, dynamic>>?> getYanSuExamples() async {
    try {
      final examples = await _yanSuAIService.getExamples();
      return examples;
    } catch (e) {
      if (kDebugMode) print('获取言溯AI示例失败: $e');
    }
    return null;
  }

  /// 生成言溯AI回答（简化版本，仅返回文本）
  Future<String> generateYanSuAnswer(String message) async {
    try {
      // 使用 YanSuAIService 调用 DeepSeek API
      final result = await _yanSuAIService.chat(message, _accessToken ?? '');
      if (result != null && result.containsKey('answer')) {
        return result['answer'].toString();
      } else {
        throw Exception('生成回答失败');
      }
    } catch (e) {
      print('连接言溯AI失败: $e');
      return "连接失败，请检查模型状态。";
    }
  }

  // ===== 苏轼AI相关方法 =====
  /// 调用苏轼AI生成回答
  Future<Map<String, dynamic>?> chatWithSuShi(String text) async {
    if (_currentUser == null || _accessToken == null) return null;

    try {
      final result = await _suShiAIService.chat(text, _accessToken!);
      return result;
    } catch (e) {
      if (kDebugMode) print('苏轼AI聊天失败: $e');
    }
    return null;
  }

  /// 获取苏轼AI示例问答
  Future<List<Map<String, dynamic>>?> getSuShiExamples() async {
    try {
      final examples = await _suShiAIService.getExamples();
      return examples;
    } catch (e) {
      if (kDebugMode) print('获取苏轼AI示例失败: $e');
    }
    return null;
  }

  /// 生成苏轼AI回答（简化版本，仅返回文本）
  Future<String> generateSuShiAnswer(String message) async {
    try {
      // 使用 SuShiAIService 调用 DeepSeek API
      final result = await _suShiAIService.chat(message, _accessToken ?? '');
      if (result != null && result.containsKey('result')) {
        return result['result'].toString();
      } else {
        throw Exception('生成回答失败');
      }
    } catch (e) {
      print('连接苏轼AI失败: $e');
      return "今日风大，老夫有些倦了，改日再与君细谈。";
    }
  }

  Future<bool> deleteUserComment(int commentId) async {
    if (_currentUser == null || _accessToken == null) return false;

    try {
      // 发送删除评论请求到后端API
      final response = await http.delete(
        Uri.parse('$_baseUrl/comments/$commentId'),
        headers: {
          'Authorization': 'Bearer $_accessToken',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        return true;
      } else {
        if (kDebugMode) {
          print('删除评论失败: ${response.statusCode}');
          print('响应内容: ${response.body}');
        }
        return false;
      }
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
