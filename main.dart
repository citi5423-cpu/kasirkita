import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ===== models/product.dart =====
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

// ===== models/transaction.dart =====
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

// ===== database/app_store.dart =====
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

// ===== components/common.dart =====
const Color kBlue = Color(0xFF2F6FD0);
const Color kBlueLight = Color(0xFFEAF1FF);
const Color kBg = Color(0xFFF5F8FF);

/// Format angka menjadi "Rp 250.000"
String rupiah(int n) {
  final s = n.abs().toString();
  final buf = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) buf.write('.');
    buf.write(s[i]);
  }
  return '${n < 0 ? '-' : ''}Rp $buf';
}

String two(int n) => n.toString().padLeft(2, '0');

String formatDate(DateTime d) =>
    '${two(d.day)}/${two(d.month)}/${d.year} ${two(d.hour)}.${two(d.minute)}';

String formatTime(DateTime d) => '${two(d.hour)}.${two(d.minute)}';

void showMsg(BuildContext context, String msg) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating));
}

/// Kotak emoji sebagai pengganti foto produk
class ProductAvatar extends StatelessWidget {
  final String emoji;
  final double size;
  const ProductAvatar({super.key, required this.emoji, this.size = 56});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: kBlueLight,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(emoji, style: TextStyle(fontSize: size * 0.5)),
    );
  }
}

class PrimaryButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  const PrimaryButton({super.key, required this.label, this.icon, this.onPressed});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: ElevatedButton.icon(
        onPressed: onPressed,
        icon: icon == null ? const SizedBox.shrink() : Icon(icon, size: 20),
        label: Text(label, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
        style: ElevatedButton.styleFrom(
          backgroundColor: kBlue,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
    );
  }
}

InputDecoration fieldDecoration(String hint, {IconData? icon, Widget? suffix}) {
  return InputDecoration(
    hintText: hint,
    prefixIcon: icon == null ? null : Icon(icon, color: Colors.black87),
    suffixIcon: suffix,
    filled: true,
    fillColor: Colors.white,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: Color(0xFFD9E2F2)),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: Color(0xFFD9E2F2)),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: kBlue, width: 1.5),
    ),
  );
}

// ===== pages/splash.dart =====
class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> {
  @override
  void initState() {
    super.initState();
    Timer(const Duration(seconds: 2), () {
      if (!mounted) return;
      final next = AppStore.instance.isLoggedIn ? const HomePage() : const LoginPage();
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => next));
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: const [
            Icon(Icons.shopping_cart_outlined, size: 96, color: kBlue),
            SizedBox(height: 12),
            Text('KasirKita',
                style: TextStyle(fontSize: 38, fontWeight: FontWeight.w800, color: kBlue)),
            SizedBox(height: 10),
            Text('Belanja lebih mudah,\ntransaksi lebih cepat!',
                textAlign: TextAlign.center, style: TextStyle(fontSize: 15)),
          ],
        ),
      ),
    );
  }
}

