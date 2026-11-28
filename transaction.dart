class SaleItem {
  final String name;
  final int price;
  final int qty;

  SaleItem({required this.name, required this.price, required this.qty});

  int get subtotal => price * qty;

  Map<String, dynamic> toJson() => {'name': name, 'price': price, 'qty': qty};

  factory SaleItem.fromJson(Map<String, dynamic> j) => SaleItem(
        name: j['name'] as String,
        price: j['price'] as int,
        qty: j['qty'] as int,
      );
}

class SaleTransaction {
  final String id;
  final DateTime date;
  final List<SaleItem> items;
  final int total;
  final int paid;

  SaleTransaction({
    required this.id,
    required this.date,
    required this.items,
    required this.total,
    required this.paid,
  });

  int get change => paid - total;

  Map<String, dynamic> toJson() => {
        'id': id,
        'date': date.toIso8601String(),
        'items': items.map((e) => e.toJson()).toList(),
        'total': total,
        'paid': paid,
      };

  factory SaleTransaction.fromJson(Map<String, dynamic> j) => SaleTransaction(
        id: j['id'] as String,
        date: DateTime.parse(j['date'] as String),
        items: (j['items'] as List)
            .map((e) => SaleItem.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        total: j['total'] as int,
        paid: j['paid'] as int,
      );
}
