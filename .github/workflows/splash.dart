import 'dart:async';
import 'package:flutter/material.dart';
import '../components/common.dart';
import '../database/app_store.dart';
import 'home.dart';
import 'login.dart';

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
