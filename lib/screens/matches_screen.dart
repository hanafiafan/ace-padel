import 'package:flutter/material.dart';
import '../core/widgets/app_kit.dart';
import '../core/widgets/ugc_menu.dart';
import '../core/widgets/ap_banners.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../core/utils/haptics.dart';
import '../core/widgets/responsive_container.dart';
import '../data.dart';
import '../core/utils/ui.dart';
import '../services/api_service.dart';
import '../store.dart';
import 'booking_screen.dart';

class MatchesScreen extends StatefulWidget {
  const MatchesScreen({super.key});

  @override
  State<MatchesScreen> createState() => _MatchesScreenState();
}

class _MatchesScreenState extends State<MatchesScreen> {
  String _selectedFilter = 'Semua';

  @override
  void initState() {
    super.initState();
    MatchStore.instance.refresh();
  }

  void _showCreateMatchDialog(BuildContext context) {
    if (!requireLogin(context, 'membuat match mabar')) return;
    if (courts.isEmpty) return;
    final titleCtrl = TextEditingController(text: 'Mabar Padel Doubles');
    var court = courts.first;
    var level = 'Semua Level (Casual)';
    const time = '19:00 – 21:00 (2 jam)';
    const levels = ['Semua Level (Casual)', 'Pemula (Beginner)', 'Menengah (Intermediate)', 'Mahir (Advanced / Pro)'];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => APSheet(title: 'Buat match mabar baru', children: [
          TextField(
            controller: titleCtrl,
            decoration: const InputDecoration(labelText: 'Judul Match Mabar', hintText: 'Contoh: Mabar Santai Weekend'),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<Court>(
            initialValue: court,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Pilih Lapangan'),
            items: [
              for (final c in courts)
                DropdownMenuItem(value: c, child: Text('${c.name} (${c.area})', overflow: TextOverflow.ellipsis)),
            ],
            onChanged: (v) => setSheet(() => court = v ?? court),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: level,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Target Level Pemain'),
            items: [for (final l in levels) DropdownMenuItem(value: l, child: Text(l))],
            onChanged: (v) => setSheet(() => level = v ?? level),
          ),
          const SizedBox(height: 10),
          const Text('Jadwal: besok, $time', style: APText.muted),
          const SizedBox(height: 16),
          AppButton(
            label: 'Publikasikan match',
            onPressed: () async {
              try {
                await MatchStore.instance.create(
                  court: court,
                  dateString: 'Besok',
                  time: time,
                  title: titleCtrl.text.trim().isEmpty ? 'Mabar Padel' : titleCtrl.text.trim(),
                  skillLevel: level,
                  maxPlayers: 4,
                  pricePerPlayer: (court.pricePerHour / 2).round(),
                );
                if (ctx.mounted) Navigator.pop(ctx);
                if (context.mounted) {
                  showInfo(context, 'Match mabar di ${court.name} berhasil dibuat! Menunggu pemain lain bergabung.');
                }
              } on ApiException catch (e) {
                if (context.mounted) showError(context, e);
              }
            },
          ),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(titleSpacing: 0, title: const Text('Mabar & Cari Lawan')),
      bottomNavigationBar: APBottomBar(
        child: AppButton(label: 'Buat Mabar', icon: LucideIcons.plus, onPressed: () => _showCreateMatchDialog(context)),
      ),
      body: ResponsiveContainer(
        child: AnimatedBuilder(
          animation: MatchStore.instance,
          builder: (context, _) {
            final list = MatchStore.instance.matches
                .where((m) =>
                    _selectedFilter == 'Semua' || m.skillLevel.toLowerCase().contains(_selectedFilter.toLowerCase()))
                .toList();
            return RefreshIndicator(
              onRefresh: MatchStore.instance.refresh,
              child: ListView(
                padding: const EdgeInsets.only(bottom: 24),
                children: [
                  const Padding(
                    padding: EdgeInsets.fromLTRB(20, 4, 20, 12),
                    child: APPoster(
                      height: 150,
                      pop: 24,
                      title: 'Cari lawan,',
                      accent: 'main bareng',
                      image: 'assets/art/aktor_tos.webp',
                      imageWidth: .5,
                    ),
                  ),
                  APChipRow(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    children: [
                      for (final l in const ['Semua', 'Pemula', 'Menengah', 'Mahir'])
                        APChip(l == 'Semua' ? 'Semua Level' : l,
                            selected: _selectedFilter == l, onTap: () => setState(() => _selectedFilter = l)),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      Text('${list.length} match aktif', style: APText.muted),
                      const SizedBox(height: 10),
                      if (list.isEmpty)
                        AppEmptyState(
                            icon: LucideIcons.users,
                            title: 'Tidak ada match level "$_selectedFilter"',
                            message: 'Coba pilih level lain atau buat match mabar baru!')
                      else
                        for (final m in list) _MatchCard(match: m),
                    ]),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _MatchCard extends StatelessWidget {
  final OpenMatch match;

  const _MatchCard({required this.match});

  Future<void> _toggle(BuildContext context) async {
    final joining = !match.isJoined;
    if (joining && !requireLogin(context, 'bergabung ke match')) return;
    joining ? APHaptics.success() : APHaptics.light();
    try {
      final ok = await MatchStore.instance.toggleJoin(match.id);
      if (!context.mounted) return;
      if (!joining) {
        showInfo(context, 'Anda keluar dari slot match ini.');
      } else if (ok) {
        showInfo(context, 'Berhasil bergabung dengan match ${match.title}! Sampai jumpa di lapangan.');
      }
    } on ApiException catch (e) {
      if (context.mounted) showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = match.court;
    final isFull = match.currentPlayers >= match.maxPlayers;
    final joined = match.isJoined;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: APCard(
        selected: joined,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(APRadius.control),
              child: apImg(c.image,
                  fallbackUrl: c.imageUrl,
                  width: 56,
                  height: 56,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => const SizedBox(width: 56, height: 56)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(match.title, style: APText.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                Text('${c.name} • ${c.venue}', style: APText.muted, maxLines: 1, overflow: TextOverflow.ellipsis),
                Text('Host: ${match.hostName}', style: APText.muted, maxLines: 1, overflow: TextOverflow.ellipsis),
              ]),
            ),
            IconButton(
              tooltip: 'Detail lapangan',
              icon: const Icon(LucideIcons.chevronRight),
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => BookingScreen(court: c))),
            ),
            UgcMenu(userId: match.hostId, userName: match.hostName),
          ]),
          const SizedBox(height: 10),
          Wrap(spacing: 6, runSpacing: 6, children: [
            APTag(match.skillLevel),
            APTag(match.dateString, icon: LucideIcons.calendar),
            APTag(match.time, icon: LucideIcons.clock),
          ]),
          const SizedBox(height: 12),
          Row(children: [
            for (var i = 0; i < match.maxPlayers; i++)
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: CircleAvatar(
                  radius: 14,
                  backgroundColor: i < match.currentPlayers ? APColors.blue : APColors.cloud,
                  child: Icon(i < match.currentPlayers ? LucideIcons.userRound : LucideIcons.plus,
                      size: 14, color: i < match.currentPlayers ? Colors.white : APColors.slate),
                ),
              ),
            const Spacer(),
            Text(isFull ? 'Slot penuh' : '${match.maxPlayers - match.currentPlayers} slot tersisa', style: APText.muted),
          ]),
          const Divider(height: 24),
          APKeyValue('Biaya per pemain', 'Rp${match.pricePerPlayer}k', strong: true),
          const SizedBox(height: 8),
          AppButton(
            label: joined ? 'Sudah join' : (isFull ? 'Slot penuh' : 'Gabung match'),
            icon: joined ? LucideIcons.circleCheck : null,
            variant: joined ? AppButtonVariant.outline : AppButtonVariant.primary,
            onPressed: !joined && isFull ? null : () => _toggle(context),
          ),
        ]),
      ),
    );
  }
}
