import 'dart:typed_data';

class Product {
  String id;
  String name;
  String description;
  bool isAvailable;
  double price;
  String category;
  Uint8List? imageBytes;     // байты фото (для загруженных товаров)

  Product({
    required this.id,
    required this.name,
    required this.description,
    required this.isAvailable,
    required this.price,
    required this.category,
    this.imageBytes,
  });
}

List<Product> getDemoProducts() {
  return [
    Product(
      id: '1',
      name: 'Чехол для iPhone 14',
      description: 'Силиконовый чехол, защита от ударов',
      isAvailable: true,
      price: 899,
      category: 'Аксессуары',
    ),
    Product(
      id: '2',
      name: 'Наушники Apple AirPods 2',
      description: 'Беспроводные наушники с зарядным футляром',
      isAvailable: false,
      price: 8999,
      category: 'Наушники',
    ),
    Product(
      id: '3',
      name: 'Sony PlayStation 5 Slim',
      description: 'Игровая приставка, 825 ГБ SSD, 2 геймпада',
      isAvailable: false,
      price: 49999,
      category: 'Игровые приставки',
    ),
    Product(
      id: '4',
      name: 'iPhone 15 Pro',
      description: 'Новейший iPhone с титановым корпусом и A17 Pro',
      isAvailable: true,
      price: 110990,
      category: 'Телефоны',
    ),
    Product(
      id: '5',
      name: 'iPad Air',
      description: 'Планшет для творчества и учебы, поддержка Apple Pencil',
      isAvailable: true,
      price: 54999,
      category: 'Планшеты',
    ),
    Product(
      id: '6',
      name: 'Apple Watch Series 9',
      description: 'Умные часы с отслеживанием здоровья и фитнеса',
      isAvailable: false,
      price: 39999,
      category: 'Аксессуары',
    ),
  ];
}