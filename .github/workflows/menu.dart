import 'package:flutter/material.dart';
import '../components/common.dart';
import '../database/app_store.dart';
import 'detail_produk.dart';
import 'transaksi.dart';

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
