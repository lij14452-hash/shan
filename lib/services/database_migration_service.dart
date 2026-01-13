import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:sqflite_common/sqflite.dart';
import '../services/database_service.dart';
import '../services/migration_service.dart';

class DatabaseMigrationService {
  static final DatabaseMigrationService _instance =
      DatabaseMigrationService._internal();
  factory DatabaseMigrationService() => _instance;
  DatabaseMigrationService._internal();

  final DatabaseService _databaseService = DatabaseService();

  // 执行数据库结构更新
  Future<void> updateDatabaseStructure() async {
    try {
      debugPrint('Starting database structure update...');

      // 确保数据库已初始化
      await _databaseService.init();
      final db = _databaseService.db;

      // 1. 更新 quotes 表 - 添加书籍相关字段
      debugPrint('Updating quotes table...');

      // 检查是否已有 book_title 字段
      final columns = await db.rawQuery("PRAGMA table_info(quotes)");
      final hasBookTitle = columns.any((col) => col['name'] == 'book_title');

      if (!hasBookTitle) {
        await db.execute('ALTER TABLE quotes ADD COLUMN book_title TEXT');
        await db.execute('ALTER TABLE quotes ADD COLUMN book_id INTEGER');
        await db.execute('ALTER TABLE quotes ADD COLUMN chapter TEXT');
        await db.execute(
            'ALTER TABLE quotes ADD COLUMN created_at INTEGER DEFAULT 0');
      }

      // 2. 创建 personas 表
      debugPrint('Creating personas table...');
      await db.execute('''
        CREATE TABLE IF NOT EXISTS personas (
          id VARCHAR(50) PRIMARY KEY,  -- yansu
          display_name VARCHAR(50),     -- 言溯
          description TEXT,            -- 人格设定
          tone_style TEXT,             -- 冷静 / 理性 / 推理型
          system_prompt TEXT,          -- Prompt 核心
          created_at INTEGER DEFAULT 0
        )
      ''');

      // 3. 创建 persona_analyses 表
      debugPrint('Creating persona_analyses table...');
      await db.execute('''
        CREATE TABLE IF NOT EXISTS persona_analyses (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          quote_id INTEGER NOT NULL,
          persona_id VARCHAR(50) NOT NULL,
          content TEXT NOT NULL,
          model_version VARCHAR(50) NOT NULL DEFAULT '1.0',
          created_at INTEGER DEFAULT 0,
          UNIQUE (quote_id, persona_id),
          FOREIGN KEY (quote_id) REFERENCES quotes (id) ON DELETE CASCADE,
          FOREIGN KEY (persona_id) REFERENCES personas (id) ON DELETE CASCADE
        )
      ''');

      // 4. 创建索引
      debugPrint('Creating indices...');
      await db.execute(
          'CREATE INDEX idx_persona_analyses_quote_id ON persona_analyses(quote_id)');
      await db.execute(
          'CREATE INDEX idx_persona_analyses_persona_id ON persona_analyses(persona_id)');

      // 5. 初始化默认角色 - 言溯
      debugPrint('Initializing default personas...');
      await db.insert(
        'personas',
        {
          'id': 'yansu',
          'display_name': '言溯',
          'description':
              '小说《亲爱的阿基米德》中的角色，极端理性、逻辑至上，克制情绪，不使用煽情或抒情语言，观点直接但不过度评价他人，语气冷静、简短、有判断力，不使用比喻或华丽修辞。',
          'tone_style': '冷静/理性/推理型',
          'system_prompt':
              '你正在扮演小说《亲爱的阿基米德》中的角色【言溯】。角色特征：极端理性、逻辑至上；克制情绪，不使用煽情或抒情语言；不说空话，不安慰读者；观点直接，但不过度评价他人；语气冷静、简短、有判断力；不使用比喻或华丽修辞。你的发言应像是一种"理性旁白"或"冷静的判断"。',
          'created_at': DateTime.now().millisecondsSinceEpoch,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );

      // 6. 从 character_comments 迁移到 persona_analyses
      debugPrint(
          'Migrating data from character_comments to persona_analyses...');
      final characterComments = await db.query('character_comments');

      for (var comment in characterComments) {
        await db.insert(
          'persona_analyses',
          {
            'quote_id': comment['quote_id'],
            'persona_id': comment['character_name']?.toString().toLowerCase() ??
                'unknown',
            'content': comment['content'],
            'created_at': comment['created_at'],
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }

      debugPrint('Database structure update completed successfully.');
    } catch (e) {
      debugPrint('Database structure update failed: $e');
      rethrow;
    }
  }

  // 检查是否需要更新
  Future<bool> needsStructureUpdate() async {
    try {
      await _databaseService.init();
      final db = _databaseService.db;

      // 检查是否存在 personas 表
      final tables = await db.rawQuery(
          "SELECT name FROM sqlite_master WHERE type='table' AND name='personas'");

      return tables.isEmpty;
    } catch (e) {
      debugPrint('Error checking structure update need: $e');
      return true;
    }
  }

  // 执行完整的数据库迁移和更新
  Future<void> performFullMigration() async {
    try {
      // 先执行原始的 JSON 迁移（如果需要）
      final migrationService = MigrationService();
      await migrationService.performMigrationIfNeeded();

      // 再执行结构更新
      if (await needsStructureUpdate()) {
        await updateDatabaseStructure();
      } else {
        debugPrint('Database structure already up to date.');
      }

      debugPrint('Full migration completed successfully.');
    } catch (e) {
      debugPrint('Full migration failed: $e');
      rethrow;
    }
  }
}
