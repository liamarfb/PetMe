import 'package:material_ui/material_ui.dart';

import '../widgets/petme_logo.dart';
import '../widgets/warm_background.dart';
import 'petme_preview_theme.dart';

/// Halaman masuk TIRUAN, khusus preview katalog.
///
/// Login asli dibuat Anggota 1 (`lib/features/auth/presentation/screens/login_screen.dart`)
/// dan memakai Supabase Auth. Di preview tidak ada Supabase, jadi halaman ini
/// hanya mensimulasikan alurnya: Masuk -> Beranda, Keluar -> kembali ke sini,
/// atau "Lihat-lihat dulu" sebagai Guest (PRD: Guest boleh melihat katalog).
class PreviewLoginScreen extends StatefulWidget {
  const PreviewLoginScreen({
    super.key,
    required this.onLogin,
    required this.onGuest,
    this.onRegister,
    this.usesSupabase = false,
  });

  /// Daftar akun baru (nama, email, kata sandi). Mengembalikan pesan untuk
  /// pengguna: error, atau info "cek email" kalau Supabase minta konfirmasi.
  /// `null` = berhasil dan langsung masuk.
  final Future<String?> Function(String name, String email, String password)? onRegister;

  /// Coba masuk. Mengembalikan pesan error, atau `null` kalau berhasil.
  final Future<String?> Function(String email, String password) onLogin;
  final VoidCallback onGuest;

  /// `true` = masuk dengan akun Supabase sungguhan (akun dari halaman Daftar Anggota 1).
  final bool usesSupabase;

  @override
  State<PreviewLoginScreen> createState() => _PreviewLoginScreenState();
}

class _PreviewLoginScreenState extends State<PreviewLoginScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _email = TextEditingController(
    text: widget.usesSupabase ? '' : 'very@student.undiksha.ac.id',
  );
  final _password = TextEditingController();
  final _name = TextEditingController();
  bool _hidden = true;
  bool _registering = false;
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _name.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_loading || !_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _loading = true;
      _error = null;
    });
    final error = _registering && widget.onRegister != null
        ? await widget.onRegister!(_name.text.trim(), _email.text.trim(), _password.text)
        : await widget.onLogin(_email.text.trim(), _password.text);
    if (!mounted) return;
    setState(() {
      _loading = false;
      _error = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = context.petme;
    return Scaffold(
      body: WarmBackground(
        paws: listPaws,
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Align(alignment: Alignment.centerLeft, child: PetMeLogo()),
                    const SizedBox(height: 28),
                    Text(
                      _registering ? 'Buat akun baru' : 'Masuk ke akunmu',
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Simpan favorit, chat pemilik, dan ajukan adopsi.',
                      style: TextStyle(fontSize: 14, color: p.inkMuted),
                    ),
                    const SizedBox(height: 24),
                    if (_registering) ...[
                      TextFormField(
                        controller: _name,
                        textInputAction: TextInputAction.next,
                        textCapitalization: TextCapitalization.words,
                        decoration: const InputDecoration(
                          labelText: 'Nama lengkap',
                          prefixIcon: Icon(Icons.person_outline_rounded),
                        ),
                        validator: (value) =>
                            (value ?? '').trim().length >= 2 ? null : 'Isi nama lengkapmu',
                      ),
                      const SizedBox(height: 12),
                    ],
                    TextFormField(
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Email',
                        prefixIcon: Icon(Icons.mail_outline_rounded),
                      ),
                      validator: (value) =>
                          (value ?? '').contains('@') ? null : 'Masukkan email yang benar',
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _password,
                      obscureText: _hidden,
                      textInputAction: TextInputAction.done,
                      onFieldSubmitted: (_) => _submit(),
                      decoration: InputDecoration(
                        labelText: 'Kata sandi',
                        helperText: widget.usesSupabase
                            ? 'Pakai akun yang sudah didaftarkan di aplikasi'
                            : 'Preview: isi apa saja, minimal 6 karakter',
                        prefixIcon: const Icon(Icons.lock_outline_rounded),
                        suffixIcon: IconButton(
                          tooltip: _hidden ? 'Tampilkan kata sandi' : 'Sembunyikan kata sandi',
                          onPressed: () => setState(() => _hidden = !_hidden),
                          icon: Icon(_hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                        ),
                      ),
                      validator: (value) =>
                          (value ?? '').length >= 6 ? null : 'Kata sandi minimal 6 karakter',
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        _error!,
                        style: TextStyle(color: Theme.of(context).colorScheme.error, fontSize: 13),
                      ),
                    ],
                    const SizedBox(height: 20),
                    FilledButton(
                      onPressed: _loading ? null : _submit,
                      child: _loading
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                            )
                          : Text(_registering ? 'Daftar' : 'Masuk'),
                    ),
                    if (widget.onRegister != null)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            _registering ? 'Sudah punya akun?' : 'Belum punya akun?',
                            style: TextStyle(fontSize: 13, color: p.inkMuted),
                          ),
                          TextButton(
                            onPressed: () => setState(() {
                              _registering = !_registering;
                              _error = null;
                            }),
                            child: Text(_registering ? 'Masuk' : 'Daftar'),
                          ),
                        ],
                      ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: widget.onGuest,
                      child: const Text('Lihat-lihat dulu tanpa akun'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
