import 'package:flutter/material.dart';
import '../components/common.dart';
import '../database/app_store.dart';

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