// ===== pages/login.dart =====
class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _name = TextEditingController();
  final _id = TextEditingController();
  final _pass = TextEditingController();
  bool _register = false;
  bool _hide = true;

  @override
  void dispose() {
    _name.dispose();
    _id.dispose();
    _pass.dispose();
    super.dispose();
  }

  void _submit() {
    final store = AppStore.instance;
    final err = _register
        ? store.register(_name.text, _id.text, _pass.text)
        : store.login(_id.text, _pass.text);
    if (err != null) {
      showMsg(context, err);
      return;
    }
    Navigator.of(context)
        .pushReplacement(MaterialPageRoute(builder: (_) => const HomePage()));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                Text(_register ? 'Buat Akun' : 'Masuk ke Akun',
                    style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
                const SizedBox(height: 6),
                Text(_register ? 'Daftar untuk mulai berjualan' : 'Selamat datang kembali!'),
                const SizedBox(height: 28),
                if (_register) ...[
                  TextField(
                      controller: _name,
                      decoration: fieldDecoration('Nama lengkap', icon: Icons.person_outline)),
                  const SizedBox(height: 14),
                ],
                TextField(
                  controller: _id,
                  keyboardType: TextInputType.emailAddress,
                  decoration: fieldDecoration(
                      _register ? 'Email' : 'Email atau Username',
                      icon: Icons.mail_outline),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _pass,
                  obscureText: _hide,
                  decoration: fieldDecoration('Password',
                      icon: Icons.lock_outline,
                      suffix: IconButton(
                        icon: Icon(_hide ? Icons.visibility_off_outlined : Icons.visibility_outlined),
                        onPressed: () => setState(() => _hide = !_hide),
                      )),
                ),
                const SizedBox(height: 20),
                PrimaryButton(label: _register ? 'Daftar' : 'Login', onPressed: _submit),
                const SizedBox(height: 16),
                const Row(children: [
                  Expanded(child: Divider()),
                  Padding(padding: EdgeInsets.symmetric(horizontal: 10), child: Text('atau')),
                  Expanded(child: Divider()),
                ]),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: OutlinedButton.icon(
                    onPressed: () => showMsg(context,
                        'Daftar dengan Google butuh Firebase (belum diaktifkan di versi ini)'),
                    icon: const Text('G',
                        style: TextStyle(
                            fontWeight: FontWeight.w800, fontSize: 18, color: Colors.red)),
                    label: const Text('Daftar dengan Google'),
                    style: OutlinedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: Colors.black87,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(_register ? 'Sudah punya akun? ' : 'Belum punya akun? '),
                    GestureDetector(
                      onTap: () => setState(() => _register = !_register),
                      child: Text(_register ? 'Login' : 'Daftar',
                          style: const TextStyle(color: kBlue, fontWeight: FontWeight.w700)),
                    ),
                  ],
                ),
                if (!_register) ...[
                  const SizedBox(height: 24),
                  const Text('Akun contoh: kasir / 123456',
                      style: TextStyle(color: Colors.black54, fontSize: 12)),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ===== pages/detail_produk.dart =====
class DetailProdukPage extends StatelessWidget {
  final Product product;
  const DetailProdukPage({super.key, required this.product});

  @override
  Widget build(BuildContext context) {
    final store = AppStore.instance;
    return Scaffold(
      appBar: AppBar(title: const Text('Detail Produk')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 200,
              width: double.infinity,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                  color: const Color(0xFFE6E9FF), borderRadius: BorderRadius.circular(16)),
              child: Text(product.emoji, style: const TextStyle(fontSize: 96)),
            ),
            const SizedBox(height: 18),
            Text(product.name, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            Text(rupiah(product.price),
                style: const TextStyle(fontSize: 22, color: kBlue, fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            Text('Stok tersedia: ${product.stock}'),
            const Divider(height: 28),
            const Text('Deskripsi :', style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Text(product.description.isEmpty ? '-' : product.description),
            const Spacer(),
            PrimaryButton(
              label: 'Tambah ke Keranjang',
              icon: Icons.shopping_cart_outlined,
              onPressed: () {
                final err = store.addToCart(product);
                showMsg(context, err ?? '${product.name} ditambahkan ke keranjang');
              },
            ),
          ],
        ),
      ),
    );
  }
}

// ===== pages/produk.dart =====
/// Kelola data produk: lihat, tambah, ubah, hapus.
class ProdukPage extends StatelessWidget {
  const ProdukPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = AppStore.instance;
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        return Scaffold(
          appBar: AppBar(title: const Text('Data Produk')),
          floatingActionButton: FloatingActionButton.extended(
            backgroundColor: kBlue,
            foregroundColor: Colors.white,
            icon: const Icon(Icons.add),
            label: const Text('Tambah'),
            onPressed: () => Navigator.push(
                context, MaterialPageRoute(builder: (_) => const FormProdukPage())),
          ),
          body: store.products.isEmpty
              ? const Center(child: Text('Belum ada produk'))
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
                  itemCount: store.products.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, i) {
                    final p = store.products[i];
                    return Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFE6ECF7)),
                      ),
                      child: Row(
                        children: [
                          ProductAvatar(emoji: p.emoji, size: 50),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(p.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                                Text('${rupiah(p.price)}  •  Stok ${p.stock}',
                                    style: const TextStyle(fontSize: 12, color: Colors.black54)),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.edit_outlined, color: kBlue),
                            onPressed: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                    builder: (_) => FormProdukPage(product: p))),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete_outline, color: Colors.red),
                            onPressed: () async {
                              final ok = await showDialog<bool>(
                                context: context,
                                builder: (ctx) => AlertDialog(
                                  title: const Text('Hapus produk?'),
                                  content: Text('${p.name} akan dihapus.'),
                                  actions: [
                                    TextButton(
                                        onPressed: () => Navigator.pop(ctx, false),
                                        child: const Text('Batal')),
                                    TextButton(
                                        onPressed: () => Navigator.pop(ctx, true),
                                        child: const Text('Hapus')),
                                  ],
                                ),
                              );
                              if (ok == true) store.deleteProduct(p.id);
                            },
                          ),
                        ],
                      ),
                    );
                  },
                ),
        );
      },
    );
  }
}

