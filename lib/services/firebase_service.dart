import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'dart:typed_data';
import '../models/product.dart';

class FirebaseService {
  static final FirebaseService instance = FirebaseService._internal();
  FirebaseService._internal();
  
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final firebase_auth.FirebaseAuth _auth = firebase_auth.FirebaseAuth.instance;
  
  // Коллекции Firestore
  final String _usersCollection = 'users';
  final String _productsCollection = 'products';
  final String _actionsCollection = 'product_actions';
    
  // Регистрация пользователя

  Future<firebase_auth.UserCredential> registerWithEmail(
    String email,
    String password,
    String name,
    String role,
  ) async {
    try {
      // Создаем пользователя в Firebase Auth
      final userCredential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      
      // Сохраняем дополнительную информацию в Firestore
      if (userCredential.user != null) {
        await _firestore.collection(_usersCollection).doc(userCredential.user!.uid).set({
          'uid': userCredential.user!.uid,
          'name': name,
          'email': email,
          'role': role,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
      
      return userCredential;
    } catch (e) {
      rethrow;
    }
  }
  
  // Вход пользователя
  Future<firebase_auth.UserCredential> signInWithEmail(String email, String password) async {
    try {
      return await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
    } catch (e) {
      rethrow;
    }
  }
  
  // Выход
  Future<void> signOut() async {
    await _auth.signOut();
  }
  
  // Получение текущего пользователя
  firebase_auth.User? getCurrentUser() {
    return _auth.currentUser;
  }
  
  // Получение данных пользователя из Firestore
  Future<Map<String, dynamic>?> getUserData(String uid) async {
    try {
      final doc = await _firestore.collection(_usersCollection).doc(uid).get();
      return doc.data();
    } catch (e) {
      return null;
    }
  }
  
  // Проверка, существует ли email
  Future<bool> emailExists(String email) async {
    try {
      final query = await _firestore
          .collection(_usersCollection)
          .where('email', isEqualTo: email)
          .limit(1)
          .get();
      return query.docs.isNotEmpty;
    } catch (e) {
      return false;
    }
  }
  
  // Подсчёт пользователей (для определения первого admin)
  Future<int> countUsers() async {
    try {
      final snapshot = await _firestore.collection(_usersCollection).get();
      return snapshot.docs.length;
    } catch (e) {
      return 0;
    }
  }
  
  // Добавление товара
  Future<void> addProduct(Product product) async {
    await _firestore.collection(_productsCollection).doc(product.id).set({
      'id': product.id,
      'name': product.name,
      'description': product.description,
      'isAvailable': product.isAvailable,
      'price': product.price,
      'category': product.category,
      'imageBytes': product.imageBytes != null 
          ? base64Encode(product.imageBytes!) 
          : null,
      'takenByUserId': null,
      'takenAt': null,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }
  
  // Получение всех товаров 
  Stream<List<Product>> getAllProductsStream() {
    return _firestore
        .collection(_productsCollection)
        .orderBy('createdAt', descending: true)
        .snapshots() //слушает изменения в реальном времени
        .map((snapshot) { // Преобразуем каждый снапшот в список продуктов
          return snapshot.docs.map((doc) {
            final data = doc.data();
            Uint8List? imageBytes;
            if (data['imageBytes'] != null) {
              imageBytes = base64Decode(data['imageBytes']);
            }
            return Product(
              id: data['id'],
              name: data['name'],
              description: data['description'],
              isAvailable: data['isAvailable'],
              price: data['price'].toDouble(),
              category: data['category'],
              imageBytes: imageBytes,
            );
          }).toList();
        });
  }
  
  // Получение всех товаров
  Future<List<Product>> getAllProducts() async {
    try {
      final snapshot = await _firestore
          .collection(_productsCollection)
          .orderBy('createdAt', descending: true)
          .get();
      
      return snapshot.docs.map((doc) {
        final data = doc.data();
        Uint8List? imageBytes;
        if (data['imageBytes'] != null) {
          imageBytes = base64Decode(data['imageBytes']);
        }
        return Product(
          id: data['id'],
          name: data['name'],
          description: data['description'],
          isAvailable: data['isAvailable'],
          price: data['price'].toDouble(),
          category: data['category'],
          imageBytes: imageBytes,
        );
      }).toList();
    } catch (e) {
      return [];
    }
  }
  
  // Получение товара по ID
  Future<Product?> getProductById(String id) async {
    try {
      final doc = await _firestore.collection(_productsCollection).doc(id).get();
      if (!doc.exists) return null;
      
      final data = doc.data()!;
      Uint8List? imageBytes;
      if (data['imageBytes'] != null) {
        imageBytes = base64Decode(data['imageBytes']);
      }
      return Product(
        id: data['id'],
        name: data['name'],
        description: data['description'],
        isAvailable: data['isAvailable'],
        price: data['price'].toDouble(),
        category: data['category'],
        imageBytes: imageBytes,
      );
    } catch (e) {
      return null;
    }
  }
  
  // Отметить товар как взятый
  Future<void> markTaken({
    required String productId,
    required String userId,
    required int timestamp,
  }) async {
    final batch = _firestore.batch();
    
    // Обновляем товар
    final productRef = _firestore.collection(_productsCollection).doc(productId);
    batch.update(productRef, {
      'isAvailable': false,
      'takenByUserId': userId,
      'takenAt': timestamp,
    });
    
    // Добавляем запись о действии
    final actionRef = _firestore.collection(_actionsCollection).doc();
    batch.set(actionRef, {
      'productId': productId,
      'userId': userId,
      'actionType': 'take',
      'timestamp': timestamp,
    });
    
    await batch.commit();
  }
  
  // Отметить товар как возвращённый
  Future<void> markReturned({
    required String productId,
    required String userId,
    required int timestamp,
  }) async {
    final batch = _firestore.batch();
    
    // Обновляем товар
    final productRef = _firestore.collection(_productsCollection).doc(productId);
    batch.update(productRef, {
      'isAvailable': true,
      'takenByUserId': null,
      'takenAt': null,
    });
    
    // Добавляем запись о действии
    final actionRef = _firestore.collection(_actionsCollection).doc();
    batch.set(actionRef, {
      'productId': productId,
      'userId': userId,
      'actionType': 'return',
      'timestamp': timestamp,
    });
    
    await batch.commit();
  }
  
  // Синхронизация локальных данных с Firebase
  Future<void> syncLocalProduct(Product product) async {
    try {
      await addProduct(product);
    } catch (e) {
      // Если нет интернета, данные сохранятся при следующей синхронизации
      rethrow;
    }
  }
}

// Вспомогательные функции для base64
String base64Encode(Uint8List bytes) {
  return String.fromCharCodes(bytes);
}

Uint8List base64Decode(String str) {
  return Uint8List.fromList(str.codeUnits);
}