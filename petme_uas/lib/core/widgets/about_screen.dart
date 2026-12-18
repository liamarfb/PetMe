import 'package:material_ui/material_ui.dart';

class _TeamMember {
  const _TeamMember({
    required this.role,
    required this.name,
    required this.nim,
  });

  final String role;
  final String name;
  final String nim;
}

/// Halaman Tentang Aplikasi PetMe beserta identitas tim pengembang (NIM & Nama)
/// sesuai dokumen `AGENTS.md`.
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  static const String appName = 'PetMe';
  static const String appVersion = 'v0.1.0';
  static const String appDescription =
      'Platform mobile adopsi dan jual beli hewan peliharaan dengan kuesioner '
      'kelayakan adopsi, penahanan dana Rekber internal (auto-selesai 2 x 24 jam), '
      'in-app realtime chat, dan pemblokiran otomatis satwa dilindungi.';

  static const List<_TeamMember> _teamMembers = [
    _TeamMember(
      role: 'Anggota 1 (Project Lead)',
      name: 'Liam Arta Febrio',
      nim: '2415051087',
    ),
    _TeamMember(
      role: 'Anggota 2 (Catalog & Wishlist)',
      name: '[Isi Nama Anggota 2]',
      nim: '[Isi NIM Anggota 2]',
    ),
    _TeamMember(
      role: 'Anggota 3 (My Pets & Upload)',
      name: 'I Gusti Ayu Agung Gita Udiani',
      nim: '2415051010',
    ),
    _TeamMember(
      role: 'Anggota 4 (Adoption & Screening)',
      name: '[Isi Nama Anggota 4]',
      nim: '[Isi NIM Anggota 4]',
    ),
    _TeamMember(
      role: 'Anggota 5 (Chat & Rekber)',
      name: '[Isi Nama Anggota 5]',
      nim: '[Isi NIM Anggota 5]',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tentang PetMe'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Card(
              elevation: 0,
              color: colorScheme.primaryContainer.withValues(alpha: 0.5),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    CircleAvatar(
                      radius: 34,
                      backgroundColor: colorScheme.primary,
                      foregroundColor: colorScheme.onPrimary,
                      child: const Icon(Icons.pets_rounded, size: 36),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      appName,
                      style: textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Chip(
                      label: const Text('Versi $appVersion'),
                      visualDensity: VisualDensity.compact,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      appDescription,
                      textAlign: TextAlign.center,
                      style: textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Tim Pengembang',
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Card(
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  for (var i = 0; i < _teamMembers.length; i++) ...[
                    ListTile(
                      leading: CircleAvatar(
                        backgroundColor: colorScheme.secondaryContainer,
                        foregroundColor: colorScheme.onSecondaryContainer,
                        child: Text('${i + 1}'),
                      ),
                      title: Text(
                        _teamMembers[i].name,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        '${_teamMembers[i].role}\nNIM: ${_teamMembers[i].nim}',
                      ),
                      isThreeLine: true,
                    ),
                    if (i < _teamMembers.length - 1)
                      const Divider(height: 1, indent: 16, endIndent: 16),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Teknologi',
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            const Card(
              child: ListTile(
                leading: Icon(Icons.layers_outlined),
                title: Text('Flutter • Provider • Supabase'),
                subtitle: Text(
                  'Arsitektur berlapis Screen → Provider → Repository → Supabase '
                  'dengan perlindungan Row Level Security (RLS).',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
