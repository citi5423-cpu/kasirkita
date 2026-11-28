import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/product.dart';
import '../models/transaction.dart';

/// Penyimpanan data lokal (di HP) memakai SharedPreferences.
/// Semua data (akun, produk, transaksi) disimpan sebagai JSON.
class AppStore extends ChangeNotifier {
  AppStore._();
  static final AppStore instance = AppStore._();

  late SharedPreferences _prefs;

  List<Map<String, dynamic>> _users = [];
  Map<String, dynamic>? currentUser;
  final List<Product> products = [];
  final Map<String, int> cart = {}; // productId -> qty
  final List<SaleTransaction> transactions = [];
  SaleTransaction? lastSale;

  bool get isLoggedIn => currentUser != null;

  // ---------------------------------------------------------------- INIT
  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();

    // Akun
    final u = _prefs.getString('users');
    if (u == null) {
      _users = [
        {
          'name': 'Siti Rohmah',
          'username': 'kasir',
          'email': 'siti.rohmah@gmail.com',
          'password': '123456',
        }
      ];
      await _saveUsers();
    } else {
      _users = (jsonDecode(u) as List)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
    }
    final cu = _prefs.getString('current_username');
    if (cu != null) {
      for (final x in _users) {
        if (x['username'] == cu) currentUser = x;
      }
    }

    // Produk
    final p = _prefs.getString('products');
    if (p == null) {
      products.addAll([
        Product(
            id: 'p1',
            name: 'Air Mineral',
            price: 3000,
            stock: 50,
            emoji: '💧',
            description: 'Air mineral kemasan 600ml.'),
        Product(
            id: 'p2',
            name: 'Keripik',
            price: 5000,
            stock: 30,
            emoji: '🍟',
            description: 'Keripik gurih kemasan 60g.'),
        Product(
            id: 'p3',
            name: 'Coklat',
            price: 7000,
            stock: 25,
            emoji: '🍫',
            description: 'Coklat batang manis.'),
        Product(
            id: 'p4',
            name: 'Es Teh',
            price: 5000,
            stock: 40,
            emoji: '🧋',
            description: 'Es teh manis segar.'),
      ]);
      await _saveProducts();
    } else {
      products.addAll((jsonDecode(p) as List)
          .map((e) => Product.fromJson(Map<String, dynamic>.from(e as Map))));
    }

    // Transaksi
    final t = _prefs.getString('transactions');
    if (t != null) {
      transactions.addAll((jsonDecode(t) as List).map(
          (e) => SaleTransaction.fromJson(Map<String, dynamic>.from(e as Map))));
    }
  }

  Future<void> _saveUsers() => _prefs.setString('users', jsonEncode(_users));
  Future<void> _saveProducts() =>
      _prefs.setString('products', jsonEncode(products.map((e) => e.toJson()).toList()));
  Future<void> _saveTransactions() => _prefs.setString(
      'transactions', jsonEncode(transactions.map((e) => e.toJson()).toList()));

  // ---------------------------------------------------------------- AKUN
  /// Mengembalikan pesan error, atau null kalau berhasil.
  String? login(String id, String password) {
    final key = id.trim().toLowerCase();
    if (key.isEmpty || password.isEmpty) return 'Email/username dan password wajib diisi';
    for (final u in _users) {
      final match = (u['username'] as String).toLowerCase() == key ||
          (u['email'] as String).toLowerCase() == key;
      if (match && u['password'] == password) {
        currentUser = u;
        _prefs.setString('current_username', u['username'] as String);
        notifyListeners();
        return null;
      }
    }
    return 'Email/username atau password salah';
  }

  String? register(String name, String email, String password) {
    final e = email.trim().toLowerCase();
    if (name.trim().isEmpty || e.isEmpty || password.isEmpty) {
      return 'Semua kolom wajib diisi';
    }
    if (!e.contains('@')) return 'Format email tidak valid';
    if (password.length < 6) return 'Password minimal 6 karakter';
    for (final u in _users) {
      if ((u['email'] as String).toLowerCase() == e) return 'Email sudah terdaftar';
    }
    final user = {
      'name': name.trim(),
      'username': e.split('@').first,
      'email': e,
      'password': password,
    };
    _users.add(user);
    _saveUsers();
    currentUser = user;
    _prefs.setString('current_username', user['username'] as String);
    notifyListeners();
    return null;
  }

  void updateName(String name) {
    if (currentUser == null || name.trim().isEmpty) return;
    currentUser!['name'] = name.trim();
    _saveUsers();
    notifyListeners();
  }

  void logout() {
    currentUser = null;
    cart.clear();
    _prefs.remove('current_username');
    notifyListeners();
  }

  // -------------------------------------------------------------- PRODUK
  Product? productById(String id) {
    for (final p in products) {
      if (p.id == id) return p;
    }
    return null;
  }

  void addProduct(Product p) {
    products.add(p);
    _saveProducts();
    notifyListeners();
  }

  void updateProduct() {
    _saveProducts();
    notifyListeners();
  }

  void deleteProduct(String id) {
    products.removeWhere((p) => p.id == id);
    cart.remove(id);
    _saveProducts();
    notifyListeners();
  }

  // ------------------------------------------------------------ KERANJANG
  int get cartCount => cart.values.fold(0, (a, b) => a + b);

  int get cartTotal {
    var total = 0;
    cart.forEach((id, qty) {
      final p = productById(id);
      if (p != null) total += p.price * qty;
    });
    return total;
  }

  /// Mengembalikan pesan error (misal stok habis) atau null.
  String? addToCart(Product p) {
    final current = cart[p.id] ?? 0;
    if (current + 1 > p.stock) return 'Stok ${p.name} tidak cukup';
    cart[p.id] = current + 1;
    notifyListeners();
    return null;
  }

  void decreaseCart(Product p) {
    final current = cart[p.id] ?? 0;
    if (current <= 1) {
      cart.remove(p.id);
    } else {
      cart[p.id] = current - 1;
    }
    notifyListeners();
  }

  void removeFromCart(String id) {
    cart.remove(id);
    notifyListeners();
  }

  /// Proses pembayaran. Mengembalikan pesan error atau null kalau sukses.
  String? checkout(int paid) {
    if (cart.isEmpty) return 'Keranjang masih kosong';
    final total = cartTotal;
    if (paid < total) return 'Uang pembayaran kurang';

    final items = <SaleItem>[];
    for (final entry in cart.entries) {
      final p = productById(entry.key);
      if (p == null) continue;
      if (entry.value > p.stock) return 'Stok ${p.name} tidak cukup';
      items.add(SaleItem(name: p.name, price: p.price, qty: entry.value));
    }
    for (final entry in cart.entries) {
      final p = productById(entry.key);
      if (p != null) p.stock -= entry.value;
    }
    final sale = SaleTransaction(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      date: DateTime.now(),
      items: items,
      total: total,
      paid: paid,
    );
    transactions.insert(0, sale);
    lastSale = sale;
    cart.clear();
    _saveProducts();
    _saveTransactions();
    notifyListeners();
    return null;
  }

  // -------------------------------------------------------------- LAPORAN
  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  int get todayTotal => transactions
      .where((t) => _sameDay(t.date, DateTime.now()))
      .fold(0, (a, t) => a + t.total);

  int get todayCount =>
      transactions.where((t) => _sameDay(t.date, DateTime.now())).length;

  int get allTotal => transactions.fold(0, (a, t) => a + t.total);
}
