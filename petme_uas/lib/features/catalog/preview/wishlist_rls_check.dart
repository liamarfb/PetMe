import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'petme_preview_theme.dart';

/// ALAT UJI (preview saja): tes RLS favorit dengan 2 akun (T06, US07-AC1).
///
/// Langkah otomatis:
/// 1. Akun A masuk, menyimpan 1 hewan ke favorit.
/// 2. Akun B masuk, lalu mencoba MELIHAT, MENAMBAH atas nama A, dan MENGHAPUS
///    favorit A. Semuanya harus ditolak oleh RLS `wishlists_*_own`.
/// 3. Akun A masuk lagi dan memastikan favoritnya masih utuh, lalu data tes
///    dibersihkan (kalau sebelumnya hewan itu belum jadi favorit A).
///
/// Kata sandi hanya dipakai saat tes berjalan dan tidak disimpan di mana pun.
class RlsCheckResult {
  const RlsCheckResult(this.label, this.passed, [this.detail]);

  final String label;
  final bool passed;
  final String? detail;
}

Future<List<RlsCheckResult>> runWishlistRlsCheck({
  required String emailA,
  required String passwordA,
  required String emailB,
  required String passwordB,
}) async {
  final db = Supabase.instance.client;
  final results = <RlsCheckResult>[];
  void add(String label, bool passed, [String? detail]) =>
      results.add(RlsCheckResult(label, passed, detail));

  try {
    // 1. Akun A menyimpan favorit.
    await db.auth.signOut();
    final a = await db.auth.signInWithPassword(email: emailA, password: passwordA);
    final userA = a.user!.id;
    add('Akun A berhasil masuk', true);

    final pets = await db.from('pets').select('id, name').eq('status', 'available').limit(1);
    if (pets.isEmpty) {
      add('Ada hewan untuk dites', false, 'Isi 16 hewan contoh dulu.');
      return results;
    }
    final petId = pets.first['id'].toString();
    final petName = pets.first['name'] as String? ?? 'hewan';

    final before =
        await db.from('wishlists').select('pet_id').eq('user_id', userA).eq('pet_id', petId);
    final hadBefore = before.isNotEmpty;
    await db
        .from('wishlists')
        .upsert({'user_id': userA, 'pet_id': petId}, onConflict: 'user_id,pet_id');
    final own =
        await db.from('wishlists').select('pet_id').eq('user_id', userA).eq('pet_id', petId);
    add('A menyimpan $petName ke favorit', own.isNotEmpty);

    // 2. Akun B mencoba mengakses favorit A.
    await db.auth.signOut();
    final b = await db.auth.signInWithPassword(email: emailB, password: passwordB);
    if (b.user!.id == userA) {
      add('Akun B berbeda dari akun A', false, 'Pakai dua akun yang berbeda.');
      return results;
    }
    add('Akun B berhasil masuk', true);

    final seen = await db.from('wishlists').select('pet_id').eq('user_id', userA);
    add(
      'B tidak bisa melihat favorit A',
      seen.isEmpty,
      seen.isEmpty ? null : 'B melihat ${seen.length} favorit milik A.',
    );

    var insertBlocked = false;
    String? insertDetail;
    try {
      await db.from('wishlists').insert({'user_id': userA, 'pet_id': petId});
      insertDetail = 'B berhasil menambah favorit atas nama A.';
    } on PostgrestException catch (error) {
      // 42501 = ditolak RLS. Kode lain berarti gagal karena alasan lain.
      insertBlocked = error.code == '42501';
      if (!insertBlocked) insertDetail = 'Ditolak, tapi bukan oleh RLS (kode ${error.code}).';
    }
    add('B tidak bisa menambah favorit atas nama A', insertBlocked, insertDetail);

    final deleted = await db
        .from('wishlists')
        .delete()
        .eq('user_id', userA)
        .eq('pet_id', petId)
        .select();
    add('B tidak bisa menghapus favorit A', deleted.isEmpty);

    // 3. Akun A memastikan favoritnya masih ada, lalu membersihkan data tes.
    await db.auth.signOut();
    await db.auth.signInWithPassword(email: emailA, password: passwordA);
    final still =
        await db.from('wishlists').select('pet_id').eq('user_id', userA).eq('pet_id', petId);
    add('Favorit A masih utuh', still.isNotEmpty);
    if (!hadBefore) {
      await db.from('wishlists').delete().eq('user_id', userA).eq('pet_id', petId);
    }
  } on AuthException catch (error) {
    add('Masuk akun', false, error.message);
  } catch (error) {
    add('Tes berhenti', false, '$error');
  } finally {
    try {
      await db.auth.signOut();
    } catch (_) {}
  }
  return results;
}

