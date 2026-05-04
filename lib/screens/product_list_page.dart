import 'package:flutter/material.dart';
import 'package:flutter_application/screens/scan_qr_page.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../models/product.dart';
import 'add_product_page.dart';
import '../services/hybrid_db_service.dart';
import '../session.dart';
import 'login_page.dart';
import '../widgets/product_widgets.dart';

class ProductListPage extends StatefulWidget {
  const ProductListPage({super.key});

  @override
  State<ProductListPage> createState() => _ProductListPageState();
}

class _ProductListPageState extends State<ProductListPage> {
  List<Product> allProducts = [];
  List<Product> displayedProducts = [];
  
  TextEditingController searchController = TextEditingController();
  bool _isLoading = true;
  Stream<List<Product>>? _productsStream;

  @override
  void initState() {
    super.initState();
    _loadProductsRealtime();
  }
  
  void _loadProductsRealtime() {
    _productsStream = HybridDatabaseService.instance.getAllProductsStream();
  }
  
  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  Future<void> _refreshProducts() async {
    final products = await HybridDatabaseService.instance.getAllProducts();
    if (!mounted) return;
    setState(() {
      allProducts = products;
      _applyFilter(searchController.text);
      _isLoading = false;
    });
  }

  void _applyFilter(String query) {
    final lowerQuery = query.toLowerCase();
    if (lowerQuery.isEmpty) {
      displayedProducts = List.from(allProducts);
    } else {
      displayedProducts = allProducts.where((product) {
        return product.name.toLowerCase().contains(lowerQuery) ||
               product.description.toLowerCase().contains(lowerQuery);
      }).toList();
    }
  }

  void _onSearchChanged(String value) {
    // Не вызываем setState здесь, просто обновляем displayedProducts
    _applyFilter(value);
    // Обновляем UI без вызова setState внутри build
    if (mounted) {
      setState(() {});
    }
  }

  String? _parseProductIdFromQr(String qrText) {
    final match = RegExp(r'^ID:\s*(.+)$', multiLine: true).firstMatch(qrText);
    final id = match?.group(1)?.trim();
    return (id == null || id.isEmpty) ? null : id;
  }

  Future<void> _handleScanResult(String qrText) async {
    final userId = Session.currentUserId;
    final userRole = Session.currentUserRole;

    if (userId == null || userRole == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Вы не авторизованы'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (qrText.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Пустые данные QR-кода'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final productId = _parseProductIdFromQr(qrText);
    if (productId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Некорректный QR-код'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (userRole != 'admin' && userRole != 'user') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('У вас нет прав на действия с товарами'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final product = await HybridDatabaseService.instance.getProductById(productId);
    if (!mounted) return;

    if (product == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Товар не найден'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final ts = DateTime.now().millisecondsSinceEpoch;

    if (product.isAvailable) {
      await HybridDatabaseService.instance.markTaken(
        productId: productId,
        userId: userId,
        timestamp: ts,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Товар взят'),
          backgroundColor: Colors.green,
        ),
      );
    } else {
      await HybridDatabaseService.instance.markReturned(
        productId: productId,
        userId: userId,
        timestamp: ts,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Товар возвращен'),
          backgroundColor: Colors.green,
        ),
      );
    }

    await _refreshProducts();
  }

  void scanQRCode() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('QR-код'),
        content: const Text('Что вы хотите сделать?'),
        actions: [
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              final result = await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const ScanQRPage(),
                ),
              );

              if (result is String) {
                await _handleScanResult(result);
              }
            },
            child: const Text('Сканировать'),
          ),
          if (Session.currentUserRole == 'admin')
            TextButton(
              onPressed: () async {
                Navigator.pop(ctx);
                final productAdded = await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const AddProductPage(),
                  ),
                );
                if (productAdded == true) {
                  await _refreshProducts();
                }
              },
              child: const Text('Создать'),
            ),
        ],
      ),
    );
  }

  void _showProductQRCode(Product product) {
    String qrData = '''
ID: ${product.id}
Название: ${product.name}
Описание: ${product.description}
Цена: ${product.price} ₽
Категория: ${product.category}
Доступен: ${product.isAvailable ? 'Да' : 'Нет'}
''';

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(product.name),
        content: Container(
          width: 300,
          padding: const EdgeInsets.all(10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: QrImageView(
                  data: qrData,
                  version: QrVersions.auto,
                  size: 200,
                  backgroundColor: Colors.white,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'ID товара: ${product.id}',
                style: const TextStyle(fontSize: 12, color: Colors.grey),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
            },
            child: const Text('Закрыть'),
          ),
        ],
      ),
    );
  }

  void logout() {
    Session.clear();
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => const LoginPage()),
    );
  }

  @override
 Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Товары'),
        actions: [
          IconButton(
            icon: const Icon(Icons.qr_code_scanner),
            onPressed: scanQRCode,
            tooltip: 'QR-код',
          ),
          IconButton(
            icon: const Icon(Icons.exit_to_app),
            onPressed: logout,
            tooltip: 'Выйти',
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refreshProducts,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: TextField(
                controller: searchController,
                decoration: const InputDecoration(
                  hintText: 'Поиск...',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.search),
                ),
                onChanged: _onSearchChanged,
              ),
            ),
            Expanded(
              child: StreamBuilder<List<Product>>(
                stream: _productsStream,
                builder: (context, AsyncSnapshot<List<Product>> snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting && allProducts.isEmpty) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  
                  if (snapshot.hasError) {
                    return Center(child: Text('Ошибка: ${snapshot.error}'));
                  }
                  
                  if (snapshot.hasData && snapshot.data != null) {
                    final newProducts = snapshot.data!;
                    if (allProducts.length != newProducts.length || 
                        (allProducts.isNotEmpty && allProducts.first.id != newProducts.first.id)) {
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (mounted) {
                          setState(() {
                            allProducts = newProducts;
                            _applyFilter(searchController.text);
                            _isLoading = false;
                          });
                        }
                      });
                    }
                  }
                  
                  if (displayedProducts.isEmpty && !_isLoading) {
                    return const Center(child: Text('Товары не найдены'));
                  }
                  
                  return ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: displayedProducts.length,
                    itemBuilder: (ctx, index) {
                      Product product = displayedProducts[index];
                      return ProductCard(
                        product: product,
                        onQrPressed: () => _showProductQRCode(product),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}