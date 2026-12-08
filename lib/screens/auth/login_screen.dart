import 'dart:convert';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../../db/database_helper.dart';
import '../admin/admin_home_screen.dart';
import '../consumer/consumer_home_screen.dart';
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _passwordController = TextEditingController();

  static const _rememberKey = 'bluebus_remember_me_v1';

  bool _obscurePassword = true;
  bool _rememberMe = false;
  bool _isLoading = false;

  static const _primaryBlue = Color(0xFF1D5FD6);
  static const _darkBlue = Color(0xFF123B8A);
  static const _softInput = Color(0xFFF3F6FB);

  @override
  void initState() {
    super.initState();
    _loadRememberedAccount();
  }

  JSObject? _localStorage() {
    if (!kIsWeb) return null;
    try {
      final ls = globalContext['localStorage'];
      if (ls != null && ls.isA<JSObject>()) {
        return ls as JSObject;
      }
    } catch (_) {}
    return null;
  }

  String _readRememberRaw() {
    final ls = _localStorage();
    if (ls == null) return '';
    try {
      final res = ls.callMethod<JSAny?>('getItem'.toJS, _rememberKey.toJS);
      if (res != null && res.isA<JSString>()) {
        return (res as JSString).toDart;
      }
    } catch (_) {}
    return '';
  }

  void _writeRememberRaw(String value) {
    final ls = _localStorage();
    if (ls == null) return;
    try {
      ls.callMethod<JSAny?>('setItem'.toJS, _rememberKey.toJS, value.toJS);
    } catch (_) {}
  }

  void _removeRememberRaw() {
    final ls = _localStorage();
    if (ls == null) return;
    try {
      ls.callMethod<JSAny?>('removeItem'.toJS, _rememberKey.toJS);
    } catch (_) {}
  }

  void _loadRememberedAccount() {
    if (!kIsWeb) return;
    final raw = _readRememberRaw();
    if (raw.isEmpty) return;
    try {
      final data = jsonDecode(raw) as Map<String, dynamic>;
      setState(() {
        _rememberMe = true;
        _nameController.text = (data['name'] ?? '').toString();
        _passwordController.text = (data['password'] ?? '').toString();
      });
    } catch (_) {}
  }

  void _saveOrClearRemembered(String name, String password) {
    if (!kIsWeb) return;
    if (_rememberMe) {
      _writeRememberRaw(jsonEncode({'name': name, 'password': password}));
    } else {
      _removeRememberRaw();
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    final name = _nameController.text.trim();
    final password = _passwordController.text;
    final user = await DatabaseHelper.instance.loginUserByName(name, password);

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Nama Lengkap atau Password salah!'),
          backgroundColor: Color(0xFFD32F2F),
        ),
      );
      return;
    }

    _saveOrClearRemembered(name, password);

    if (user.role == 'admin') {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => AdminHomeScreen(user: user)),
      );
    } else {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => ConsumerHomeScreen(user: user)),
      );
    }
  }

  Widget _buildBrandPanel({required bool isDesktop}) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isDesktop ? 36 : 24,
        vertical: isDesktop ? 42 : 28,
      ),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF154CB0), Color(0xFF1D5FD6), Color(0xFF3378F6)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Text(
              'BlueBus',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 12,
                letterSpacing: 0.6,
              ),
            ),
          ),
          const SizedBox(height: 18),
          const Text(
            'WELCOME',
            style: TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Pesan tiket bus antar-kota lebih mudah dan kelola jadwal armada dalam satu aplikasi.',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 13,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 24),
          ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: Container(
              width: double.infinity,
              height: isDesktop ? 190 : 140,
              color: Colors.white.withValues(alpha: 0.12),
              child: Image.asset(
                'assets/images/logo.jpg',
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const Center(
                  child: Icon(
                    Icons.directions_bus_filled,
                    size: 72,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFormPanel({required bool isDesktop}) {
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: isDesktop ? 40 : 24,
        vertical: isDesktop ? 42 : 28,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text(
              'Sign in',
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w800,
                color: _darkBlue,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Masuk menggunakan nama lengkap terdaftar.',
              style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
            ),
            const SizedBox(height: 24),
            TextFormField(
              controller: _nameController,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                labelText: 'Nama Lengkap',
                hintText: 'Masukkan nama lengkap',
                prefixIcon: const Icon(Icons.person_outline, color: _primaryBlue),
                filled: true,
                fillColor: _softInput,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
              validator: (val) => (val == null || val.trim().isEmpty)
                  ? 'Nama lengkap wajib diisi'
                  : null,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _passwordController,
              obscureText: _obscurePassword,
              onFieldSubmitted: (_) => _handleLogin(),
              decoration: InputDecoration(
                labelText: 'Password',
                prefixIcon: const Icon(Icons.lock_outline, color: _primaryBlue),
                suffixIcon: TextButton(
                  onPressed: () =>
                      setState(() => _obscurePassword = !_obscurePassword),
                  child: Text(
                    _obscurePassword ? 'SHOW' : 'HIDE',
                    style: const TextStyle(
                      color: _primaryBlue,
                      fontWeight: FontWeight.w700,
                      fontSize: 11,
                    ),
                  ),
                ),
                filled: true,
                fillColor: _softInput,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
              validator: (val) =>
                  (val == null || val.isEmpty) ? 'Password wajib diisi' : null,
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                SizedBox(
                  height: 24,
                  width: 24,
                  child: Checkbox(
                    value: _rememberMe,
                    activeColor: _primaryBlue,
                    onChanged: (v) => setState(() => _rememberMe = v ?? false),
                  ),
                ),
                const SizedBox(width: 8),
                const Text(
                  'Remember me',
                  style: TextStyle(fontSize: 12, color: Color(0xFF475569)),
                ),
                const Spacer(),
                TextButton(
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content:
                            Text('Hubungi admin BlueBus untuk reset password.'),
                      ),
                    );
                  },
                  child: const Text(
                    'Forgot Password?',
                    style: TextStyle(fontSize: 12, color: _primaryBlue),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            ElevatedButton(
              onPressed: _isLoading ? null : _handleLogin,
              style: ElevatedButton.styleFrom(
                backgroundColor: _primaryBlue,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: _isLoading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: Colors.white,
                      ),
                    )
                  : const Text(
                      'Sign in',
                      style:
                          TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                    ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text(
                  "Don't have an account? ",
                  style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
                ),
                GestureDetector(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const RegisterScreen()),
                    );
                  },
                  child: const Text(
                    'Sign up',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: _primaryBlue,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/images/terminal.jpg',
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) =>
                Container(color: const Color(0xFF0E295A)),
          ),
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  const Color(0xFF0A1D42).withValues(alpha: 0.72),
                  const Color(0xFF154CB0).withValues(alpha: 0.52),
                ],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
          ),
          Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final isDesktop = constraints.maxWidth >= 760;

                  return ClipRRect(
                    borderRadius: BorderRadius.circular(24),
                    child: Container(
                      width: isDesktop ? 860 : 440,
                      color: Colors.white,
                      child: isDesktop
                          ? IntrinsicHeight(
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Expanded(
                                    flex: 10,
                                    child: _buildBrandPanel(isDesktop: true),
                                  ),
                                  Expanded(
                                    flex: 11,
                                    child: _buildFormPanel(isDesktop: true),
                                  ),
                                ],
                              ),
                            )
                          : Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _buildBrandPanel(isDesktop: false),
                                _buildFormPanel(isDesktop: false),
                              ],
                            ),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}