/// Membuka dialog tes. Mengembalikan `true` kalau tes sudah dijalankan
/// (akun sudah dikeluarkan, jadi aplikasi perlu kembali ke halaman Masuk).
Future<bool> showWishlistRlsCheck(BuildContext context) async {
  final ran = await showDialog<bool>(
    context: context,
    builder: (_) => const _RlsCheckDialog(),
  );
  return ran ?? false;
}

class _RlsCheckDialog extends StatefulWidget {
  const _RlsCheckDialog();

  @override
  State<_RlsCheckDialog> createState() => _RlsCheckDialogState();
}

class _RlsCheckDialogState extends State<_RlsCheckDialog> {
  final _emailA = TextEditingController();
  final _passA = TextEditingController();
  final _emailB = TextEditingController();
  final _passB = TextEditingController();
  bool _running = false;
  List<RlsCheckResult>? _results;

  @override
  void dispose() {
    _emailA.dispose();
    _passA.dispose();
    _emailB.dispose();
    _passB.dispose();
    super.dispose();
  }

  bool get _filled => [_emailA, _passA, _emailB, _passB].every((c) => c.text.trim().isNotEmpty);

  Future<void> _run() async {
    setState(() => _running = true);
    final results = await runWishlistRlsCheck(
      emailA: _emailA.text.trim(),
      passwordA: _passA.text,
      emailB: _emailB.text.trim(),
      passwordB: _passB.text,
    );
    _passA.clear();
    _passB.clear();
    if (!mounted) return;
    setState(() {
      _running = false;
      _results = results;
    });
  }

  @override
  Widget build(BuildContext context) {
    final results = _results;
    return AlertDialog(
      title: const Text('Tes favorit 2 akun'),
      content: SizedBox(
        width: 360,
        child: SingleChildScrollView(
          child: results == null ? _form(context) : _report(context, results),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _running ? null : () => Navigator.pop(context, results != null),
          child: Text(results == null ? 'Batal' : 'Selesai'),
        ),
        if (results == null)
          FilledButton(
            onPressed: _running || !_filled ? null : _run,
            child: Text(_running ? 'Mengetes...' : 'Mulai tes'),
          ),
      ],
    );
  }

  Widget _form(BuildContext context) {
    final small = Theme.of(context).textTheme.bodySmall;
    Widget field(TextEditingController c, String label, {bool secret = false}) => Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: TextField(
            controller: c,
            obscureText: secret,
            keyboardType: secret ? TextInputType.visiblePassword : TextInputType.emailAddress,
            decoration: InputDecoration(labelText: label, isDense: true),
            onChanged: (_) => setState(() {}),
          ),
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'Pakai 2 akun yang sudah terdaftar. Akun B akan mencoba melihat, menambah, '
          'dan menghapus favorit akun A. Kata sandi tidak disimpan.',
          style: small,
        ),
        const SizedBox(height: 14),
        field(_emailA, 'Email akun A'),
        field(_passA, 'Kata sandi akun A', secret: true),
        const SizedBox(height: 6),
        field(_emailB, 'Email akun B'),
        field(_passB, 'Kata sandi akun B', secret: true),
        if (_running) const LinearProgressIndicator(),
      ],
    );
  }

  Widget _report(BuildContext context, List<RlsCheckResult> results) {
    final p = context.petme;
    final allPassed = results.isNotEmpty && results.every((r) => r.passed);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          allPassed
              ? 'Semua lolos. Favorit tiap akun aman.'
              : 'Ada yang belum lolos. Lihat tanda silang di bawah.',
          style: TextStyle(
            fontWeight: FontWeight.w700,
            color: allPassed ? p.adoption : Theme.of(context).colorScheme.error,
          ),
        ),
        const SizedBox(height: 12),
        for (final r in results)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  r.passed ? Icons.check_circle_rounded : Icons.cancel_rounded,
                  size: 20,
                  color: r.passed ? p.adoption : Theme.of(context).colorScheme.error,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(r.label),
                      if (r.detail != null)
                        Text(r.detail!, style: Theme.of(context).textTheme.bodySmall),
                    ],
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 4),
        Text(
          'Setelah tes, kamu otomatis keluar. Masuk lagi dengan akunmu.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}
