import '../core/widgets/ap_banners.dart';
import 'package:flutter/material.dart';
import '../core/widgets/app_kit.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:intl/intl.dart';
import '../core/widgets/responsive_container.dart';
import '../core/utils/ui.dart';
import '../data.dart';
import '../services/api_service.dart';
import '../store.dart';

class CoachesScreen extends StatefulWidget {
  const CoachesScreen({super.key});

  @override
  State<CoachesScreen> createState() => _CoachesScreenState();
}

class _CoachesScreenState extends State<CoachesScreen> {
  String _selectedFilter = 'Semua';
  String _query = '';
  final _searchCtrl = TextEditingController();

  final List<String> _filters = const [
    'Semua',
    'Bandeja & Vibora',
    'Pemula & Wanita',
    'Wall Defense',
    'Taktik Double',
  ];

  void _rebuild() {
    if (mounted) setState(() {});
  }

  @override
  void initState() {
    super.initState();
    CatalogStore.instance.addListener(_rebuild);
    CatalogStore.instance.refreshCoaches();
  }

  @override
  void dispose() {
    CatalogStore.instance.removeListener(_rebuild);
    _searchCtrl.dispose();
    super.dispose();
  }

  List<Coach> get _filteredCoaches {
    return CatalogStore.instance.coaches.where((c) {
      if (_query.isNotEmpty) {
        final q = _query.toLowerCase();
        final match = c.name.toLowerCase().contains(q) ||
            c.title.toLowerCase().contains(q) ||
            c.specialties.any((s) => s.toLowerCase().contains(q));
        if (!match) return false;
      }
      if (_selectedFilter == 'Semua') return true;
      if (_selectedFilter == 'Bandeja & Vibora') {
        return c.specialties.any((s) => s.toLowerCase().contains('vibora') || s.toLowerCase().contains('bandeja'));
      }
      if (_selectedFilter == 'Pemula & Wanita') {
        return c.specialties.any((s) => s.toLowerCase().contains('pemula')) || c.title.toLowerCase().contains('women');
      }
      if (_selectedFilter == 'Wall Defense') {
        return c.specialties.any((s) => s.toLowerCase().contains('wall')) || c.bio.toLowerCase().contains('kaca');
      }
      if (_selectedFilter == 'Taktik Double') {
        return c.specialties.any((s) => s.toLowerCase().contains('double') || s.toLowerCase().contains('taktik'));
      }
      return true;
    }).toList();
  }

  void _bookCoachSession(Coach coach) {
    if (!requireLogin(context, 'memesan sesi coaching')) return;
    var venue = coach.availableVenues.first;
    final date = DateTime.now().add(const Duration(days: 1));
    var slot = '16:00';
    var focus = coach.specialties.first;

    Widget choices(List<String> items, String selected, ValueChanged<String> onPick) => Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [for (final v in items) APChip(v, selected: v == selected, onTap: () => onPick(v))],
        );
    Widget label(String text) =>
        Padding(padding: const EdgeInsets.only(top: 12, bottom: 4), child: Text(text, style: APText.title));

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setSheet) => APSheet(title: coach.name, children: [
          Text(coach.title, style: APText.muted),
          label('Lokasi venue'),
          choices(coach.availableVenues, venue, (v) => setSheet(() => venue = v)),
          label('Jam sesi (1 jam)'),
          choices(const ['09:00', '10:00', '14:00', '16:00', '18:00', '20:00'], slot, (v) => setSheet(() => slot = v)),
          label('Fokus materi'),
          choices(coach.specialties, focus, (v) => setSheet(() => focus = v)),
          const Divider(height: 28),
          APKeyValue('Biaya coaching (1 jam)', 'Rp${coach.ratePerHour}k', strong: true),
          const Text('Termasuk lapangan & bola', style: APText.muted),
          const SizedBox(height: 16),
          AppButton(
            label: 'Konfirmasi jadwal',
            onPressed: () async {
              try {
                await CoachSessionStore.book(coach: coach, venue: venue, date: date, slot: slot, focus: focus);
                if (ctx.mounted) Navigator.pop(ctx);
                if (!mounted) return;
                NotificationStore.instance.refresh();
                showInfo(this.context,
                    'Sesi coaching bersama ${coach.name} pada ${DateFormat('EEE, d MMM').format(date)} pukul $slot WIB berhasil dijadwalkan!');
              } on ApiException catch (e) {
                if (mounted) showError(this.context, e);
              }
            },
          ),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final list = _filteredCoaches;
    return Scaffold(
      appBar: AppBar(titleSpacing: 0, title: const Text('Pelatih & Coaching Padel')),
      body: ResponsiveContainer(
        child: ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 4, 20, 8),
              child: APPoster(
                height: 160,
                title: 'Latihan bareng',
                accent: 'pelatih',
                script: 'smash lebih rapi',
                image: 'assets/art/aktor_bingung.webp',
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
              child: TextField(
                controller: _searchCtrl,
                onChanged: (v) => setState(() => _query = v),
                decoration: InputDecoration(
                  hintText: 'Cari nama pelatih atau spesialisasi...',
                  prefixIcon: const Icon(LucideIcons.search, size: 20),
                  suffixIcon: _query.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Hapus pencarian',
                          icon: const Icon(LucideIcons.x, size: 18),
                          onPressed: () => setState(() {
                            _searchCtrl.clear();
                            _query = '';
                          }),
                        ),
                ),
              ),
            ),
            APChipRow(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              children: [
                for (final f in _filters)
                  APChip(f, selected: _selectedFilter == f, onTap: () => setState(() => _selectedFilter = f)),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text('${list.length} pelatih tersedia', style: APText.muted),
                const SizedBox(height: 10),
                if (list.isEmpty)
                  const AppEmptyState(
                      icon: LucideIcons.search,
                      title: 'Tidak ada pelatih yang cocok',
                      message: 'Coba gunakan kata kunci atau filter lain.')
                else
                  for (final c in list) _CoachCard(coach: c, onBook: () => _bookCoachSession(c)),
              ]),
            ),
          ],
        ),
      ),
    );
  }
}

class _CoachCard extends StatelessWidget {
  final Coach coach;
  final VoidCallback onBook;

  const _CoachCard({required this.coach, required this.onBook});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: APCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            CircleAvatar(
              radius: 28,
              backgroundColor: APColors.blueSurface,
              backgroundImage: coach.image.isNotEmpty ? apImageProvider(coach.image) : null,
              child: coach.image.isEmpty
                  ? Text(coach.name.split(' ').map((e) => e[0]).take(2).join(), style: APText.title)
                  : null,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(coach.name, style: APText.section),
                Text(coach.title, style: APText.muted),
                Row(children: [
                  const Icon(LucideIcons.star, color: APColors.star, size: 14),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text('${coach.rating} (${coach.reviewsCount}) • ${coach.experience}',
                        style: APText.muted, maxLines: 1, overflow: TextOverflow.ellipsis),
                  ),
                ]),
              ]),
            ),
          ]),
          const SizedBox(height: 10),
          Text(coach.bio, style: APText.body.copyWith(fontSize: 13)),
          const SizedBox(height: 10),
          Wrap(spacing: 6, runSpacing: 6, children: [for (final s in coach.specialties) APTag(s)]),
          const Divider(height: 24),
          APKeyValue('Tarif per jam', 'Rp${coach.ratePerHour}k', strong: true),
          const SizedBox(height: 8),
          AppButton(label: 'Book Sesi', variant: AppButtonVariant.outline, onPressed: onBook),
        ]),
      ),
    );
  }
}