/// Form Tambah / Ubah Produk
class FormProdukPage extends StatefulWidget {
  final Product? product;
  const FormProdukPage({super.key, this.product});

  @override
  State<FormProdukPage> createState() => _FormProdukPageState();
}

class _FormProdukPageState extends State<FormProdukPage> {
  static const _emojis = ['💧', '🍟', '🍫', '🧋', '🍞', '🥤', '🍜', '🍪', '🥚', '🧃', '🛒', '📦'];

  late final TextEditingController _name;
  late final TextEditingController _price;
  late final TextEditingController _stock;
  late final TextEditingController _desc;
  late String _emoji;

  bool get _edit => widget.product != null;

  @override
  void initState() {
    super.initState();
    final p = widget.product;
    _name = TextEditingController(text: p?.name ?? '');
    _price = TextEditingController(text: p == null ? '' : p.price.toString());
    _stock = TextEditingController(text: p == null ? '' : p.stock.toString());
    _desc = TextEditingController(text: p?.description ?? '');
    _emoji = p?.emoji ?? '📦';
  }

  @override
  void dispose() {
    _name.dispose();
    _price.dispose();
    _stock.dispose();
    _desc.dispose();
    super.dispose();
  }

  void _save() {
    final name = _name.text.trim();
    final price = int.tryParse(_price.text.trim());
    final stock = int.tryParse(_stock.text.trim());
    if (name.isEmpty || price == null || stock == null || price < 0 || stock < 0) {
      showMsg(context, 'Nama, harga, dan stok wajib diisi dengan benar');
      return;
    }
    final store = AppStore.instance;
    if (_edit) {
      final p = widget.product!;
      p.name = name;
      p.price = price;
      p.stock = stock;
      p.emoji = _emoji;
      p.description = _desc.text.trim();
      store.updateProduct();
    } else {
      store.addProduct(Product(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        name: name,
        price: price,
        stock: stock,
        emoji: _emoji,
        description: _desc.text.trim(),
      ));
    }
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    const label = TextStyle(fontWeight: FontWeight.w700);
    return Scaffold(
      appBar: AppBar(title: Text(_edit ? 'Ubah Produk' : 'Tambah Produk')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Center(child: ProductAvatar(emoji: _emoji, size: 90)),
          const SizedBox(height: 8),
          const Center(child: Text('Pilih ikon produk')),
          const SizedBox(height: 8),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final e in _emojis)
                GestureDetector(
                  onTap: () => setState(() => _emoji = e),
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: e == _emoji ? kBlueLight : Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: e == _emoji ? kBlue : const Color(0xFFE0E6F2)),
                    ),
                    child: Text(e, style: const TextStyle(fontSize: 22)),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 20),
          const Text('Nama Produk', style: label),
          const SizedBox(height: 6),
          TextField(controller: _name, decoration: fieldDecoration('Masukkan nama produk')),
          const SizedBox(height: 14),
          const Text('Harga', style: label),
          const SizedBox(height: 6),
          TextField(
              controller: _price,
              keyboardType: TextInputType.number,
              decoration: fieldDecoration('Masukkan harga')),
          const SizedBox(height: 14),
          const Text('Stok', style: label),
          const SizedBox(height: 6),
          TextField(
              controller: _stock,
              keyboardType: TextInputType.number,
              decoration: fieldDecoration('Masukkan stok')),
          const SizedBox(height: 14),
          const Text('Deskripsi (opsional)', style: label),
          const SizedBox(height: 6),
          TextField(controller: _desc, maxLines: 2, decoration: fieldDecoration('Deskripsi produk')),
          const SizedBox(height: 24),
          PrimaryButton(label: 'Simpan', onPressed: _save),
        ],
      ),
    );
  }
}

