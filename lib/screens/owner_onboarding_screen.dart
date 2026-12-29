import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class OwnerSignUpScreen extends StatefulWidget {
  const OwnerSignUpScreen({required this.state, super.key});

  final AppState state;

  @override
  State<OwnerSignUpScreen> createState() => _OwnerSignUpScreenState();
}

class _OwnerSignUpScreenState extends State<OwnerSignUpScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  bool _obscurePassword = true;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.white,
    appBar: AppBar(
      backgroundColor: Colors.white,
      leading: IconButton(
        onPressed: () => widget.state.navigate(AppScreen.login),
        icon: const Icon(Icons.arrow_back),
      ),
    ),
    body: SafeArea(
      child: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 10, 24, 28),
          children: [
            Text('Daftarkan restoran', style: kmTitleStyle(size: 28)),
            const SizedBox(height: 6),
            const Text(
              'Khusus pemilik restoran baru. Akun karyawan dibuatkan langsung oleh Owner.',
              style: TextStyle(color: KmColors.muted, fontSize: 12.5, height: 1.4),
            ),
            const SizedBox(height: 24),
            TextFormField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Nama lengkap'),
              validator: (value) => (value?.trim().isEmpty ?? true)
                  ? 'Nama lengkap wajib diisi'
                  : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: 'Email'),
              validator: (value) {
                final email = value?.trim() ?? '';
                return email.contains('@') && email.contains('.')
                    ? null
                    : 'Masukkan email yang valid';
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _password,
              obscureText: _obscurePassword,
              decoration: InputDecoration(
                labelText: 'Kata sandi',
                helperText: 'Minimal 8 karakter',
                suffixIcon: IconButton(
                  onPressed: () =>
                      setState(() => _obscurePassword = !_obscurePassword),
                  icon: Icon(
                    _obscurePassword
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                ),
              ),
              validator: (value) => (value?.length ?? 0) < 8
                  ? 'Kata sandi minimal 8 karakter'
                  : null,
            ),
            const SizedBox(height: 22),
            KmPrimaryButton(
              label: _busy ? 'Membuat akun...' : 'Buat akun',
              onPressed: _busy ? null : _submit,
              height: 52,
            ),
          ],
        ),
      ),
    ),
  );

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _busy = true);
    try {
      final signedIn = await widget.state.signUpOwner(
        name: _name.text,
        email: _email.text,
        password: _password.text,
      );
      if (signedIn && mounted) {
        showKmMessage(context, 'Akun berhasil dibuat.');
      }
    } on AuthException catch (error) {
      if (mounted) showKmMessage(context, error.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
}

class EmailVerificationScreen extends StatefulWidget {
  const EmailVerificationScreen({required this.state, super.key});

  final AppState state;

  @override
  State<EmailVerificationScreen> createState() =>
      _EmailVerificationScreenState();
}

class _EmailVerificationScreenState extends State<EmailVerificationScreen> {
  bool _sending = false;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.white,
    body: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.mark_email_unread_outlined,
                size: 62,
                color: KmColors.orange,
              ),
              const SizedBox(height: 20),
              Text('Verifikasi email kamu', style: kmTitleStyle(size: 26)),
              const SizedBox(height: 9),
              Text(
                'Pendaftaran diterima. Buka tautan verifikasi yang kami kirim ke ${widget.state.verificationEmail ?? 'email kamu'}, lalu masuk kembali.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: KmColors.muted, fontSize: 13),
              ),
              const SizedBox(height: 22),
              KmPrimaryButton(
                label: _sending ? 'Mengirim ulang...' : 'Kirim ulang email',
                onPressed: _sending ? null : _resend,
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => widget.state.navigate(AppScreen.login),
                child: const Text('Kembali ke halaman masuk'),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  Future<void> _resend() async {
    setState(() => _sending = true);
    try {
      await widget.state.resendSignupConfirmation();
      if (mounted) showKmMessage(context, 'Permintaan kirim ulang diterima.');
    } on AuthException catch (error) {
      if (mounted) showKmMessage(context, error.message);
    } on PostgrestException catch (error) {
      if (mounted) showKmMessage(context, error.message);
    } catch (error) {
      if (mounted) showKmMessage(context, error.toString());
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }
}

class RestaurantSetupScreen extends StatefulWidget {
  const RestaurantSetupScreen({required this.state, super.key});

  final AppState state;

  @override
  State<RestaurantSetupScreen> createState() => _RestaurantSetupScreenState();
}

class _RestaurantSetupScreenState extends State<RestaurantSetupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _address = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _address.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.white,
    body: SafeArea(
      child: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 36, 24, 28),
          children: [
            const Icon(
              Icons.storefront_outlined,
              color: KmColors.orange,
              size: 44,
            ),
            const SizedBox(height: 16),
            Text('Siapkan restoranmu', style: kmTitleStyle(size: 27)),
            const SizedBox(height: 6),
            const Text(
              'Informasi ini bisa diubah lagi dari pengaturan restoran.',
              style: TextStyle(color: KmColors.muted, fontSize: 12),
            ),
            const SizedBox(height: 22),
            TextFormField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Nama restoran'),
              validator: (value) => (value?.trim().isEmpty ?? true)
                  ? 'Nama restoran wajib diisi'
                  : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'Nomor telepon (opsional)',
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _address,
              maxLines: 3,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Alamat (opsional)',
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 22),
            KmPrimaryButton(
              label: _busy ? 'Menyimpan...' : 'Simpan dan lanjutkan',
              onPressed: _busy ? null : _submit,
              height: 52,
            ),
          ],
        ),
      ),
    ),
  );

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _busy = true);
    try {
      await widget.state.createRestaurant(
        name: _name.text,
        phone: _phone.text,
        address: _address.text,
      );
    } on PostgrestException catch (error) {
      if (mounted) showKmMessage(context, 'Gagal menyimpan: ${error.message}');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
}
