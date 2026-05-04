import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import '../db/app_db.dart';
import 'firebase_service.dart';
import '../models/product.dart';
import '../models/user.dart';

class HybridDatabaseService {
  static final HybridDatabaseService instance = HybridDatabaseService._internal();
  HybridDatabaseService._internal();
  
  final AppDb _localDb = AppDb.instance;
  final FirebaseService _firebaseService = FirebaseService.instance;
  
  // Проверка подключения к интернету
  Future<bool> hasInternet() async {
    if (kIsWeb) {
      // Для Web просто пытаемся получить данные из Firebase
      try {
        await FirebaseService.instance.getCurrentUser();
        return true;
      } catch (e) {
        return false;
      }
    } else {
      final connectivityResult = await Connectivity().checkConnectivity(); // Проверяем тип подключения
      return connectivityResult != ConnectivityResult.none;
    }
  }
  
  
  Future<User?> getUserByEmailAndPassword(String email, String password) async {
  final online = await hasInternet();
  
  if (online) {
    try {
      // Пытаемся войти через Firebase Auth
      final userCredential = await _firebaseService.signInWithEmail(email, password);
      
      final firebaseUser = userCredential.user;
      if (firebaseUser == null) {
        return await _localDb.getUserByEmailAndPassword(email, password);
      }
      
      final userData = await _firebaseService.getUserData(firebaseUser.uid);
      
      if (userData != null) {
        // Проверяем, существует ли уже пользователь в локальной БД
        final existingUser = await _localDb.getUserByEmailAndPassword(email, password);
        
        if (existingUser == null) {
          // Только если пользователя нет в локальной БД - сохраняем
          final user = User(
            id: int.tryParse(firebaseUser.uid.substring(firebaseUser.uid.length - 8), radix: 16) ?? 0,
            name: userData['name'] ?? '',
            email: userData['email'] ?? email,
            password: password,
            role: userData['role'] ?? 'user',
          );
          await _localDb.insertUser(user);
          return user;
        } else {
          // Пользователь уже есть в локальной БД, просто возвращаем его
          return existingUser;
        }
      }
    } catch (e) {
      print('Firebase error: $e');
      return await _localDb.getUserByEmailAndPassword(email, password);
    }
  }
  
  return await _localDb.getUserByEmailAndPassword(email, password);
}
  
  Future<bool> emailExists(String email) async {
    final online = await hasInternet();
    
    if (online) {
      try {
        return await _firebaseService.emailExists(email);
      } catch (e) {
        return await _localDb.emailExists(email);
      }
    }
    return await _localDb.emailExists(email);
  }
  
  Future<int> countUsers() async {
    final online = await hasInternet();
    
    if (online) {
      try {
        return await _firebaseService.countUsers();
      } catch (e) {
        return await _localDb.countUsers();
      }
    }
    return await _localDb.countUsers();
  }
  
  Future<void> insertUser(User user) async {
  final online = await hasInternet();
  
  if (online) {
    try {
      await _firebaseService.registerWithEmail(
        user.email,
        user.password,
        user.name,
        user.role,
      );
      
      // Проверяем, нет ли уже такого пользователя в локальной БД
      final existingUser = await _localDb.getUserByEmailAndPassword(user.email, user.password);
      if (existingUser == null) {
        await _localDb.insertUser(user);
      }
    } catch (e) {
      print('Firebase registration error: $e');
      final existingUser = await _localDb.getUserByEmailAndPassword(user.email, user.password);
      if (existingUser == null) {
        await _localDb.insertUser(user);
      }
    }
  } else {
    final existingUser = await _localDb.getUserByEmailAndPassword(user.email, user.password);
    if (existingUser == null) {
      await _localDb.insertUser(user);
    }
  }
}
    
  Future<void> addProduct(Product product) async {
    final online = await hasInternet();
    
    if (online) {
      try {
        await _firebaseService.addProduct(product);
        // Также сохраняем локально
        await _localDb.addProduct(product);
      } catch (e) {
        print('Firebase addProduct error: $e');
        await _localDb.addProduct(product);
      }
    } else {
      await _localDb.addProduct(product);
    }
  }
  
  Future<List<Product>> getAllProducts() async {
    final online = await hasInternet();
    
    if (online) {
      try {
        final products = await _firebaseService.getAllProducts();
        for (final product in products) {
          await _localDb.addProduct(product);
        }
        return products;
      } catch (e) {
        print('Firebase getAllProducts error: $e');
        return await _localDb.getAllProducts();
      }
    }
    return await _localDb.getAllProducts();
  }
  
  Stream<List<Product>> getAllProductsStream() {
    return _firebaseService.getAllProductsStream();
  }
  
  Future<Product?> getProductById(String id) async {
    final online = await hasInternet();
    
    if (online) {
      try {
        final product = await _firebaseService.getProductById(id);
        if (product != null) {
          await _localDb.addProduct(product);
        }
        return product;
      } catch (e) {
        print('Firebase getProductById error: $e');
        return await _localDb.getProductById(id);
      }
    }
    return await _localDb.getProductById(id);
  }
  
  Future<void> markTaken({
    required String productId,
    required int userId,
    required int timestamp,
  }) async {
    final online = await hasInternet();
    
    if (online) {
      try {
        await _firebaseService.markTaken(
          productId: productId,
          userId: userId.toString(),
          timestamp: timestamp,
        );
        // Обновляем локально
        await _localDb.markTaken(
          productId: productId,
          userId: userId,
          timestamp: timestamp,
        );
      } catch (e) {
        print('Firebase markTaken error: $e');
        await _localDb.markTaken(
          productId: productId,
          userId: userId,
          timestamp: timestamp,
        );
      }
    } else {
      await _localDb.markTaken(
        productId: productId,
        userId: userId,
        timestamp: timestamp,
      );
    }
  }
  
  Future<void> markReturned({
    required String productId,
    required int userId,
    required int timestamp,
  }) async {
    final online = await hasInternet();
    
    if (online) {
      try {
        await _firebaseService.markReturned(
          productId: productId,
          userId: userId.toString(),
          timestamp: timestamp,
        );
        await _localDb.markReturned(
          productId: productId,
          userId: userId,
          timestamp: timestamp,
        );
      } catch (e) {
        print('Firebase markReturned error: $e');
        await _localDb.markReturned(
          productId: productId,
          userId: userId,
          timestamp: timestamp,
        );
      }
    } else {
      await _localDb.markReturned(
        productId: productId,
        userId: userId,
        timestamp: timestamp,
      );
    }
  }
}