// ===== pages/menu.dart =====
/// Halaman Menu: daftar barang, tombol + untuk menambah ke keranjang.
class MenuPage extends StatefulWidget {
  const MenuPage({super.key});

  @override
  State<MenuPage> createState() => _MenuPageState();
}

class _MenuPageState extends State<MenuPage> {
  final _store = AppStore.instance;
  bool _searching = false;
  String _query = '';

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _store,
      builder: (context, _) {
        final items = _store.products
            .where((p) => p.name.toLowerCase().contains(_query.toLowerCase()))
            .toList();
        return Scaffold(
          appBar: AppBar(
            automaticallyImplyLeading: false,
            title: _searching
                ? TextField(
                    autofocus: true,
                    decoration: const InputDecoration(hintText: 'Cari barang...', border: InputBorder.none),
                    onChanged: (v) => setState(() => _query = v),
                  )
                : const Text('Menu'),
            actions: [
              IconButton(
                icon: Icon(_searching ? Icons.close : Icons.search),
                onPressed: () => setState(() {
                  _searching = !_searching;
                  if (!_searching) _query = '';
                }),
              ),
              Badge(
                isLabelVisible: _store.cartCount > 0,
                label: Text('${_store.cartCount}'),
                child: IconButton(
                  icon: const Icon(Icons.shopping_cart_outlined),
                  onPressed: () => Navigator.push(context,
                      MaterialPageRoute(builder: (_) => const TransaksiPage())),
                ),
              ),
              const SizedBox(width: 8),
            ],
          ),
          body: items.isEmpty
              ? const Center(child: Text('Barang tidak ditemukan'))
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, i) {
                    final p = items[i];
                    return InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () => Navigator.push(context,
                          MaterialPageRoute(builder: (_) => DetailProdukPage(product: p))),
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: const Color(0xFFE6ECF7)),
                        ),
                        child: Row(
                          children: [
                            ProductAvatar(emoji: p.emoji),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(p.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                                  const SizedBox(height: 2),
                                  Text(rupiah(p.price)),
                                  Text('Stok: ${p.stock}',
                                      style: TextStyle(
                                          fontSize: 12,
                                          color: p.stock == 0 ? Colors.red : Colors.black54)),
                                ],
                              ),
                            ),
                            IconButton.filled(
                              style: IconButton.styleFrom(backgroundColor: kBlue),
                              icon: const Icon(Icons.add, color: Colors.white),
                              onPressed: () {
                                final err = _store.addToCart(p);
                                showMsg(context, err ?? '${p.name} ditambahkan ke keranjang');
                              },
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        );
      },
    );
  }
}

// ===== pages/transaksi.dart =====
/// Halaman Transaksi + Keranjang
class TransaksiPage extends StatefulWidget {
  const TransaksiPage({super.key});

  @override
  State<TransaksiPage> createState() => _TransaksiPageState();
}

class _TransaksiPageState extends State<TransaksiPage> {
  final _store = AppStore.instance;
  final _paid = TextEditingController();

  @override
  void dispose() {
    _paid.dispose();
    super.dispose();
  }

