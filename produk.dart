import 'package:flutter/material.dart';
import '../components/common.dart';
import '../database/app_store.dart';
import '../models/product.dart';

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
