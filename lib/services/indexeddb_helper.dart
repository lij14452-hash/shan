import 'dart:async';
import 'dart:js' as js;

class IndexedDBHelper {
  static js.JsObject? _database;
  static const String _dbName = 'sentensense_test_db';
  static const int _dbVersion = 1;
  static const String _storeName = 'users';
  static bool _isInitialized = false;

  static bool get isInitialized => _isInitialized;

  static Future<void> initDatabase() async {
    if (_isInitialized) return;

    print('正在初始化 IndexedDB...');

    final window = js.context;
    final indexedDB = window['indexedDB'];

    if (indexedDB == null) {
      print('❌ IndexedDB 不支持');
      throw Exception('IndexedDB not supported');
    }

    final request = indexedDB.callMethod('open', [_dbName, _dbVersion]);

    request['onupgradeneeded'] = (js.JsObject? event) {
      final db = request['result'] as js.JsObject;
      if (!db.hasProperty(_storeName)) {
        final options = js.JsObject(js.context['Object']);
        options['keyPath'] = 'id';
        options['autoIncrement'] = true;
        db.callMethod('createObjectStore', [_storeName, options]);
        print('对象存储 "$_storeName" 创建完成');
      }
    };

    request['onsuccess'] = (js.JsObject? event) {
      _database = request['result'] as js.JsObject;
      _isInitialized = true;
      print('✅ IndexedDB 初始化成功');
    };

    request['onerror'] = (js.JsObject? event) {
      print('❌ IndexedDB 初始化失败: ${request['error']}');
    };

    await _waitForCompletion();
  }

  static Future<void> _waitForCompletion() async {
    while (_database == null && !js.context.hasProperty('window')) {
      await Future.delayed(const Duration(milliseconds: 100));
    }
  }

  static Future<int?> insertUser(Map<String, dynamic> user) async {
    if (_database == null) {
      throw Exception('数据库未初始化');
    }

    final tx = _database!.callMethod('transaction', [_storeName, 'readwrite']);
    final store = tx.callMethod('objectStore', [_storeName]);

    final request = store.callMethod('add', [js.JsObject.jsify(user)]);

    final completer = Completer<int?>();

    request['onsuccess'] = (js.JsObject? event) {
      completer.complete(request['result'] as int?);
    };

    request['onerror'] = (js.JsObject? event) {
      print('插入失败: ${request['error']}');
      completer.complete(null);
    };

    return completer.future;
  }

  static Future<List<Map<String, dynamic>>> getAllUsers() async {
    if (_database == null) {
      throw Exception('数据库未初始化');
    }

    final tx = _database!.callMethod('transaction', [_storeName, 'readonly']);
    final store = tx.callMethod('objectStore', [_storeName]);
    final request = store.callMethod('getAll', []);

    final completer = Completer<List<Map<String, dynamic>>>();

    request['onsuccess'] = (js.JsObject? event) {
      final jsArray = request['result'] as js.JsArray?;
      if (jsArray == null) {
        completer.complete([]);
        return;
      }
      final users =
          jsArray.map((item) => Map<String, dynamic>.from(item)).toList();
      completer.complete(users);
    };

    request['onerror'] = (js.JsObject? event) {
      print('查询失败: ${request['error']}');
      completer.complete([]);
    };

    return completer.future;
  }

  static Future<bool> usernameExists(String username) async {
    final users = await getAllUsers();
    return users.any((user) => user['username'] == username);
  }

  static Future<void> close() async {
    if (_database != null) {
      _database!.callMethod('close', []);
      _database = null;
      _isInitialized = false;
    }
  }
}