  Future<void> _pay() async {
    final paid = int.tryParse(_paid.text.trim()) ?? 0;
    final err = _store.checkout(paid);
    if (err != null) {
      showMsg(context, err);
      return;
    }
    final sale = _store.lastSale!;
    _paid.clear();
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(children: [
          Icon(Icons.check_circle, color: Colors.green),
          SizedBox(width: 8),
          Text('Transaksi Berhasil'),
        ]),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Total   : ${rupiah(sale.total)}'),
            Text('Bayar   : ${rupiah(sale.paid)}'),
            Text('Kembali : ${rupiah(sale.change)}',
                style: const TextStyle(fontWeight: FontWeight.w800)),
          ],
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('OK'))],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _store,
      builder: (context, _) {
        final entries = _store.cart.entries.toList();
        final total = _store.cartTotal;
        final paid = int.tryParse(_paid.text.trim()) ?? 0;
        return Scaffold(
          appBar: AppBar(title: const Text('Transaksi')),
          body: Column(
            children: [
              Expanded(
                child: entries.isEmpty
                    ? const Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.shopping_cart_outlined, size: 64, color: Colors.black26),
                            SizedBox(height: 8),
                            Text('Keranjang masih kosong'),
                            Text('Tambahkan barang dari halaman Menu',
                                style: TextStyle(color: Colors.black54, fontSize: 12)),
                          ],
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: entries.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (context, i) {
                          final p = _store.productById(entries[i].key);
                          if (p == null) return const SizedBox.shrink();
                          final qty = entries[i].value;
                          return Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: const Color(0xFFE6ECF7)),
                            ),
                            child: Row(
                              children: [
                                ProductAvatar(emoji: p.emoji, size: 48),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(p.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                                      Text('${rupiah(p.price)} x $qty = ${rupiah(p.price * qty)}',
                                          style: const TextStyle(fontSize: 12)),
                                    ],
                                  ),
                                ),
                                IconButton(
                                    icon: const Icon(Icons.remove_circle_outline),
                                    onPressed: () => _store.decreaseCart(p)),
                                Text('$qty', style: const TextStyle(fontWeight: FontWeight.w700)),
                                IconButton(
                                    icon: const Icon(Icons.add_circle, color: kBlue),
                                    onPressed: () {
                                      final err = _store.addToCart(p);
                                      if (err != null) showMsg(context, err);
                                    }),
                              ],
                            ),
                          );
                        },
                      ),
              ),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: const BoxDecoration(
                  color: kBg,
                  border: Border(top: BorderSide(color: Color(0xFFE0E6F2))),
                ),
                child: SafeArea(
                  top: false,
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Total Belanja', style: TextStyle(fontWeight: FontWeight.w600)),
                          Text(rupiah(total),
                              style: const TextStyle(
                                  fontSize: 22, fontWeight: FontWeight.w800, color: kBlue)),
                        ],
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _paid,
                        keyboardType: TextInputType.number,
                        onChanged: (_) => setState(() {}),
                        decoration: fieldDecoration('Uang pembayaran', icon: Icons.payments_outlined),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          TextButton(
                            onPressed: total == 0
                                ? null
                                : () => setState(() => _paid.text = total.toString()),
                            child: const Text('Uang pas'),
                          ),
                          const Spacer(),
                          Text(paid >= total && total > 0
                              ? 'Kembalian: ${rupiah(paid - total)}'
                              : ''),
                        ],
                      ),
                      PrimaryButton(
                          label: 'Bayar', icon: Icons.check, onPressed: entries.isEmpty ? null : _pay),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// ===== pages/laporan.dart =====
/// Laporan penjualan + riwayat transaksi
class LaporanPage extends StatelessWidget {
  const LaporanPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = AppStore.instance;
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        return Scaffold(
          appBar: AppBar(title: const Text('Laporan Penjualan')),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Row(
                children: [
                  Expanded(
                      child: _Summary(
                          title: 'Hari Ini',
                          value: rupiah(store.todayTotal),
                          sub: '${store.todayCount} transaksi')),
                  const SizedBox(width: 12),
                  Expanded(
                      child: _Summary(
                          title: 'Semua',
                          value: rupiah(store.allTotal),
                          sub: '${store.transactions.length} transaksi')),
                ],
              ),
              const SizedBox(height: 18),
              const Text('Riwayat Transaksi',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
              const SizedBox(height: 8),
              if (store.transactions.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 40),
                  child: Center(child: Text('Belum ada transaksi')),
                ),
              for (final t in store.transactions)
                Card(
                  elevation: 0,
                  color: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: const BorderSide(color: Color(0xFFE6ECF7)),
                  ),
                  child: ExpansionTile(
                    shape: const Border(),
                    collapsedShape: const Border(),
                    leading: const CircleAvatar(
                        backgroundColor: kBlueLight,
                        child: Icon(Icons.receipt_long_outlined, color: kBlue)),
                    title: Text(rupiah(t.total), style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text(formatDate(t.date)),
                    children: [
                      for (final it in t.items)
                        ListTile(
                          dense: true,
                          title: Text('${it.name} x${it.qty}'),
                          trailing: Text(rupiah(it.subtotal)),
                        ),
                      ListTile(
                        dense: true,
                        title: const Text('Bayar'),
                        trailing: Text(rupiah(t.paid)),
                      ),
                      ListTile(
                        dense: true,
                        title: const Text('Kembalian'),
                        trailing: Text(rupiah(t.change)),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _Summary extends StatelessWidget {
  final String title;
  final String value;
  final String sub;
  const _Summary({required this.title, required this.value, required this.sub});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: kBlue, borderRadius: BorderRadius.circular(14)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(color: Colors.white70)),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(value,
                style: const TextStyle(
                    color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800)),
          ),
          Text(sub, style: const TextStyle(color: Colors.white70, fontSize: 12)),
        ],
      ),
    );
  }
}

