import 'package:flutter/material.dart';
import '../components/common.dart';
import '../database/app_store.dart';
import 'home.dart';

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
