import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import '../models/quote.dart';
import '../repositories/quote_repository.dart';
import '../services/database_service.dart';

class MigrationService {
  static final MigrationService _instance = MigrationService._internal();
  factory MigrationService() => _instance;
  MigrationService._internal();

  final QuoteRepository _databaseService = DatabaseService();

  Future<void> migrateFromJsonToDatabase() async {
    try {
      debugPrint('Starting migration from JSON to database...');

      // 确保数据库已初始化
      await _databaseService.init();

      // 加载 JSON 数据
      final String response = await rootBundle.loadString('assets/quotes.json');
      final List<dynamic> jsonData = json.decode(response);

      // 转换并插入数据库
      final quotes = jsonData.map((json) => Quote.fromJson(json)).toList();

      // 逐个插入（由于接口限制，无法使用批量插入）
      for (var quote in quotes) {
        await _databaseService.insertQuote(quote);
      }

      debugPrint(
          'Migration completed successfully. ${quotes.length} quotes migrated.');
    } catch (e) {
      debugPrint('Migration failed: $e');
      rethrow;
    }
  }

  Future<bool> needsMigration() async {
    try {
      // 确保数据库已初始化
      await _databaseService.init();

      // 检查名言数量
      final count = await _databaseService.getTotalQuotesCount();
      return count == 0;
    } catch (e) {
      return true;
    }
  }

  Future<void> performMigrationIfNeeded() async {
    if (await needsMigration()) {
      await migrateFromJsonToDatabase();
    } else {
      debugPrint('Migration already completed, skipping...');
    }
  }
}