// ===== pages/profil.dart =====
class ProfilPage extends StatelessWidget {
  const ProfilPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = AppStore.instance;
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final user = store.currentUser;
        final name = (user?['name'] ?? '-') as String;
        final email = (user?['email'] ?? '-') as String;
        return Scaffold(
          appBar: AppBar(title: const Text('Profil'), automaticallyImplyLeading: false),
          body: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const SizedBox(height: 8),
              const Center(
                child: CircleAvatar(
                  radius: 48,
                  backgroundColor: Color(0xFFBBD2F5),
                  child: Icon(Icons.person, size: 56, color: kBlue),
                ),
              ),
              const SizedBox(height: 12),
              Center(child: Text(name, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800))),
              Center(child: Text(email, style: const TextStyle(color: Colors.black54))),
              const SizedBox(height: 20),
              _Row(
                icon: Icons.receipt_long_outlined,
                label: 'Riwayat Transaksi',
                onTap: () => Navigator.push(
                    context, MaterialPageRoute(builder: (_) => const LaporanPage())),
              ),
              _Row(
                icon: Icons.settings_outlined,
                label: 'Pengaturan Akun',
                onTap: () => _editName(context, name),
              ),
              _Row(
                icon: Icons.help_outline,
                label: 'Bantuan',
                onTap: () => showDialog<void>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Bantuan'),
                    content: const Text(
                        '1. Tambah barang di menu Produk.\n'
                        '2. Pilih barang di menu Menu (tombol +).\n'
                        '3. Buka keranjang, isi uang bayar, tekan Bayar.\n'
                        '4. Lihat hasil penjualan di menu Laporan.'),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Tutup'))
                    ],
                  ),
                ),
              ),
              _Row(
                icon: Icons.info_outline,
                label: 'Tentang Aplikasi',
                onTap: () => showAboutDialog(
                  context: context,
                  applicationName: 'KasirKita',
                  applicationVersion: '1.0.0',
                  applicationIcon: const Icon(Icons.shopping_cart, color: kBlue, size: 40),
                  children: const [
                    Text('Aplikasi kasir untuk UMKM.\nProyek PPB - Kelompok 10, XI PPLG 1.')
                  ],
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                height: 50,
                child: OutlinedButton.icon(
                  onPressed: () {
                    store.logout();
                    Navigator.of(context).pushAndRemoveUntil(
                        MaterialPageRoute(builder: (_) => const LoginPage()), (r) => false);
                  },
                  icon: const Icon(Icons.logout, color: kBlue),
                  label: const Text('Keluar', style: TextStyle(color: kBlue, fontWeight: FontWeight.w700)),
                  style: OutlinedButton.styleFrom(
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    side: const BorderSide(color: kBlue),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _editName(BuildContext context, String current) {
    final c = TextEditingController(text: current);
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Ubah Nama'),
        content: TextField(controller: c, decoration: fieldDecoration('Nama lengkap')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          TextButton(
            onPressed: () {
              AppStore.instance.updateName(c.text);
              Navigator.pop(ctx);
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _Row({required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(icon, color: Colors.black87),
          title: Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
          trailing: const Icon(Icons.chevron_right),
          onTap: onTap,
        ),
        const Divider(height: 1),
      ],
    );
  }
}

// ===== pages/home.dart =====
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      DashboardPage(onGoTo: (i) => setState(() => _index = i)),
      const MenuPage(),
      const LaporanPage(),
      const ProfilPage(),
    ];
    return Scaffold(
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        backgroundColor: Colors.white,
        indicatorColor: kBlueLight,
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home, color: kBlue), label: 'Beranda'),
          NavigationDestination(icon: Icon(Icons.shopping_cart_outlined), selectedIcon: Icon(Icons.shopping_cart, color: kBlue), label: 'Menu'),
          NavigationDestination(icon: Icon(Icons.bar_chart_outlined), selectedIcon: Icon(Icons.bar_chart, color: kBlue), label: 'Laporan'),
          NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person, color: kBlue), label: 'Profil'),
        ],
      ),
    );
  }
}

