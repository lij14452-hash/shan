import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart';
import '../services/database_service.dart';
import '../models/persona_analysis.dart';

Future<void> importCharacterInterpretations() async {
  try {
    // 确保数据库已初始化
    final databaseService = DatabaseService();
    await databaseService.initAndMigrate();

    // 读取JSON文件
    String filePath;
    if (kIsWeb) {
      // 在Web环境中，需要使用不同的方式读取文件
      throw Exception('Web环境不支持直接读取本地文件');
    } else {
      // 在桌面环境中，使用文件系统
      filePath = join(Directory.current.path, 'character_interpretations.json');
    }

    final file = File(filePath);
    if (!await file.exists()) {
      throw Exception('文件不存在: $filePath');
    }

    final jsonContent = await file.readAsString();
    final List<dynamic> jsonList = json.decode(jsonContent);

    print('开始导入角色解读数据...');
    print('共找到 ${jsonList.length} 条解读');

    int importedCount = 0;
    int skippedCount = 0;

    for (var item in jsonList) {
      final quoteId = item['quote_id'] as int;
      final personaId = item['character'] as String;
      final content = item['interpretation'] as String;
      final createdAtStr = item['created_at'] as String?;

      DateTime? createdAt;
      if (createdAtStr != null) {
        try {
          createdAt = DateTime.parse(createdAtStr);
        } catch (e) {
          print('解析时间失败: $createdAtStr, 使用当前时间');
          createdAt = DateTime.now();
        }
      } else {
        createdAt = DateTime.now();
      }

      // 检查是否已存在
      final existing = await databaseService.getPersonaAnalysisByQuoteAndPersona(quoteId, personaId);
      if (existing != null) {
        print('已存在解读: 名言ID=$quoteId, 角色ID=$personaId, 跳过');
        skippedCount++;
        continue;
      }

      // 创建解读
      final analysis = PersonaAnalysis(
        quoteId: quoteId,
        personaId: personaId,
        content: content,
        createdAt: createdAt,
      );

      // 插入数据库
      await databaseService.insertPersonaAnalysis(analysis);
      importedCount++;
      print('导入成功: 名言ID=$quoteId, 角色ID=$personaId');
    }

    print('导入完成!');
    print('导入成功: $importedCount 条');
    print('跳过已存在: $skippedCount 条');
    print('总计: ${importedCount + skippedCount} 条');

  } catch (e) {
    print('导入失败: $e');
    rethrow;
  }
}

void main() async {
  try {
    await importCharacterInterpretations();
  } catch (e) {
    print('程序异常终止: $e');
    exit(1);
  } finally {
    exit(0);
  }
}