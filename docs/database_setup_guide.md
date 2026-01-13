# SentenSense 数据库设置指南

## 当前数据存储状态
- **类型**：JSON 文件存储
- **位置**：`assets/quotes.json`
- **数据量**：23 条名言（包含新增的古代名言）
- **加载方式**：通过 `QuoteProvider` 类

## 数据库升级选项

### 1. SQLite 数据库（推荐）

#### 依赖包配置
在 `pubspec.yaml` 中添加：
```yaml
dependencies:
  sqlite: ^2.3.0
  path_provider: ^2.1.1
  sqflite_common_ffi: ^2.3.0
```

#### 创建数据库服务
```dart
// lib/services/database_service.dart
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/quote.dart';

class DatabaseService {
  static final DatabaseService _instance = DatabaseService._internal();
  factory DatabaseService() => _instance;
  DatabaseService._internal();

  Database? _database;

  Future<Database> get database async {
    _database ??= await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    String path = join(await getDatabasesPath(), 'sentensense.db');
    return await openDatabase(
      path,
      version: 1,
      onCreate: _onCreate,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE quotes(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        text TEXT NOT NULL,
        author TEXT NOT NULL,
        source TEXT NOT NULL,
        created_at DATETIME DEFAULT CURRENT_TIMESTAMP
      )
    ''');
  }

  // 插入名言
  Future<int> insertQuote(Quote quote) async {
    final db = await database;
    return await db.insert('quotes', quote.toJson());
  }

  // 获取所有名言
  Future<List<Quote>> getAllQuotes() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query('quotes');
    return List.generate(maps.length, (i) => Quote.fromJson(maps[i]));
  }

  // 随机获取名言
  Future<Quote> getRandomQuote() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.rawQuery(
      'SELECT * FROM quotes ORDER BY RANDOM() LIMIT 1'
    );
    if (maps.isNotEmpty) {
      return Quote.fromJson(maps.first);
    }
    return Quote(id: 0, text: '暂无名言', author: '', source: '');
  }

  // 更新名言
  Future<int> updateQuote(Quote quote) async {
    final db = await database;
    return await db.update(
      'quotes',
      quote.toJson(),
      where: 'id = ?',
      whereArgs: [quote.id],
    );
  }

  // 删除名言
  Future<int> deleteQuote(int id) async {
    final db = await database;
    return await db.delete(
      'quotes',
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}
```

#### 初始化数据
```dart
// lib/services/data_initialization.dart
import 'dart:convert';
import 'package:flutter/services.dart';
import '../services/database_service.dart';
import '../models/quote.dart';

class DataInitialization {
  static Future<void> initializeDatabase() async {
    final db = await DatabaseService().database;
    
    // 检查是否已有数据
    final count = Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM quotes'));
    
    if (count == 0) {
      // 从 JSON 文件加载初始数据
      await _loadInitialData();
    }
  }

  static Future<void> _loadInitialData() async {
    try {
      final String response = await rootBundle.loadString('assets/quotes.json');
      final List<dynamic> data = json.decode(response);
      
      for (var quoteData in data) {
        final quote = Quote.fromJson(quoteData);
        await DatabaseService().insertQuote(quote);
      }
      
      print('初始化数据成功，共 ${data.length} 条名言');
    } catch (e) {
      print('初始化数据失败：$e');
    }
  }
}
```

### 2. Hive 数据库（轻量级选择）

#### 依赖包配置
```yaml
dependencies:
  hive: ^2.2.3
  hive_flutter: ^1.1.0
```

#### Hive 设置
```dart
// lib/services/hive_service.dart
import 'package:hive/hive.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../models/quote.dart';

class HiveService {
  static Future<void> initialize() async {
    await Hive.initFlutter();
    Hive.registerAdapter(QuoteAdapter());
  }

  static Future<void> saveQuote(Quote quote) async {
    final box = await Hive.openBox<Quote>('quotes');
    await box.put(quote.id, quote);
  }

  static Future<List<Quote>> getAllQuotes() async {
    final box = await Hive.openBox<Quote>('quotes');
    return box.values.toList();
  }

  static Future<Quote> getRandomQuote() async {
    final quotes = await getAllQuotes();
    if (quotes.isEmpty) {
      return Quote(id: 0, text: '暂无名言', author: '', source: '');
    }
    final randomIndex = DateTime.now().millisecondsSinceEpoch % quotes.length;
    return quotes[randomIndex];
  }
}

// 在 Quote 模型中添加适配器
@HiveType(typeId: 0)
class QuoteHive extends HiveObject {
  @HiveField(0)
  int id;

  @HiveField(1)
  String text;

  @HiveField(2)
  String author;

  @HiveField(3)
  String source;

  QuoteHive({
    required this.id,
    required this.text,
    required this.author,
    required this.source,
  });
}
```

### 3. Firebase Firestore（云数据库）

#### 依赖包配置
```yaml
dependencies:
  cloud_firestore: ^4.9.0
  firebase_core: ^2.15.0
```

#### Firestore 设置
```dart
// lib/services/firestore_service.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/quote.dart';

class FirestoreService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static final CollectionReference _quotesCollection = _firestore.collection('quotes');

  static Future<void> saveQuote(Quote quote) async {
    await _quotesCollection.doc(quote.id.toString()).set({
      'text': quote.text,
      'author': quote.author,
      'source': quote.source,
      'created_at': FieldValue.serverTimestamp(),
    });
  }

  static Future<List<Quote>> getAllQuotes() async {
    final QuerySnapshot snapshot = await _quotesCollection.get();
    return snapshot.docs.map((doc) {
      return Quote.fromJson(doc.data() as Map<String, dynamic>);
    }).toList();
  }

  static Future<Quote> getRandomQuote() async {
    final QuerySnapshot snapshot = await _quotesCollection.get();
    final docs = snapshot.docs;
    if (docs.isEmpty) {
      return Quote(id: 0, text: '暂无名言', author: '', source: '');
    }
    final randomIndex = DateTime.now().millisecondsSinceEpoch % docs.length;
    final doc = docs[randomIndex];
    return Quote.fromJson(doc.data() as Map<String, dynamic>);
  }
}
```

## 🚀 **推荐的实施步骤**

### 第一阶段：SQLite 集成
1. 添加 SQLite 依赖
2. 创建数据库服务
3. 修改 QuoteProvider 使用数据库
4. 添加数据迁移功能

### 第二阶段：功能增强
1. 添加名言分类功能
2. 实现用户收藏功能
3. 添加离线缓存
4. 实现数据备份

### 第三阶段：云端同步
1. 集成 Firebase
2. 实现多设备同步
3. 添加用户账户系统
4. 实现云端备份

## 📱 **当前状态总结**
- ✅ 现有数据：23 条精选名言
- ✅ 稳定运行：JSON 文件方案
- ⏳ 升级准备：已准备好数据库迁移方案
- 🎯 推荐方向：SQLite → Firebase

## 🛠️ **立即可用的功能**
即使使用当前的 JSON 存储，应用也支持：
- 名言随机显示
- 长按复制/保存
- 流畅的动画效果
- 跨平台兼容

您希望我先实施哪个数据库方案？我推荐从 SQLite 开始，因为它既强大又轻量级。