import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({required this.state, super.key});

  final AppState state;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _obscurePassword = true;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _updateCredentials();
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _updateCredentials() {
    if (widget.state.hasBackend) {
      _email.clear();
      _password.clear();
      return;
    }
    _email.text = widget.state.role == UserRole.owner
        ? 'owner@klikmeja.id'
        : 'dimas@klikmeja.id';
    _password.text = 'klikmeja123';
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final heroHeight = (size.height * .36).clamp(210.0, 300.0);
    return Scaffold(
      backgroundColor: Colors.white,
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            children: [
              SizedBox(
                height: heroHeight,
                width: double.infinity,
                child: const Stack(
                  fit: StackFit.expand,
                  children: [
                    Image(
                      image: AssetImage('assets/images/restaurant-hero.jpg'),
                      fit: BoxFit.cover,
                      alignment: Alignment.center,
                    ),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Color(0x00000000),
                            Color(0x18FFFFFF),
                            Color(0xFFFFFFFF),
                          ],
                          stops: [0.45, 0.76, 1],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Transform.translate(
                offset: const Offset(0, -10),
                child: Column(
                  children: [
                    Text(
                      'KlikMeja',
                      style: GoogleFonts.lilitaOne(
                        fontSize: 44,
                        height: 1.02,
                        color: KmColors.ink,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Kelola resto, lebih gampang',
                      style: TextStyle(
                        color: KmColors.orange,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              if (widget.state.startupError != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 4, 24, 8),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFBEAEA),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      children: [
                        Text(
                          widget.state.startupError!,
                          style: const TextStyle(
                            color: KmColors.red,
                            fontSize: 12,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        if (widget.state.hasBackend)
                          TextButton(
                            onPressed: widget.state.signOut,
                            child: const Text('Keluar dari akun ini'),
                          ),
                      ],
                    ),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (!widget.state.hasBackend) ...[
                      _roleSelector(),
                      const SizedBox(height: 16),
                    ],
                    TextFormField(
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        prefixIcon: Icon(Icons.mail_outline_rounded, size: 19),
                        hintText: 'Email',
                      ),
                      validator: (value) {
                        final email = value?.trim() ?? '';
                        if (!email.contains('@') || !email.contains('.')) {
                          return 'Masukkan alamat email yang valid';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _password,
                      obscureText: _obscurePassword,
                      textInputAction: TextInputAction.done,
                      onFieldSubmitted: (_) => _submit(),
                      decoration: InputDecoration(
                        prefixIcon: const Icon(Icons.lock_outline_rounded, size: 19),
                        hintText: 'Kata sandi',
                        suffixIcon: IconButton(
                          onPressed: () => setState(
                            () => _obscurePassword = !_obscurePassword,
                          ),
                          icon: Icon(
                            _obscurePassword
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                            size: 19,
                          ),
                        ),
                      ),
                      validator: (value) => (value?.length ?? 0) < 6
                          ? 'Kata sandi minimal 6 karakter'
                          : null,
                    ),
                    const SizedBox(height: 6),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: _showForgotPasswordDialog,
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 4,
                          ),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: const Text(
                          'Lupa kata sandi?',
                          style: TextStyle(
                            color: KmColors.orangeDark,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    KmPrimaryButton(
                      label: _busy ? 'Memproses...' : 'Masuk',
                      onPressed: _busy ? null : _submit,
                      height: 52,
                    ),
                    if (!widget.state.hasBackend) ...[
                      const SizedBox(height: 14),
                      Text(
                        'Mode demo · ${widget.state.role == UserRole.owner ? 'owner@klikmeja.id' : 'dimas@klikmeja.id'}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: KmColors.muted,
                          fontSize: 11.5,
                        ),
                      ),
                    ] else ...[
                      const SizedBox(height: 18),
                      Row(
                        children: [
                          const Expanded(child: Divider(color: KmColors.line)),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            child: Text(
                              'atau',
                              style: TextStyle(
                                color: KmColors.muted,
                                fontSize: 11.5,
                              ),
                            ),
                          ),
                          const Expanded(child: Divider(color: KmColors.line)),
                        ],
                      ),
                      const SizedBox(height: 14),
                      SizedBox(
                        height: 48,
                        child: OutlinedButton(
                          onPressed: () =>
                              widget.state.navigate(AppScreen.ownerSignUp),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: KmColors.ink,
                            side: const BorderSide(color: KmColors.line),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(
                                KmRadii.control,
                              ),
                            ),
                          ),
                          child: const Text(
                            'Daftarkan restoran baru',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        'Karyawan? Gunakan akun yang didaftarkan oleh Owner restoranmu.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: KmColors.muted,
                          fontSize: 11.5,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showForgotPasswordDialog() async {
    final email = await showKmTextInputDialog(
      context,
      title: 'Reset kata sandi',
      description:
          'Masukkan email akunmu. Kami akan mengirimkan tautan untuk mengatur ulang kata sandi.',
      initialValue: _email.text.trim(),
      hintText: 'Email',
      prefixIcon: Icons.mail_outline_rounded,
      keyboardType: TextInputType.emailAddress,
      confirmLabel: 'Kirim tautan',
    );
    if (email == null || email.isEmpty) return;
    try {
      await widget.state.resetPassword(email);
      if (mounted) {
        showKmMessage(
          context,
          'Tautan reset kata sandi dikirim ke $email. Cek inbox/spam.',
        );
      }
    } on AuthException catch (error) {
      if (mounted) showKmMessage(context, error.message);
    } catch (error) {
      if (mounted) {
        showKmMessage(
          context,
          error.toString().replaceFirst('Bad state: ', ''),
        );
      }
    }
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _busy = true);
    try {
      await widget.state.signIn(email: _email.text, password: _password.text);
    } on AuthException catch (error) {
      if (mounted) showKmMessage(context, error.message);
    } on PostgrestException catch (error) {
      if (mounted) {
        showKmMessage(context, 'Gagal memuat restoran: ${error.message}');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _roleSelector() => Container(
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(
      color: KmColors.wash,
      borderRadius: BorderRadius.circular(KmRadii.control),
      border: Border.all(color: KmColors.line),
    ),
    child: Row(
      children: [
        _roleButton('Owner', UserRole.owner),
        _roleButton('Karyawan', UserRole.staff),
      ],
    ),
  );

  Widget _roleButton(String label, UserRole role) {
    final selected = widget.state.role == role;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          widget.state.chooseRole(role);
          setState(_updateCredentials);
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          constraints: const BoxConstraints(minHeight: 40),
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color: selected ? KmColors.espresso : Colors.transparent,
            borderRadius: BorderRadius.circular(KmRadii.tag),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              color: selected ? Colors.white : KmColors.ink2,
              fontSize: 12,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}
