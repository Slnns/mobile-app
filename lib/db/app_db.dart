import 'dart:typed_data';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

import '../models/product.dart';
import '../models/user.dart';

class AppDb {
  static final AppDb instance = AppDb._internal();
  static Database? _database;
  
  AppDb._internal(); //приватный конструктор

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }
  // инициализация для веба
  Future<Database> _initDatabase() async {
    if (kIsWeb) {
      databaseFactory = databaseFactoryFfiWeb;
    }
    
    String path = join(await getDatabasesPath(), 'lab2_app.db'); // это для локальной бд прописано
    
    return await openDatabase(
      path,
      version: 1,
      onCreate: _onCreate, // вызывается один раз при создании
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    // Таблица пользователей
    await db.execute('''
      CREATE TABLE users (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        email TEXT UNIQUE NOT NULL,
        password TEXT NOT NULL,
        role TEXT NOT NULL
      )
    ''');
    
    // Таблица товаров
    await db.execute('''
      CREATE TABLE products (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        description TEXT NOT NULL,
        isAvailable INTEGER NOT NULL DEFAULT 1,
        price REAL NOT NULL,
        category TEXT NOT NULL,
        imageBytes BLOB,
        takenByUserId INTEGER,
        takenAt INTEGER
      )
    ''');
    
    // Таблица действий
    await db.execute('''
      CREATE TABLE product_actions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        productId TEXT NOT NULL,
        userId INTEGER NOT NULL,
        actionType TEXT NOT NULL,
        timestamp INTEGER NOT NULL
      )
    ''');
    
    await _seedDemoProducts(db);
  }

  Future<void> _seedDemoProducts(Database db) async {
    final count = Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM products'));
    if (count != null && count > 0) return;
    
    final demo = getDemoProducts();
    for (final p in demo) {
      await db.insert('products', {
        'id': p.id,
        'name': p.name,
        'description': p.description,
        'isAvailable': p.isAvailable ? 1 : 0,
        'price': p.price,
        'category': p.category,
        'imageBytes': p.imageBytes,
        'takenByUserId': null,
        'takenAt': null,
      });
    }
  }

  Future<int> insertUser(User user) async {
    final db = await database;
    return await db.insert('users', {
      'name': user.name,
      'email': user.email,
      'password': user.password,
      'role': user.role,
    });
  }

  Future<User?> getUserByEmailAndPassword(String email, String password) async {
    // ждём результат
    final db = await database;
    //dynamic - определение типа
    final List<Map<String, dynamic>> result = await db.query(
      'users',
      where: 'email = ? AND password = ?',
      whereArgs: [email, password],
    );
    
    if (result.isEmpty) return null;
    return User(
      id: result[0]['id'],
      name: result[0]['name'],
      email: result[0]['email'],
      password: result[0]['password'],
      role: result[0]['role'],
    );
  }

  Future<bool> emailExists(String email) async {
    final db = await database;
    final result = await db.query(
      'users',
      where: 'email = ?',
      whereArgs: [email],
    );
    return result.isNotEmpty;
  }

  Future<int> countUsers() async {
    final db = await database;
    final result = await db.rawQuery('SELECT COUNT(*) as count FROM users');
    return Sqflite.firstIntValue(result) ?? 0;
  }

  Future<void> addProduct(Product product) async {
    final db = await database;
    await db.insert('products', {
      'id': product.id,
      'name': product.name,
      'description': product.description,
      'isAvailable': product.isAvailable ? 1 : 0,
      'price': product.price,
      'category': product.category,
      'imageBytes': product.imageBytes,
      'takenByUserId': null,
      'takenAt': null,
    });
  }

  Future<List<Product>> getAllProducts() async {
    final db = await database;
    final result = await db.query('products', orderBy: 'id DESC');
    
    return result.map((row) => Product(
      id: row['id'] as String,
      name: row['name'] as String,
      description: row['description'] as String,
      isAvailable: (row['isAvailable'] as int) == 1,
      price: row['price'] as double,
      category: row['category'] as String,
      imageBytes: row['imageBytes'] as Uint8List?,
    )).toList();
  }

  Future<Product?> getProductById(String id) async {
    final db = await database;
    final result = await db.query(
      'products',
      where: 'id = ?',
      whereArgs: [id],
    );
    
    if (result.isEmpty) return null;
    return Product(
      id: result[0]['id'] as String,
      name: result[0]['name'] as String,
      description: result[0]['description'] as String,
      isAvailable: (result[0]['isAvailable'] as int) == 1,
      price: result[0]['price'] as double,
      category: result[0]['category'] as String,
      imageBytes: result[0]['imageBytes'] as Uint8List?,
    );
  }
  Future<User?> getUserById(int id) async {
    final db = await database;
    final result = await db.query(
      'users',
      where: 'id = ?',
      whereArgs: [id],
    );
    
    if (result.isEmpty) return null;
    return User(
      id: result[0]['id'] as int?,      // ← ИСПРАВЛЕНО: явное приведение к int?
      name: result[0]['name'] as String,
      email: result[0]['email'] as String,
      password: result[0]['password'] as String,
      role: result[0]['role'] as String,
    );
  }
//пользователь забирает товар
  Future<void> markTaken({
    required String productId,
    required int userId,
    required int timestamp,
  }) async {
    final db = await database;
    await db.transaction((txn) async {
      //Обновляем статус товара
      await txn.update(
        'products',
        {
          'isAvailable': 0,
          'takenByUserId': userId,
          'takenAt': timestamp,
        },
        where: 'id = ?',
        whereArgs: [productId],
      );
      await txn.insert('product_actions', {
        'productId': productId,
        'userId': userId,
        'actionType': 'take',
        'timestamp': timestamp,
      });// Если что-то упадёт всё откатится
    });
  }
//пользователь возвращает товар
  Future<void> markReturned({
    required String productId,
    required int userId,
    required int timestamp,
  }) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.update(
        'products',
        {
          'isAvailable': 1,
          'takenByUserId': null,
          'takenAt': null,
        },
        where: 'id = ?',
        whereArgs: [productId],
      );
      
      await txn.insert('product_actions', {
        'productId': productId,
        'userId': userId,
        'actionType': 'return',
        'timestamp': timestamp,
      });
    });
  }
}