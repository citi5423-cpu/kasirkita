import 'package:flutter/material.dart';
import '../components/common.dart';
import '../database/app_store.dart';
import '../models/product.dart';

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
