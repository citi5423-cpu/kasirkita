import 'package:flutter/material.dart';
import '../components/common.dart';
import '../database/app_store.dart';
import 'laporan.dart';
import 'login.dart';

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
