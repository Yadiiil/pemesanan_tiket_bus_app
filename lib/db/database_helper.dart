import 'dart:convert';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import '../models/bus_class_model.dart';
import '../models/user_model.dart';

typedef OrderMap = Map<String, dynamic>;

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  static const _webUsersKey = 'bluebus_web_users_v2';
  static const _webBusClassesKey = 'bluebus_web_bus_classes_v2';
  static const _webCompanyPhotosKey = 'bluebus_web_company_photos_v1';
  static const _webBookedSeatsKey = 'bluebus_web_booked_seats_v1';
  static const _webSavedOrdersKey = 'bluebus_web_saved_orders_v1';

  bool get _isWeb => kIsWeb;

  JSObject? _storage() {
    if (!_isWeb) return null;
    try {
      final ls = globalContext['localStorage'];
      if (ls != null && ls.isA<JSObject>()) {
        return ls as JSObject;
      }
    } catch (_) {}
    return null;
  }

  String _getItem(String key) {
    final ls = _storage();
    if (ls == null) return '';
    try {
      final res = ls.callMethod<JSAny?>('getItem'.toJS, key.toJS);
      if (res != null && res.isA<JSString>()) {
        return (res as JSString).toDart;
      }
    } catch (_) {}
    return '';
  }

  void _setItem(String key, String value) {
    final ls = _storage();
    if (ls == null) return;
    try {
      ls.callMethod<JSAny?>('setItem'.toJS, key.toJS, value.toJS);
    } catch (_) {}
  }

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('bluebus.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 3,
      onCreate: _createDB,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE users (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        role TEXT NOT NULL,
        name TEXT NOT NULL,
        phone TEXT NOT NULL UNIQUE,
        password TEXT NOT NULL,
        company_name TEXT,
        address TEXT
      )
    ''');

    await _createBusClassesTable(db);
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await _createBusClassesTable(db);
    }
    if (oldVersion < 3) {
      try {
        await db.execute('ALTER TABLE bus_classes ADD COLUMN images_json TEXT');
      } catch (_) {}
    }
  }

  Future<void> _createBusClassesTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS bus_classes (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        company_name TEXT NOT NULL,
        class_name TEXT NOT NULL,
        unit_count INTEGER NOT NULL,
        route TEXT NOT NULL,
        price INTEGER NOT NULL,
        seat_model TEXT NOT NULL,
        facilities TEXT NOT NULL,
        outlets TEXT NOT NULL,
        image_path TEXT,
        images_json TEXT
      )
    ''');
  }

  static int getRecommendedPrice(String route, String className) {
    final baseByRoute = {
      'Jakarta - Bandung': {
        'Ekonomi AC': 75000,
        'Bisnis': 105000,
        'Eksekutif': 145000,
        'Sleeper Class': 210000,
      },
      'Jakarta - Semarang': {
        'Ekonomi AC': 150000,
        'Bisnis': 200000,
        'Eksekutif': 265000,
        'Sleeper Class': 375000,
      },
      'Jakarta - Yogyakarta': {
        'Ekonomi AC': 175000,
        'Bisnis': 230000,
        'Eksekutif': 310000,
        'Sleeper Class': 430000,
      },
      'Jakarta - Surabaya': {
        'Ekonomi AC': 240000,
        'Bisnis': 320000,
        'Eksekutif': 420000,
        'Sleeper Class': 580000,
      },
    };

    final routeMap = baseByRoute[route];
    if (routeMap != null && routeMap.containsKey(className)) {
      return routeMap[className]!;
    }

    switch (className) {
      case 'Ekonomi AC':
        return 85000;
      case 'Bisnis':
        return 125000;
      case 'Eksekutif':
        return 175000;
      case 'Sleeper Class':
        return 250000;
      default:
        return 120000;
    }
  }

  // ==================== FOTO UTAMA PO PERSISTEN ====================

  Map<String, String> getAllCompanyPhotos() {
    if (!_isWeb) return {};
    final raw = _getItem(_webCompanyPhotosKey);
    if (raw.isEmpty) return {};
    try {
      final decoded = jsonDecode(raw) as OrderMap;
      return decoded.map((k, v) => MapEntry(k, v.toString()));
    } catch (_) {
      return {};
    }
  }

  String getCompanyPhoto(String companyName) {
    final po = companyName.trim().isEmpty
        ? 'PO BlueBus Nusantara'
        : companyName.trim();
    return getAllCompanyPhotos()[po] ?? '';
  }

  void saveCompanyPhoto(String companyName, String dataUrl) {
    if (!_isWeb) return;
    final po = companyName.trim().isEmpty
        ? 'PO BlueBus Nusantara'
        : companyName.trim();
    final map = getAllCompanyPhotos();
    map[po] = dataUrl;
    _setItem(_webCompanyPhotosKey, jsonEncode(map));
  }

  // ==================== KURSI TERISI & TIKET PERSISTEN ====================

  Map<String, Set<int>> getBookedSeatsMap() {
    if (!_isWeb) return {};
    final raw = _getItem(_webBookedSeatsKey);
    if (raw.isEmpty) return {};
    try {
      final decoded = jsonDecode(raw) as OrderMap;
      final result = <String, Set<int>>{};
      decoded.forEach((k, v) {
        if (v is Iterable) {
          result[k] = v.map((e) => (e as num).toInt()).toSet();
        }
      });
      return result;
    } catch (_) {
      return {};
    }
  }

  void saveBookedSeatsMap(Map<String, Set<int>> data) {
    if (!_isWeb) return;
    final encoded = <String, dynamic>{};
    data.forEach((k, v) {
      encoded[k] = v.toList();
    });
    _setItem(_webBookedSeatsKey, jsonEncode(encoded));
  }

  List<OrderMap> getSavedOrdersRaw() {
    if (!_isWeb) return [];
    final raw = _getItem(_webSavedOrdersKey);
    if (raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Iterable) {
        return decoded.map((e) => OrderMap.from(e as Map)).toList();
      }
      return [];
    } catch (_) {
      return [];
    }
  }

  void saveOrdersRaw(List<OrderMap> orders) {
    if (!_isWeb) return;
    _setItem(_webSavedOrdersKey, jsonEncode(orders));
  }

  // ==================== WEB LOCALSTORAGE HELPERS ====================

  List<UserModel> _readWebUsers() {
    final raw = _getItem(_webUsersKey);
    if (raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Iterable) {
        return decoded
            .map((e) => UserModel.fromMap(OrderMap.from(e as Map)))
            .toList();
      }
      return [];
    } catch (_) {
      return [];
    }
  }

  void _writeWebUsers(List<UserModel> users) {
    _setItem(
      _webUsersKey,
      jsonEncode(users.map((u) => u.toMap()).toList()),
    );
  }

  List<BusClassModel> _readWebBusClasses() {
    final raw = _getItem(_webBusClassesKey);
    if (raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Iterable) {
        return decoded
            .map((e) => BusClassModel.fromMap(OrderMap.from(e as Map)))
            .toList();
      }
      return [];
    } catch (_) {
      return [];
    }
  }

  void _writeWebBusClasses(List<BusClassModel> items) {
    _setItem(
      _webBusClassesKey,
      jsonEncode(items.map((b) => b.toMap()).toList()),
    );
  }

  // ==================== USER AUTH ====================

  Future<int> registerUser(UserModel user) async {
    if (_isWeb) {
      final users = _readWebUsers();
      users.add(user);
      _writeWebUsers(users);
      return users.length;
    }
    final db = await instance.database;
    return await db.insert('users', user.toMap());
  }

  Future<bool> isPhoneRegistered(String phone) async {
    if (_isWeb) {
      final users = _readWebUsers();
      return users.any((u) => u.phone == phone);
    }
    final db = await instance.database;
    final result = await db.query(
      'users',
      where: 'phone = ?',
      whereArgs: [phone],
    );
    return result.isNotEmpty;
  }

  Future<UserModel?> loginUserByName(String name, String password) async {
    final cleanName = name.trim();
    if (_isWeb) {
      final users = _readWebUsers();
      try {
        return users.firstWhere(
          (u) => u.name == cleanName && u.password == password,
        );
      } catch (_) {
        return null;
      }
    }
    final db = await instance.database;
    final result = await db.query(
      'users',
      where: 'name = ? AND password = ?',
      whereArgs: [cleanName, password],
    );

    if (result.isNotEmpty) {
      return UserModel.fromMap(result.first);
    }
    return null;
  }

  Future<UserModel?> loginUser(String phone, String password) async {
    if (_isWeb) {
      final users = _readWebUsers();
      try {
        return users.firstWhere(
          (u) => u.phone == phone && u.password == password,
        );
      } catch (_) {
        return null;
      }
    }
    final db = await instance.database;
    final result = await db.query(
      'users',
      where: 'phone = ? AND password = ?',
      whereArgs: [phone, password],
    );

    if (result.isNotEmpty) {
      return UserModel.fromMap(result.first);
    }
    return null;
  }

  // ==================== CRUD KELAS ARMADA BUS ====================

  Future<List<BusClassModel>> getAllBusClasses() async {
    if (_isWeb) {
      final all = _readWebBusClasses();
      all.sort((a, b) => a.price.compareTo(b.price));
      return all;
    }

    final db = await instance.database;
    final rows = await db.query('bus_classes', orderBy: 'price ASC');
    return rows.map((e) => BusClassModel.fromMap(e)).toList();
  }

  Future<List<BusClassModel>> getBusClassesByCompany(String companyName) async {
    final po = companyName.trim().isEmpty
        ? 'PO BlueBus Nusantara'
        : companyName.trim();

    if (_isWeb) {
      final all = _readWebBusClasses();
      final list = all.where((b) => b.companyName == po).toList();
      list.sort((a, b) => a.price.compareTo(b.price));
      return list;
    }

    final db = await instance.database;
    final rows = await db.query(
      'bus_classes',
      where: 'company_name = ?',
      whereArgs: [po],
      orderBy: 'price ASC',
    );

    return rows.map((e) => BusClassModel.fromMap(e)).toList();
  }

  Future<int> insertBusClass(BusClassModel busClass) async {
    final capped = busClass.copyWith(images: busClass.images.take(3).toList());

    if (_isWeb) {
      final all = _readWebBusClasses();
      final nextId =
          all.fold<int>(0, (m, e) => (e.id ?? 0) > m ? (e.id ?? 0) : m) + 1;
      all.add(capped.copyWith(id: nextId));
      _writeWebBusClasses(all);
      return nextId;
    }

    final db = await instance.database;
    final map = capped.toMap()
      ..remove('id')
      ..['image_path'] = capped.primaryImage;
    return await db.insert('bus_classes', map);
  }

  Future<int> updateBusClass(BusClassModel busClass) async {
    final capped = busClass.copyWith(images: busClass.images.take(3).toList());

    if (_isWeb) {
      final all = _readWebBusClasses();
      final idx = all.indexWhere((b) => b.id == capped.id);
      if (idx != -1) {
        all[idx] = capped;
        _writeWebBusClasses(all);
        return 1;
      }
      return 0;
    }

    final db = await instance.database;
    final map = capped.toMap()..['image_path'] = capped.primaryImage;
    return await db.update(
      'bus_classes',
      map,
      where: 'id = ?',
      whereArgs: [capped.id],
    );
  }

  Future<int> deleteBusClass(int id) async {
    if (_isWeb) {
      final all = _readWebBusClasses();
      all.removeWhere((b) => b.id == id);
      _writeWebBusClasses(all);
      return 1;
    }

    final db = await instance.database;
    return await db.delete(
      'bus_classes',
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}