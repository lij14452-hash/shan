import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:sqflite_common/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import '../models/quote.dart';
import '../models/user.dart';
import '../models/comment.dart';
import '../models/persona.dart';
import '../models/persona_analysis.dart';
import '../repositories/quote_repository.dart';
import '../repositories/user_repository.dart';
import '../repositories/user_behavior_repository.dart';
import '../repositories/comment_repository.dart';
import '../types/quote_id.dart';
import '../types/user_id.dart';
import '../types/user_preferences_id.dart';
import 'migration_service.dart';
import 'database_migration_service.dart';

class DatabaseService
    implements
        QuoteRepository,
        UserRepository,
        UserBehaviorRepository,
        CommentRepository {
  static final DatabaseService _instance = DatabaseService._internal();
  factory DatabaseService() => _instance;
  DatabaseService._internal();

  late Database _db;
  bool _isInitialized = false;

  @override
  Future<void> init() async {
    if (_isInitialized) return;

    // 配置数据库工厂
    if (kIsWeb) {
      databaseFactory = databaseFactoryFfiWeb;
    } else {
      // 在非Web平台上需要初始化SQLite环境
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }

    // 打开数据库
    if (kIsWeb) {
      _db = await databaseFactoryFfiWeb.openDatabase(
        'sentensense',
        options: OpenDatabaseOptions(
          version: 1,
          onCreate: _onCreate,
        ),
      );
    } else {
      // 尝试使用path_provider获取应用文档目录
      final directory = await getApplicationDocumentsDirectory();
      final path = join(directory.path, 'sentensense.db');
      print('数据库路径: $path');

      // 确保目录存在
      await Directory(directory.path).create(recursive: true);

      _db = await databaseFactory.openDatabase(
        path,
        options: OpenDatabaseOptions(
          version: 1,
          onCreate: _onCreate,
        ),
      );
    }

    // 确保数据库使用UTF-8编码
    try {
      await db.rawQuery('PRAGMA encoding = "UTF-8";');
      print('数据库编码设置为UTF-8');
    } catch (e) {
      print('设置数据库编码失败: $e');
    }

    _isInitialized = true;
    print('数据库初始化成功');
  }

  Database get db {
    if (!_isInitialized) {
      throw Exception('数据库未初始化，请先调用init()方法');
    }
    return _db;
  }

  @override
  Future<bool> isDatabaseConnected() async {
    try {
      final result = await db.rawQuery('SELECT 1');
      print('数据库连接测试成功: $result');
      return result.isNotEmpty;
    } catch (e) {
      print('数据库连接测试失败: $e');
      return false;
    }
  }

  @override
  Future<void> initAndMigrate() async {
    await init();
    final migrationService = MigrationService();
    await migrationService.performMigrationIfNeeded();

    // 执行数据库结构更新
    final databaseMigrationService = DatabaseMigrationService();
    if (await databaseMigrationService.needsStructureUpdate()) {
      await databaseMigrationService.updateDatabaseStructure();
    }
  }

  // ===== Persona 相关操作 =====
  Future<Persona?> getPersonaById(String id) async {
    final List<Map<String, dynamic>> maps =
        await db.query('personas', where: 'id = ?', whereArgs: [id]);
    if (maps.isEmpty) return null;
    return Persona.fromMap(maps.first);
  }

  Future<List<Persona>> getAllPersonas() async {
    final List<Map<String, dynamic>> maps = await db.query('personas');
    return List.generate(maps.length, (i) => Persona.fromMap(maps[i]));
  }

  Future<int> insertPersona(Persona persona) async {
    return await db.insert('personas', persona.toMap());
  }

  Future<bool> updatePersona(Persona persona) async {
    final rowsAffected = await db.update(
      'personas',
      persona.toMap(),
      where: 'id = ?',
      whereArgs: [persona.id],
    );
    return rowsAffected > 0;
  }

  Future<bool> deletePersona(String id) async {
    final rowsAffected =
        await db.delete('personas', where: 'id = ?', whereArgs: [id]);
    return rowsAffected > 0;
  }

  // ===== Persona Analysis 相关操作 =====
  Future<PersonaAnalysis?> getPersonaAnalysisByQuoteAndPersona(
      int quoteId, String personaId) async {
    final List<Map<String, dynamic>> maps = await db.query(
      'persona_analyses',
      where: 'quote_id = ? AND persona_id = ?',
      whereArgs: [quoteId, personaId],
    );
    if (maps.isEmpty) return null;
    return PersonaAnalysis.fromMap(maps.first);
  }

  Future<List<PersonaAnalysis>> getPersonaAnalysesByQuote(int quoteId) async {
    final List<Map<String, dynamic>> maps = await db.query(
      'persona_analyses',
      where: 'quote_id = ?',
      whereArgs: [quoteId],
    );
    return List.generate(maps.length, (i) => PersonaAnalysis.fromMap(maps[i]));
  }

  Future<List<PersonaAnalysis>> getPersonaAnalysesByPersona(
      String personaId) async {
    final List<Map<String, dynamic>> maps = await db.query(
      'persona_analyses',
      where: 'persona_id = ?',
      whereArgs: [personaId],
    );
    return List.generate(maps.length, (i) => PersonaAnalysis.fromMap(maps[i]));
  }

  Future<int> insertPersonaAnalysis(PersonaAnalysis analysis) async {
    return await db.insert('persona_analyses', analysis.toMap());
  }

  Future<bool> updatePersonaAnalysis(PersonaAnalysis analysis) async {
    final rowsAffected = await db.update(
      'persona_analyses',
      analysis.toMap(),
      where: 'id = ?',
      whereArgs: [analysis.id],
    );
    return rowsAffected > 0;
  }

  Future<bool> deletePersonaAnalysis(int id) async {
    final rowsAffected =
        await db.delete('persona_analyses', where: 'id = ?', whereArgs: [id]);
    return rowsAffected > 0;
  }

  @override
  Future<bool> testBasicOperation() async {
    try {
      print('开始测试基本数据库操作...');
      print('获取数据库实例成功');

      final testId = DateTime.now().millisecondsSinceEpoch;
      print('测试ID: $testId');

      print('尝试插入测试数据...');
      await db.insert('migration_tracker', {
        'id': testId,
        'migration_name': 'test_connection',
        'completed_at': testId,
      });
      print('插入成功');

      print('尝试查询测试数据...');
      final result = await db.query(
        'migration_tracker',
        where: 'id = ?',
        whereArgs: [testId],
      );
      print('查询结果: $result');

      if (result.isNotEmpty) {
        print('尝试删除测试数据...');
        await db.delete(
          'migration_tracker',
          where: 'id = ?',
          whereArgs: [testId],
        );
        print('删除成功');
        return true;
      }

      return false;
    } catch (e) {
      print('基本操作测试失败 - 错误详情:');
      print('错误类型: ${e.runtimeType}');
      print('错误信息: $e');
      print('堆栈跟踪: ${StackTrace.current}');
      return false;
    }
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS migration_tracker(
        id INTEGER PRIMARY KEY,
        migration_name TEXT NOT NULL UNIQUE,
        completed_at INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE quotes(
        id INTEGER PRIMARY KEY,
        text TEXT NOT NULL,
        author TEXT NOT NULL,
        source TEXT,
        category TEXT NOT NULL,
        tags TEXT NOT NULL,
        priority INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE INDEX idx_category ON quotes(category)
    ''');

    await db.execute('''
      CREATE INDEX idx_priority ON quotes(priority)
    ''');

    await db.execute('''
      CREATE TABLE users(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        username TEXT NOT NULL,
        email TEXT NOT NULL,
        password_hash TEXT NOT NULL,
        nickname TEXT NOT NULL DEFAULT '',
        avatar TEXT,
        avatar_color TEXT NOT NULL,
        is_active INTEGER NOT NULL DEFAULT 1,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL,
        last_login_at INTEGER
      )
    ''');

    await db
        .execute('CREATE UNIQUE INDEX idx_users_username ON users(username)');
    await db.execute('CREATE UNIQUE INDEX idx_users_email ON users(email)');

    await db.execute('''
      CREATE TABLE user_preferences(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL,
        theme TEXT NOT NULL DEFAULT 'light',
        language TEXT NOT NULL DEFAULT 'zh-CN',
        enable_notifications INTEGER NOT NULL DEFAULT 1,
        enable_animations INTEGER NOT NULL DEFAULT 1,
        default_category TEXT NOT NULL DEFAULT '人生感悟',
        auto_play INTEGER NOT NULL DEFAULT 0,
        auto_play_interval INTEGER NOT NULL DEFAULT 30,
        FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE user_favorites(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL,
        quote_id INTEGER NOT NULL,
        created_at INTEGER NOT NULL,
        FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE,
        FOREIGN KEY (quote_id) REFERENCES quotes (id) ON DELETE CASCADE,
        UNIQUE(user_id, quote_id)
      )
    ''');

    await db.execute('''
      CREATE TABLE user_reading_history(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL,
        quote_id INTEGER NOT NULL,
        read_at INTEGER NOT NULL,
        FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE,
        FOREIGN KEY (quote_id) REFERENCES quotes (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS user_progress(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL,
        quote_id INTEGER NOT NULL,
        progress INTEGER NOT NULL DEFAULT 0,
        completed_at INTEGER,
        FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE,
        FOREIGN KEY (quote_id) REFERENCES quotes (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS character_comments(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        quote_id INTEGER NOT NULL,
        character_name TEXT NOT NULL,
        character_source TEXT NOT NULL,
        content TEXT NOT NULL,
        tone TEXT NOT NULL,
        created_at INTEGER NOT NULL,
        FOREIGN KEY (quote_id) REFERENCES quotes (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS user_comments(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        quote_id INTEGER NOT NULL,
        user_id INTEGER NOT NULL,
        content TEXT NOT NULL,
        parent_id INTEGER,
        created_at INTEGER NOT NULL,
        FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE,
        FOREIGN KEY (quote_id) REFERENCES quotes (id) ON DELETE CASCADE,
        FOREIGN KEY (parent_id) REFERENCES user_comments (id) ON DELETE CASCADE
      )
    ''');

    // 创建索引以提高查询性能
    await db.execute('''
      CREATE INDEX idx_character_comments_quote_id ON character_comments(quote_id)
    ''');

    await db.execute('''
      CREATE INDEX idx_user_comments_quote_id ON user_comments(quote_id)
    ''');

    await db.execute('''
      CREATE INDEX idx_user_comments_parent_id ON user_comments(parent_id)
    ''');

    await db.execute('''
      CREATE INDEX idx_user_favorites_user_id ON user_favorites(user_id)
    ''');

    await db.execute('''
      CREATE INDEX idx_user_reading_history_user_id ON user_reading_history(user_id)
    ''');
  }

  @override
  Future<List<Quote>> getAllQuotes() async {
    final List<Map<String, dynamic>> maps =
        await db.rawQuery('SELECT * FROM quotes ORDER BY RANDOM()');
    return List.generate(maps.length, (i) => Quote.fromMap(maps[i]));
  }

  @override
  Future<int> getTotalQuotesCount() async {
    final result = await db.rawQuery('SELECT COUNT(*) as count FROM quotes');
    return result.first['count'] as int? ?? 0;
  }

  @override
  Future<Quote?> getQuoteById(QuoteId id) async {
    final List<Map<String, dynamic>> maps =
        await db.query('quotes', where: 'id = ?', whereArgs: [id.asInt]);
    if (maps.isEmpty) return null;
    return Quote.fromMap(maps.first);
  }

  Future<List<Quote>> getQuotesByCategory(String category) async {
    final List<Map<String, dynamic>> maps = await db.query(
      'quotes',
      where: 'category = ?',
      whereArgs: [category],
    );
    return List.generate(maps.length, (i) => Quote.fromMap(maps[i]));
  }

  @override
  Future<List<Quote>> searchQuotes(String query) async {
    final List<Map<String, dynamic>> maps = await db.query(
      'quotes',
      where: 'text LIKE ? OR author LIKE ? OR category LIKE ?',
      whereArgs: ['%$query%', '%$query%', '%$query%'],
    );
    return List.generate(maps.length, (i) => Quote.fromMap(maps[i]));
  }

  @override
  Future<QuoteId> insertQuote(Quote quote) async {
    // 检查是否已存在相同的句子
    final existingQuotes = await db.query(
      'quotes',
      where: 'text = ?',
      whereArgs: [quote.text],
    );

    if (existingQuotes.isNotEmpty) {
      // 已存在相同句子，返回现有ID
      return QuoteId.fromInt(existingQuotes.first['id'] as int);
    }

    // 不存在重复，插入新句子
    final id = await db.insert('quotes', quote.toMap());
    return QuoteId.fromInt(id);
  }

  @override
  Future<bool> updateQuote(Quote quote) async {
    final rowsAffected = await db.update(
      'quotes',
      quote.toMap(),
      where: 'id = ?',
      whereArgs: [quote.id],
    );
    return rowsAffected > 0;
  }

  @override
  Future<bool> deleteQuote(QuoteId id) async {
    final rowsAffected =
        await db.delete('quotes', where: 'id = ?', whereArgs: [id.asInt]);
    return rowsAffected > 0;
  }

  Future<List<String>> getAllCategories() async {
    final List<Map<String, dynamic>> maps =
        await db.query('quotes', distinct: true, columns: ['category']);
    return List.generate(maps.length, (i) => maps[i]['category'] as String);
  }

  Future<int?> getQuoteCount() async {
    final result = await db.rawQuery('SELECT COUNT(*) as count FROM quotes');
    if (result.isEmpty) return 0;
    return result.first['count'] as int?;
  }

  @override
  Future<UserId> insertUser({
    required String username,
    required String email,
    String? nickname,
    String? avatar,
    required String passwordHash,
    required String avatarColor,
    required DateTime createdAt,
    required DateTime updatedAt,
  }) async {
    print('Starting insert for user: $username');

    try {
      final id = await db.insert(
        'users',
        {
          'username': username,
          'email': email,
          'nickname': nickname ?? '',
          'avatar': avatar ?? '',
          'password_hash': passwordHash,
          'avatar_color': avatarColor ?? '#4CAF50',
          'created_at': createdAt.millisecondsSinceEpoch ??
              DateTime.now().millisecondsSinceEpoch,
          'updated_at': updatedAt.millisecondsSinceEpoch ??
              DateTime.now().millisecondsSinceEpoch,
        },
        conflictAlgorithm: ConflictAlgorithm.abort,
      );
      return UserId.fromInt(id);
    } on DatabaseException catch (e) {
      if (e.isUniqueConstraintError()) {
        throw Exception('用户名或邮箱已存在');
      }
      print('数据库错误: $e');
      rethrow;
    } catch (e, st) {
      print('注册失败: $e');
      print('堆栈信息: $st');
      rethrow;
    }
  }

  @override
  Future<User?> getUserById(UserId id) async {
    final List<Map<String, dynamic>> maps =
        await db.query('users', where: 'id = ?', whereArgs: [id.asInt]);
    if (maps.isEmpty) return null;
    return User.fromMap(maps.first);
  }

  @override
  Future<User?> getUserByUsername(String username) async {
    final List<Map<String, dynamic>> maps = await db.query(
      'users',
      where: 'username = ?',
      whereArgs: [username],
    );
    if (maps.isEmpty) return null;
    return User.fromMap(maps.first);
  }

  @override
  Future<User?> getUserByEmail(String email) async {
    final List<Map<String, dynamic>> maps = await db.query(
      'users',
      where: 'email = ?',
      whereArgs: [email],
    );
    if (maps.isEmpty) return null;
    return User.fromMap(maps.first);
  }

  @override
  Future<bool> updateUser(User user) async {
    final userMap = user.toMap();
    final rowsAffected = await db.update(
      'users',
      userMap,
      where: 'id = ?',
      whereArgs: [user.id],
    );
    return rowsAffected > 0;
  }

  @override
  Future<void> updateUserLastLogin(UserId userId) async {
    await db.update(
      'users',
      {'last_login_at': DateTime.now().millisecondsSinceEpoch},
      where: 'id = ?',
      whereArgs: [userId.asInt],
    );
  }

  @override
  Future<UserPreferencesId> insertUserPreferences(
      UserPreferences preferences) async {
    final id = await db.insert('user_preferences', {
      'user_id': preferences.userId,
      'theme': preferences.theme,
      'language': preferences.language,
      'enable_notifications': preferences.enableNotifications ? 1 : 0,
      'enable_animations': preferences.enableAnimations ? 1 : 0,
      'default_category': preferences.defaultCategory,
      'auto_play': preferences.autoPlay ? 1 : 0,
      'auto_play_interval': preferences.autoPlayInterval,
    });
    return UserPreferencesId.fromInt(id);
  }

  @override
  Future<UserPreferences?> getUserPreferences(UserId userId) async {
    final List<Map<String, dynamic>> maps = await db.query(
      'user_preferences',
      where: 'user_id = ?',
      whereArgs: [userId.asInt],
    );
    if (maps.isEmpty) return null;
    return UserPreferences.fromMap(maps.first);
  }

  @override
  Future<bool> updateUserPreferences(UserPreferences preferences) async {
    final rowsAffected = await db.update(
      'user_preferences',
      {
        'theme': preferences.theme,
        'language': preferences.language,
        'enable_notifications': preferences.enableNotifications ? 1 : 0,
        'enable_animations': preferences.enableAnimations ? 1 : 0,
        'default_category': preferences.defaultCategory,
        'auto_play': preferences.autoPlay ? 1 : 0,
        'auto_play_interval': preferences.autoPlayInterval,
      },
      where: 'user_id = ?',
      whereArgs: [preferences.userId],
    );
    return rowsAffected > 0;
  }

  Future<int> addFavorite(int userId, int quoteId) async {
    return await db.insert('user_favorites', {
      'user_id': userId,
      'quote_id': quoteId,
      'created_at': DateTime.now().millisecondsSinceEpoch,
    });
  }

  Future<int> removeFavorite(int userId, int quoteId) async {
    return await db.delete(
      'user_favorites',
      where: 'user_id = ? AND quote_id = ?',
      whereArgs: [userId, quoteId],
    );
  }

  Future<bool> isFavorite(int userId, int quoteId) async {
    final result = await db.query(
      'user_favorites',
      where: 'user_id = ? AND quote_id = ?',
      whereArgs: [userId, quoteId],
    );
    return result.isNotEmpty;
  }

  Future<List<Quote>> getFavoriteQuotes(int userId) async {
    final List<Map<String, dynamic>> maps = await db.rawQuery('''
      SELECT q.* FROM quotes q
      INNER JOIN user_favorites f ON q.id = f.quote_id
      WHERE f.user_id = ?
      ORDER BY f.created_at DESC
    ''', [userId]);
    return List.generate(maps.length, (i) => Quote.fromMap(maps[i]));
  }

  Future<List<Quote>> getReadingHistory(int userId, {int limit = 20}) async {
    final List<Map<String, dynamic>> maps = await db.rawQuery('''
      SELECT q.* FROM quotes q
      INNER JOIN user_reading_history h ON q.id = h.quote_id
      WHERE h.user_id = ?
      GROUP BY q.id
      ORDER BY MAX(h.read_at) DESC
      LIMIT ?
    ''', [userId, limit]);
    return List.generate(maps.length, (i) => Quote.fromMap(maps[i]));
  }

  @override
  Future<User?> authenticateUser(String username, String password) async {
    final List<Map<String, dynamic>> maps = await db.query(
      'users',
      columns: [
        'id',
        'username',
        'email',
        'nickname',
        'avatar',
        'avatar_color',
        'is_active',
        'created_at',
        'updated_at',
        'last_login_at'
      ],
      where: 'username = ? AND password_hash = ? AND is_active = 1',
      whereArgs: [username, password],
    );
    if (maps.isEmpty) return null;
    return User.fromMap(maps.first);
  }

  @override
  Future<void> addUserFavorite(UserFavorite favorite) async {
    await db.insert('user_favorites', {
      'user_id': favorite.userId,
      'quote_id': favorite.quoteId,
      'created_at': favorite.createdAt.millisecondsSinceEpoch,
    });
  }

  @override
  Future<void> removeUserFavorite(UserId userId, QuoteId quoteId) async {
    await db.delete(
      'user_favorites',
      where: 'user_id = ? AND quote_id = ?',
      whereArgs: [userId.asInt, quoteId.asInt],
    );
  }

  @override
  Future<bool> isQuoteFavorite(UserId userId, QuoteId quoteId) async {
    final result = await db.query(
      'user_favorites',
      where: 'user_id = ? AND quote_id = ?',
      whereArgs: [userId.asInt, quoteId.asInt],
    );
    return result.isNotEmpty;
  }

  @override
  Future<List<UserFavorite>> getUserFavorites(UserId userId) async {
    final List<Map<String, dynamic>> maps = await db.query(
      'user_favorites',
      where: 'user_id = ?',
      orderBy: 'created_at DESC',
      whereArgs: [userId.asInt],
    );
    return List.generate(maps.length, (i) => UserFavorite.fromMap(maps[i]));
  }

  @override
  Future<void> addReadingHistory(UserReadingHistory history) async {
    await db.insert('user_reading_history', {
      'user_id': history.userId,
      'quote_id': history.quoteId,
      'read_at': history.readAt.millisecondsSinceEpoch,
    });
  }

  @override
  Future<List<UserReadingHistory>> getUserReadingHistory(UserId userId,
      {int? limit}) async {
    final List<Map<String, dynamic>> maps = await db.query(
      'user_reading_history',
      where: 'user_id = ?',
      orderBy: 'read_at DESC',
      limit: limit,
      whereArgs: [userId.asInt],
    );
    return List.generate(
        maps.length, (i) => UserReadingHistory.fromMap(maps[i]));
  }

  @override
  Future<int> getUserTotalReadingTime(UserId userId) async {
    final result = await db.rawQuery('''
      SELECT COALESCE(SUM(reading_duration), 0) as total
      FROM user_reading_history
      WHERE user_id = ?
    ''', [userId.asInt]);
    if (result.isEmpty) return 0;
    return result.first['total'] as int? ?? 0;
  }

  @override
  Future<int> getUserReadingCount(UserId userId) async {
    final result = await db.rawQuery('''
      SELECT COUNT(DISTINCT quote_id) as count
      FROM user_reading_history
      WHERE user_id = ?
    ''', [userId.asInt]);
    if (result.isEmpty) return 0;
    return result.first['count'] as int? ?? 0;
  }

  @override
  Future<List<Quote>> getQuotesByTag(String tag) async {
    final List<Map<String, dynamic>> maps = await db.query(
      'quotes',
      where: 'tags LIKE ?',
      whereArgs: ['%$tag%'],
    );
    return List.generate(maps.length, (i) => Quote.fromMap(maps[i]));
  }

  @override
  Future<List<String>> getAllTags() async {
    final List<Map<String, dynamic>> maps = await db.query('quotes');
    final Set<String> tags = {};
    for (final map in maps) {
      final tagsStr = map['tags'] as String?;
      if (tagsStr != null && tagsStr.isNotEmpty) {
        tags.addAll(tagsStr.split(',').map((t) => t.trim()));
      }
    }
    return tags.toList()..sort();
  }

  // ===== CommentRepository 实现 =====
  // 角色评价相关
  @override
  Future<List<CharacterComment>> getCharacterComments(int quoteId) async {
    final List<Map<String, dynamic>> maps = await db.query(
      'character_comments',
      where: 'quote_id = ?',
      orderBy: 'created_at ASC',
      whereArgs: [quoteId],
    );
    return List.generate(
        maps.length, (i) => CharacterComment.fromJson(maps[i]));
  }

  @override
  Future<void> addCharacterComment(CharacterComment comment) async {
    await db.insert('character_comments', comment.toJson());
  }

  @override
  Future<void> deleteCharacterComment(int commentId) async {
    await db.delete(
      'character_comments',
      where: 'id = ?',
      whereArgs: [commentId],
    );
  }

  // 用户评论相关
  @override
  Future<List<UserComment>> getUserComments(int quoteId) async {
    final List<Map<String, dynamic>> maps = await db.query(
      'user_comments',
      where: 'quote_id = ? AND parent_id IS NULL',
      orderBy: 'created_at DESC',
      whereArgs: [quoteId],
    );
    return List.generate(maps.length, (i) => UserComment.fromJson(maps[i]));
  }

  @override
  Future<List<UserComment>> getReplies(int commentId) async {
    final List<Map<String, dynamic>> maps = await db.query(
      'user_comments',
      where: 'parent_id = ?',
      orderBy: 'created_at ASC',
      whereArgs: [commentId],
    );
    return List.generate(maps.length, (i) => UserComment.fromJson(maps[i]));
  }

  @override
  Future<void> addUserComment(UserComment comment) async {
    await db.insert('user_comments', comment.toJson());
  }

  @override
  Future<void> deleteUserComment(int commentId) async {
    await db.delete(
      'user_comments',
      where: 'id = ?',
      whereArgs: [commentId],
    );
  }
}
