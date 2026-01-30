import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:sqflite_common/sqflite.dart';
import '../services/database_service.dart';

class DataImportService {
  static final DataImportService _instance = DataImportService._internal();
  factory DataImportService() => _instance;
  DataImportService._internal();

  // 从后端API导入数据
  Future<bool> importDataFromBackend() async {
    try {
      print('开始从后端API导入数据...');

      // 调用后端API获取所有名言数据
      final response = await http.get(
        Uri.parse('http://47.110.236.24/api/v1/quotes'),
        headers: {
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode != 200) {
        print('从后端API获取数据失败: ${response.statusCode}');
        return false;
      }

      final List<dynamic> quotesData = json.decode(response.body);
      print('从后端API获取到 ${quotesData.length} 条名言数据');

      // 导入到本地SQLite数据库
      final success = await _importToLocalDatabase(quotesData);
      return success;
    } catch (e) {
      print('从后端API导入数据失败: $e');
      return false;
    }
  }

  // 导入到本地SQLite数据库
  Future<bool> _importToLocalDatabase(List<dynamic> quotesData) async {
    try {
      final dbService = DatabaseService();
      await dbService.init();
      final db = dbService.db;

      // 开始事务
      await db.transaction((txn) async {
        // 清空现有数据
        await txn.delete('quotes');

        // 导入新数据
        for (var quoteData in quotesData) {
          // 处理tags字段
          String tagsStr = '';
          final tags = quoteData['tags'];
          if (tags is String) {
            // 尝试解析JSON字符串
            try {
              final tagsList = json.decode(tags);
              if (tagsList is List) {
                tagsStr = tagsList.join(',');
              }
            } catch (e) {
              print('解析tags失败: $e');
              tagsStr = tags;
            }
          } else if (tags is List) {
            tagsStr = tags.join(',');
          }

          // 插入数据
          await txn.insert('quotes', {
            'id': quoteData['id'],
            'text': quoteData['text'],
            'author': quoteData['author'] ?? '未知作者',
            'source': quoteData['source'] ?? '',
            'category': quoteData['category'] ?? '人生感悟',
            'tags': tagsStr,
            'priority': quoteData['priority'] ?? 1,
          });
        }
      });

      print('成功导入 ${quotesData.length} 条名言数据到本地数据库!');
      return true;
    } catch (e) {
      print('导入数据到本地数据库失败: $e');
      return false;
    }
  }

  // 检查是否需要导入数据（例如本地数据库为空）
  Future<bool> needImport() async {
    try {
      final dbService = DatabaseService();
      await dbService.init();
      final db = dbService.db;

      final result = await db.rawQuery('SELECT COUNT(*) FROM quotes');
      final count = result.first['COUNT(*)'] as int? ?? 0;

      print('本地数据库中有 $count 条名言数据');
      return count == 0;
    } catch (e) {
      print('检查是否需要导入数据失败: $e');
      return true; // 出错时默认需要导入
    }
  }
}
