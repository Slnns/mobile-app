import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:typed_data';
import '../models/product.dart';
import '../services/hybrid_db_service.dart';
import '../session.dart';
import '../widgets/add_product_widgets.dart';

class AddProductPage extends StatefulWidget {
  const AddProductPage({super.key});

  @override
  State<AddProductPage> createState() => _AddProductPageState();
}

class _AddProductPageState extends State<AddProductPage> {
  final nameController = TextEditingController();
  final descriptionController = TextEditingController();
  final priceController = TextEditingController();
  final categoryController = TextEditingController();
  
  bool isAvailable = true;
  String? productId;
  String? qrData;
  Uint8List? pickedImageBytes;
  final ImagePicker _picker = ImagePicker();
  bool _isSaving = false;

  Future<void> pickImage() async {
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 70,
      );
      if (image == null) return;

      final bytes = await image.readAsBytes();
      if (!mounted) return;
      setState(() {
        pickedImageBytes = bytes;
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Не удалось выбрать фото'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  bool validateFields() {
    if (nameController.text.isEmpty ||
        descriptionController.text.isEmpty ||
        priceController.text.isEmpty ||
        categoryController.text.isEmpty) {
      
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Заполните все поля'),
          backgroundColor: Colors.red,
        ),
      );
      return false;
    }
    
    if (double.tryParse(priceController.text) == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Цена должна быть числом'),
          backgroundColor: Colors.red,
        ),
      );
      return false;
    }
    
    return true;
  }

  void generateQRCode() {
    if (!validateFields()) return;

    String newId = DateTime.now().millisecondsSinceEpoch.toString();
    
    String data = '''
ID: $newId
Название: ${nameController.text}
Описание: ${descriptionController.text}
Цена: ${priceController.text} ₽
Категория: ${categoryController.text}
Доступен: ${isAvailable ? 'Да' : 'Нет'}
''';

    setState(() {
      productId = newId;
      qrData = data;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('QR-код сгенерирован!'),
        backgroundColor: Colors.green,
      ),
    );
  }

  Future<void> saveProduct() async {
    if (qrData == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Сначала сгенерируйте QR-код'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    if (Session.currentUserRole != 'admin') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Нет прав на создание товаров'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (Session.currentUserId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Пользователь не авторизован'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() {
      _isSaving = true;
    });

    Product newProduct = Product(
      id: productId!,
      name: nameController.text,
      description: descriptionController.text,
      isAvailable: isAvailable,
      price: double.parse(priceController.text),
      category: categoryController.text,
      imageBytes: pickedImageBytes,
    );

    try {
      await HybridDatabaseService.instance.addProduct(newProduct);
      
      if (!mounted) return;
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Товар "${newProduct.name}" добавлен!'),
          backgroundColor: Colors.green,
          duration: const Duration(seconds: 2),
        ),
      );

      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Не удалось сохранить товар: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Добавить товар'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Информация о товаре',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),

            // виджет выбор фото
            ImagePickerSection(
              pickedImageBytes: pickedImageBytes,
              onPickImage: pickImage,
            ),
            const SizedBox(height: 16),
            
            // виджет поля ввода
            AddProductTextField(
              controller: nameController,
              labelText: 'Название товара',
            ),
            const SizedBox(height: 10),
            
            AddProductTextField(
              controller: descriptionController,
              labelText: 'Описание',
              maxLines: 3,
            ),
            const SizedBox(height: 10),
            
            AddProductTextField(
              controller: priceController,
              labelText: 'Цена',
              suffixText: '₽',
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 10),
            
            AddProductTextField(
              controller: categoryController,
              labelText: 'Категория',
            ),
            const SizedBox(height: 10),
            
            // виджет переключатель доступности
            AvailabilitySwitch(
              isAvailable: isAvailable,
              onChanged: (value) {
                setState(() {
                  isAvailable = value;
                });
              },
            ),
            
            const SizedBox(height: 20),
            
            // виджет кнопка генерации QR
            GenerateQRButton(onPressed: generateQRCode),
            
            const SizedBox(height: 20),
            
            // виджет отображение QR-кода (если есть)
            if (qrData != null && productId != null)
              QRCodeDisplay(
                qrData: qrData!,
                productId: productId!,
              ),
            
            // виджет кнопка сохранения (если есть QR)
            if (qrData != null)
              SaveProductButton(
                isLoading: _isSaving,
                onPressed: saveProduct,
              ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    nameController.dispose();
    descriptionController.dispose();
    priceController.dispose();
    categoryController.dispose();
    super.dispose();
  }
}
