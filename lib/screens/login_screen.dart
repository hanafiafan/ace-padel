import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../core/utils/haptics.dart';
import '../core/widgets/responsive_container.dart';
import '../core/widgets/ap_decor.dart';
import '../core/utils/ui.dart';
import '../services/api_service.dart';
import '../store.dart';
import '../core/widgets/app_kit.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool _isLoading = false;
  bool _register = false;
  bool _asOwner = false;
  bool _obscure = true;
  String? _formError;
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  /// When pushed from a guest action (requireLogin), return to the caller.
  void _done() {
    if (mounted && Navigator.canPop(context)) Navigator.pop(context);
  }

  Future<void> _submit() async {
    final name = _nameCtrl.text.trim();
    final email = _emailCtrl.text.trim();
    final pass = _passCtrl.text;
    String? err;
    if (_register && name.length < 2) {
      err = 'Nama minimal 2 karakter.';
    } else if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)) {
      err = 'Format email tidak valid.';
    } else if (pass.length < (_register ? 8 : 1)) {
      err = _register ? 'Password minimal 8 karakter.' : 'Masukkan password.';
    }
    if (err != null) {
      setState(() => _formError = err);
      return;
    }
    APHaptics.medium();
    setState(() {
      _isLoading = true;
      _formError = null;
    });
    try {
      if (_register) {
        await UserStore.instance.register(name: name, email: email, password: pass, asOwner: _asOwner);
      } else {
        await UserStore.instance.login(email, pass);
      }
      APHaptics.success();
      _done();
    } on ApiException catch (e) {
      if (mounted) setState(() => _formError = e.message);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  final GoogleSignIn _googleSignIn = GoogleSignIn(
    scopes: ['email', 'profile'],
    serverClientId:
        '198282293168-htj5sahbdq8oi1a49sm76jficu6s26fh.apps.googleusercontent.com',
  );

  Future<void> _handleGoogleSignIn() async {
    APHaptics.medium();
    setState(() => _isLoading = true);

    try {
      final GoogleSignInAccount? account = await _googleSignIn.signIn();

      if (account != null) {
        APHaptics.success();
        final auth = await account.authentication;
        await UserStore.instance.loginWithGoogleAccount(
          name: account.displayName ?? account.email.split('@').first,
          email: account.email,
          photoUrl: account.photoUrl,
          googleId: account.id,
          idToken: auth.idToken,
        );

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Selamat datang, ${account.displayName ?? account.email}!'),
              backgroundColor: AP.blueDark,
              behavior: SnackBarBehavior.floating,
            ),
          );
          _done();
        }
      }
    } on ApiException catch (e) {
      if (mounted) showError(context, e);
    } catch (error) {
      debugPrint('Google Sign-In Exception: $error');
      if (mounted) {
        // Petunjuk konfigurasi hanya untuk developer, bukan pengguna rilis.
        if (kDebugMode) {
          _showGoogleConfigModal(error.toString());
        } else {
          setState(() => _formError = 'Login Google belum berhasil. Masuk dengan email dan kata sandi.');
        }
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _showGoogleConfigModal(String errorDetails) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => APSheet(title: 'Konfigurasi Google OAuth', children: [
        const Text('Agar Google Sign-In aktif di HP fisik / rilis:', style: APText.title),
        const SizedBox(height: 8),
        const APCard(
          color: APColors.cloud,
          child: Text(
            '1. Daftarkan SHA-1 debug ini ke Firebase / Google Cloud Console:\n'
            '   SHA-1: B9:68:02:8D:C9:3E:C5:15:40:26:C7:DF:A2:E9:AC:0B:7C:62:CF:E1\n'
            '2. Package Name: dev.hellens.ace_padel\n'
            '3. Unduh google-services.json ke folder android/app/',
            style: TextStyle(fontFamily: 'monospace', fontSize: 11, height: 1.5),
          ),
        ),
        const SizedBox(height: 12),
        const Text('Atau masuk dengan email & password di halaman login.', style: APText.muted),
        if (kDebugMode) ...[
          const SizedBox(height: 16),
          AppButton(
            label: 'Akun Google Tester (dev)',
            icon: LucideIcons.circleCheck,
            onPressed: () async {
              Navigator.pop(ctx);
              try {
                // Works only on dev servers started with ALLOW_UNVERIFIED_GOOGLE=1.
                await UserStore.instance.loginWithGoogleAccount(
                  name: 'Google Tester',
                  email: 'google.tester@acepadel.id',
                  googleId: 'dev-google-tester',
                );
                _done();
              } on ApiException catch (e) {
                if (mounted) showError(context, e);
              }
            },
          ),
        ],
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ResponsiveContainer(
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Scaffold(
          body: Column(children: [
            const _LoginHeader(),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
                children: [
                  Text(_register ? 'Buat Akun Baru' : 'Selamat Datang', textAlign: TextAlign.center, style: APText.pageTitle),
                  const SizedBox(height: 4),
                  Text(
                    _register
                        ? 'Daftar untuk memesan lapangan, ikut mabar, dan masuk leaderboard.'
                        : 'Masuk untuk memesan lapangan, ikut mabar, dan pantau peringkat Anda.',
                    textAlign: TextAlign.center,
                    style: APText.muted.copyWith(fontSize: 14),
                  ),
                  const SizedBox(height: 20),
                  AutofillGroup(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      if (_register) ...[
                        _field(_nameCtrl, 'Nama lengkap', LucideIcons.userRound, autofill: AutofillHints.name),
                        const SizedBox(height: 12),
                      ],
                      _field(_emailCtrl, 'Email', LucideIcons.mail,
                          type: TextInputType.emailAddress, autofill: AutofillHints.email),
                      const SizedBox(height: 12),
                      _field(_passCtrl, _register ? 'Password (min. 8 karakter)' : 'Password', LucideIcons.lock,
                          obscure: _obscure,
                          autofill: _register ? AutofillHints.newPassword : AutofillHints.password,
                          suffix: IconButton(
                            tooltip: _obscure ? 'Tampilkan password' : 'Sembunyikan password',
                            icon: Icon(_obscure ? LucideIcons.eye : LucideIcons.eyeOff, size: 18, color: APColors.slate),
                            onPressed: () => setState(() => _obscure = !_obscure),
                          ),
                          onSubmit: (_) => _submit()),
                      if (_register)
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Saya pemilik lapangan (mitra)', style: APText.muted),
                          value: _asOwner,
                          onChanged: (v) => setState(() => _asOwner = v),
                        ),
                      if (_formError != null) ...[
                        const SizedBox(height: 10),
                        Row(children: [
                          const Icon(LucideIcons.circleAlert, size: 16, color: APColors.danger),
                          const SizedBox(width: 6),
                          Expanded(child: Text(_formError!, style: APText.muted.copyWith(color: APColors.danger))),
                        ]),
                      ],
                      const SizedBox(height: 16),
                      AppButton(label: _register ? 'Daftar' : 'Masuk', isLoading: _isLoading, onPressed: _submit),
                    ]),
                  ),
                  TextButton(
                    onPressed: () => setState(() {
                      _register = !_register;
                      _formError = null;
                    }),
                    child: Text(_register ? 'Sudah punya akun? Masuk' : 'Belum punya akun? Daftar'),
                  ),
                  const Row(children: [
                    Expanded(child: Divider()),
                    Padding(padding: EdgeInsets.symmetric(horizontal: 10), child: Text('atau', style: APText.muted)),
                    Expanded(child: Divider()),
                  ]),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 52,
                    child: OutlinedButton.icon(
                      onPressed: _isLoading ? null : _handleGoogleSignIn,
                      style: OutlinedButton.styleFrom(backgroundColor: APColors.surface, foregroundColor: APColors.ink),
                      icon: Image.asset('assets/images/google_g.png', width: 20, height: 20),
                      label: const Text('Masuk dengan Google'),
                    ),
                  ),
                  if (!Navigator.canPop(context))
                    TextButton(
                      onPressed: () {
                        APHaptics.light();
                        UserStore.instance.enterGuest();
                      },
                      style: TextButton.styleFrom(foregroundColor: APColors.slate),
                      child: const Text('Lihat-lihat dulu sebagai Tamu'),
                    ),
                  // Panduan setup untuk pengembang: tidak ditampilkan di build release.
                  if (kDebugMode)
                    TextButton.icon(
                      onPressed: () => _showGoogleConfigModal(''),
                      style: TextButton.styleFrom(foregroundColor: APColors.slate),
                      icon: const Icon(LucideIcons.circleHelp, size: 14),
                      label: const Text('Panduan Google Console', style: TextStyle(fontSize: 12)),
                    ),
                  const SafeArea(top: false, child: Text('by hellens.dev', textAlign: TextAlign.center, style: APText.muted)),
                ],
              ),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _field(TextEditingController c, String hint, IconData icon,
      {TextInputType? type, bool obscure = false, Widget? suffix, String? autofill, ValueChanged<String>? onSubmit}) {
    return TextField(
      controller: c,
      keyboardType: type,
      obscureText: obscure,
      autofillHints: autofill == null ? null : [autofill],
      onSubmitted: onSubmit,
      enabled: !_isLoading,
      decoration: InputDecoration(
        hintText: hint,
        prefixIcon: Icon(icon, color: APColors.slate, size: 20),
        suffixIcon: suffix,
      ),
    );
  }
}

/// Poster pembuka: aktor di atas biru hellens, nama aplikasi di kiri.
class _LoginHeader extends StatelessWidget {
  const _LoginHeader();

  @override
  Widget build(BuildContext context) => Stack(children: [
        const APPoster(height: 280, title: '', image: 'assets/art/aktor_sorak.webp', imageWidth: .6),
        Positioned(
          left: 24,
          bottom: 32,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const AceLogoEmblem(size: 44),
            const SizedBox(height: 12),
            Text('ACE', style: APText.display(46, color: Colors.white, height: 1)),
            Text('PADEL', style: APText.display(46, color: APColors.lime, height: 1)),
            const SizedBox(height: 8),
            Text('yuk, turun ke court', style: APText.script(20)),
          ]),
        ),
      ]);
}
