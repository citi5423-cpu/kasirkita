import 'package:flutter/material.dart';
import '../components/common.dart';
import '../database/app_store.dart';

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
