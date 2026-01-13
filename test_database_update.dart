import 'package:flutter/foundation.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';
import 'lib/services/database_service.dart';
import 'lib/services/database_migration_service.dart';

Future<void> main() async {
  print('开始测试数据库结构更新...');
  
  // 配置数据库工厂
  if (kIsWeb) {
    databaseFactory = databaseFactoryFfiWeb;
    print('Web database factory set successfully');
  } else {
    databaseFactory = databaseFactoryFfi;
    print('Desktop database factory set successfully');
  }
  
  try {
    // 初始化数据库服务
    final databaseService = DatabaseService();
    await databaseService.init();
    print('数据库初始化成功');
    
    // 执行结构更新
    final databaseMigrationService = DatabaseMigrationService();
    if (await databaseMigrationService.needsStructureUpdate()) {
      print('需要更新数据库结构');
      await databaseMigrationService.updateDatabaseStructure();
      print('数据库结构更新成功');
    } else {
      print('数据库结构已经是最新的');
    }
    
    // 测试获取persona
    final persona = await databaseService.getPersonaById('yansu');
    if (persona != null) {
      print('成功获取到言溯角色: ${persona.displayName}');
      print('角色ID: ${persona.id}');
      print('角色描述: ${persona.description}');
      print('角色语气: ${persona.toneStyle}');
    } else {
      print('未能获取到言溯角色');
    }
    
    print('测试完成！');
  } catch (e) {
    print('测试失败: $e');
    rethrow;
  }
}