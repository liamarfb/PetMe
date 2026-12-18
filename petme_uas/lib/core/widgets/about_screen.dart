import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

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
      role: 'Anggota 1 • Project Lead',
      name: 'Liam Arta Febrio',
      nim: '2415051087',
    ),
    _TeamMember(
      role: 'Anggota 2 • Catalog & Wishlist',
      name: '[Isi Nama Anggota 2]',
      nim: '[Isi NIM Anggota 2]',
    ),
    _TeamMember(
      role: 'Anggota 3 • My Pets & Upload',
      name: 'I Gusti Ayu Agung Gita Udiani',
      nim: '2415051010',
    ),
    _TeamMember(
      role: 'Anggota 4 • Adoption & Screening',
      name: '[Isi Nama Anggota 4]',
      nim: '[Isi NIM Anggota 4]',
    ),
    _TeamMember(
      role: 'Anggota 5 • Chat & Rekber',
      name: '[Isi Nama Anggota 5]',
      nim: '[Isi NIM Anggota 5]',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final petMeColors = context.petMeColors;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tentang PetMe'),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        ExcludeSemantics(
                          child: Container(
                            width: 72,
                            height: 72,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  colorScheme.primary,
                                  petMeColors.brandAccent,
                                ],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(22),
                            ),
                            child: Icon(
                              Icons.pets_rounded,
                              size: 38,
                              color: colorScheme.onPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          appName,
                          style: textTheme.headlineMedium,
                        ),
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: colorScheme.primaryContainer,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            'Versi $appVersion',
                            style: textTheme.labelMedium?.copyWith(
                              color: colorScheme.onPrimaryContainer,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          appDescription,
                          textAlign: TextAlign.center,
                          style: textTheme.bodyMedium?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Wrap(
                          alignment: WrapAlignment.center,
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            _FeaturePill(
                              label: 'Screening Adopsi',
                              backgroundColor: petMeColors.adoptionBadgeBg,
                              foregroundColor: petMeColors.adoptionBadgeFg,
                            ),
                            _FeaturePill(
                              label: 'Rekber 2 x 24 Jam',
                              backgroundColor: petMeColors.trustBadgeBg,
                              foregroundColor: petMeColors.trustBadgeFg,
                            ),
                            _FeaturePill(
                              label: 'Anti Satwa Dilindungi',
                              backgroundColor: petMeColors.saleBadgeBg,
                              foregroundColor: petMeColors.saleBadgeFg,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'Tim Pengembang',
                  style: textTheme.titleMedium,
                ),
                const SizedBox(height: 10),
                Card(
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    children: [
                      for (var i = 0; i < _teamMembers.length; i++) ...[
                        ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 8,
                          ),
                          leading: CircleAvatar(
                            backgroundColor: colorScheme.primaryContainer,
                            foregroundColor: colorScheme.onPrimaryContainer,
                            child: Text(
                              '${i + 1}',
                              style:
                                  const TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ),
                          title: Text(
                            _teamMembers[i].name,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _teamMembers[i].role,
                                  style: textTheme.bodySmall,
                                ),
                                const SizedBox(height: 4),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: petMeColors.adoptionBadgeBg,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    'NIM: ${_teamMembers[i].nim}',
                                    style: textTheme.labelSmall?.copyWith(
                                      color: petMeColors.adoptionBadgeFg,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        if (i < _teamMembers.length - 1)
                          const Divider(indent: 18, endIndent: 18),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'Arsitektur & Teknologi',
                  style: textTheme.titleMedium,
                ),
                const SizedBox(height: 10),
                Card(
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 8,
                    ),
                    leading: Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: petMeColors.trustBadgeBg,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.layers_outlined,
                        color: petMeColors.trustBadgeFg,
                      ),
                    ),
                    title: const Text(
                      'Flutter • Provider • Supabase',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: const Padding(
                      padding: EdgeInsets.only(top: 4),
                      child: Text(
                        'Pola Screen → Provider → Repository → Supabase dengan perlindungan Row Level Security (RLS).',
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FeaturePill extends StatelessWidget {
  const _FeaturePill({
    required this.label,
    required this.backgroundColor,
    required this.foregroundColor,
  });

  final String label;
  final Color backgroundColor;
  final Color foregroundColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: foregroundColor,
              fontWeight: FontWeight.w700,
            ),
      ),
    );
  }
}