class DashboardPage extends StatelessWidget {
  final void Function(int) onGoTo;
  const DashboardPage({super.key, required this.onGoTo});

  @override
  Widget build(BuildContext context) {
    final store = AppStore.instance;
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: ListenableBuilder(
          listenable: store,
          builder: (context, _) {
            final recent = store.transactions.take(3).toList();
            return ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Row(
                  children: [
                    const Icon(Icons.storefront, color: kBlue, size: 30),
                    const SizedBox(width: 8),
                    const Text('KasirKita',
                        style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                    const Spacer(),
                    IconButton(
                      icon: const Icon(Icons.notifications_none),
                      onPressed: () => showMsg(context, 'Belum ada notifikasi'),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                      color: kBlue, borderRadius: BorderRadius.circular(16)),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Total Penjualan Hari Ini',
                                style: TextStyle(color: Colors.white70)),
                            const SizedBox(height: 6),
                            Text(rupiah(store.todayTotal),
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 26,
                                    fontWeight: FontWeight.w800)),
                            const SizedBox(height: 2),
                            Text('${store.todayCount} transaksi',
                                style: const TextStyle(color: Colors.white70, fontSize: 12)),
                          ],
                        ),
                      ),
                      const Icon(Icons.trending_up, color: Color(0xFFFFC857), size: 38),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 1.5,
                  children: [
                    _Tile(
                        icon: Icons.shopping_cart_outlined,
                        label: 'Transaksi',
                        color: kBlue,
                        onTap: () => Navigator.push(context,
                            MaterialPageRoute(builder: (_) => const TransaksiPage()))),
                    _Tile(
                        icon: Icons.inventory_2_outlined,
                        label: 'Produk',
                        color: Colors.orange,
                        onTap: () => Navigator.push(context,
                            MaterialPageRoute(builder: (_) => const ProdukPage()))),
                    _Tile(
                        icon: Icons.bar_chart,
                        label: 'Laporan',
                        color: kBlue,
                        onTap: () => onGoTo(2)),
                    _Tile(
                        icon: Icons.person,
                        label: 'Profil',
                        color: kBlue,
                        onTap: () => onGoTo(3)),
                  ],
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    const Text('Transaksi Terbaru',
                        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                    const Spacer(),
                    GestureDetector(
                      onTap: () => onGoTo(2),
                      child: const Text('Lihat Semua >',
                          style: TextStyle(color: kBlue, fontSize: 12, fontWeight: FontWeight.w600)),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (recent.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: Center(child: Text('Belum ada transaksi', style: TextStyle(color: Colors.black54))),
                  ),
                for (final t in recent)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const CircleAvatar(
                        backgroundColor: kBlueLight,
                        child: Icon(Icons.shopping_bag_outlined, color: kBlue)),
                    title: Text(t.items.map((e) => e.name).join(', '),
                        maxLines: 1, overflow: TextOverflow.ellipsis),
                    subtitle: Text(rupiah(t.total)),
                    trailing: Text(formatTime(t.date)),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  const _Tile({required this.icon, required this.label, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        decoration: BoxDecoration(color: kBlueLight, borderRadius: BorderRadius.circular(16)),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 34, color: color),
            const SizedBox(height: 6),
            Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}

// ===== main.dart =====
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppStore.instance.init();
  runApp(const KasirKitaApp());
}

class KasirKitaApp extends StatelessWidget {
  const KasirKitaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'KasirKita',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: kBlue),
        scaffoldBackgroundColor: Colors.white,
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          foregroundColor: Colors.black87,
          elevation: 0,
          centerTitle: true,
          titleTextStyle: TextStyle(
              color: Colors.black87, fontSize: 18, fontWeight: FontWeight.w700),
        ),
      ),
      home: const SplashPage(),
    );
  }
}

