import 'package:flutter/material.dart';
import '../components/common.dart';
import '../database/app_store.dart';
import 'laporan.dart';
import 'menu.dart';
import 'produk.dart';
import 'profil.dart';
import 'transaksi.dart';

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
