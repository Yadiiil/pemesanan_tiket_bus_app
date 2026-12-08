import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../db/database_helper.dart';
import '../../models/user_model.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _companyController = TextEditingController();
  final _addressController = TextEditingController();

  String _selectedRole = 'consumer';
  bool _obscurePassword = true;
  bool _isLoading = false;

  static const _primaryBlue = Color(0xFF1D5FD6);
  static const _darkBlue = Color(0xFF123B8A);
  static const _softInput = Color(0xFFF3F6FB);

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _companyController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  Future<void> _handleRegister() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    final phone = _phoneController.text.trim();
    final exists = await DatabaseHelper.instance.isPhoneRegistered(phone);

    if (exists) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Nomor telepon sudah terdaftar! Gunakan nomor lain.'),
          backgroundColor: Color(0xFFD32F2F),
        ),
      );
      return;
    }

    final newUser = UserModel(
      role: _selectedRole,
      name: _nameController.text.trim(),
      phone: phone,
      password: _passwordController.text,
      companyName:
          _selectedRole == 'admin' ? _companyController.text.trim() : null,
      address:
          _selectedRole == 'consumer' ? _addressController.text.trim() : null,
    );

    await DatabaseHelper.instance.registerUser(newUser);

    if (!mounted) return;
    setState(() => _isLoading = false);

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Pendaftaran berhasil! Silakan Sign in.'),
        backgroundColor: Color(0xFF2E7D32),
      ),
    );
    Navigator.pop(context);
  }

  InputDecoration _inputDecoration({
    required String label,
    required IconData icon,
    String? hint,
    Widget? suffix,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: Icon(icon, color: _primaryBlue),
      suffixIcon: suffix,
      filled: true,
      fillColor: _softInput,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
    );
  }

  Widget _buildRoleTab({
    required String role,
    required String title,
    required IconData icon,
  }) {
    final active = _selectedRole == role;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _selectedRole = role),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 8),
          decoration: BoxDecoration(
            color: active ? _primaryBlue : Colors.white,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                active ? Icons.check : icon,
                size: 16,
                color: active ? Colors.white : _darkBlue,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  title,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: active ? Colors.white : _darkBlue,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = _selectedRole == 'admin';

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
              child: Container(
                width: 540,
                padding: const EdgeInsets.all(28),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          IconButton(
                            onPressed: () => Navigator.pop(context),
                            icon: const Icon(Icons.arrow_back, color: _darkBlue),
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                          ),
                          const SizedBox(width: 10),
                          const Text(
                            'Daftar Akun Baru',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              color: _darkBlue,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Pilih peran akun sesuai kebutuhan kamu di BlueBus.',
                        style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
                      ),
                      const SizedBox(height: 18),
                      const Text(
                        'Pilih Jenis Akun',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: _darkBlue,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          border: Border.all(color: const Color(0xFFDCE5F4)),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(
                          children: [
                            _buildRoleTab(
                              role: 'consumer',
                              title: 'Konsumen',
                              icon: Icons.person,
                            ),
                            const SizedBox(width: 4),
                            _buildRoleTab(
                              role: 'admin',
                              title: 'Pemilik Perusahaan Bus',
                              icon: Icons.directions_bus,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _nameController,
                        decoration: _inputDecoration(
                          label: isAdmin ? 'Nama Pemilik' : 'Nama Lengkap',
                          icon: isAdmin
                              ? Icons.badge_outlined
                              : Icons.person_outline,
                        ),
                        validator: (val) => (val == null || val.trim().isEmpty)
                            ? 'Nama wajib diisi'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      if (isAdmin) ...[
                        TextFormField(
                          controller: _companyController,
                          decoration: _inputDecoration(
                            label: 'Nama Perusahaan Bus (PO)',
                            icon: Icons.apartment_outlined,
                            hint: 'Contoh: PO.Bus MPM',
                          ),
                          validator: (val) {
                            if (isAdmin &&
                                (val == null || val.trim().isEmpty)) {
                              return 'Nama perusahaan bus wajib diisi';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),
                      ],
                      TextFormField(
                        controller: _phoneController,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(15),
                        ],
                        decoration: _inputDecoration(
                          label: isAdmin
                              ? 'No. Telepon Perusahaan'
                              : 'No. Telepon',
                          icon: Icons.phone_outlined,
                          hint: '081234567890',
                        ),
                        validator: (val) {
                          final v = val?.trim() ?? '';
                          if (v.isEmpty) return 'Nomor telepon wajib diisi';
                          if (!RegExp(r'^[0-9]+$').hasMatch(v)) {
                            return 'Nomor telepon hanya boleh angka';
                          }
                          if (v.length < 10) {
                            return 'Nomor telepon minimal 10 digit angka';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      if (!isAdmin) ...[
                        TextFormField(
                          controller: _addressController,
                          maxLines: 2,
                          decoration: _inputDecoration(
                            label: 'Alamat Lengkap',
                            icon: Icons.location_on_outlined,
                          ),
                          validator: (val) {
                            if (!isAdmin &&
                                (val == null || val.trim().isEmpty)) {
                              return 'Alamat wajib diisi';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),
                      ],
                      TextFormField(
                        controller: _passwordController,
                        obscureText: _obscurePassword,
                        decoration: _inputDecoration(
                          label: 'Password',
                          icon: Icons.lock_outline,
                          suffix: TextButton(
                            onPressed: () => setState(
                                () => _obscurePassword = !_obscurePassword),
                            child: Text(
                              _obscurePassword ? 'SHOW' : 'HIDE',
                              style: const TextStyle(
                                color: _primaryBlue,
                                fontWeight: FontWeight.w700,
                                fontSize: 11,
                              ),
                            ),
                          ),
                        ),
                        validator: (val) => (val == null || val.length < 6)
                            ? 'Password minimal 6 karakter'
                            : null,
                      ),
                      const SizedBox(height: 22),
                      ElevatedButton(
                        onPressed: _isLoading ? null : _handleRegister,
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
                            : Text(
                                isAdmin
                                    ? 'Daftar sebagai Pemilik Bus'
                                    : 'Daftar sebagai Konsumen',
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}