class Product {
  final String id;
  String name;
  int price;
  int stock;
  String emoji;
  String description;

  Product({
    required this.id,
    required this.name,
    required this.price,
    required this.stock,
    this.emoji = '📦',
    this.description = '',
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'price': price,
        'stock': stock,
        'emoji': emoji,
        'description': description,
      };

  factory Product.fromJson(Map<String, dynamic> j) => Product(
        id: j['id'] as String,
        name: j['name'] as String,
        price: j['price'] as int,
        stock: j['stock'] as int,
        emoji: (j['emoji'] ?? '📦') as String,
        description: (j['description'] ?? '') as String,
      );
}
