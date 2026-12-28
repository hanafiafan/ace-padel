import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../core/utils/ui.dart';
import '../core/widgets/app_kit.dart';
import '../core/widgets/ap_decor.dart';
import '../core/widgets/responsive_container.dart';
import '../services/api_service.dart';
import '../store.dart';
import 'achievements_screen.dart';
import 'favorites_screen.dart';
import 'help_screen.dart';
import 'match_story_share_screen.dart';
import 'notifications_screen.dart';
import 'payment_methods_screen.dart';
import 'settings_screen.dart';
import 'venue_dashboard_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  /// Tanggal (hari saja) dengan sesi main, 28 hari terakhir.
  Set<DateTime> _playedDays() {
    final now = DateTime.now();
    final cutoff = DateTime(now.year, now.month, now.day).subtract(const Duration(days: 28));
    return {
      for (final b in BookingStore.instance.bookings)
        if (b.status == 'Terkonfirmasi' || b.status == 'Check-in Selesai')
          if (!b.date.isBefore(cutoff)) DateTime(b.date.year, b.date.month, b.date.day)
    };
  }

  void _showEditProfile(BuildContext context) {
    if (!requireLogin(context, 'mengubah profil')) return;
    final user = UserStore.instance.profile;
    final nameCtrl = TextEditingController(text: user.name);
    final phoneCtrl = TextEditingController(text: user.phone);
    String selectedLevel = user.skillLevel;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => APSheet(title: 'Ubah data profil', children: [
          TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Nama Lengkap')),
          const SizedBox(height: 12),
          TextField(
            controller: phoneCtrl,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(labelText: 'Nomor Telepon'),
          ),
          const SizedBox(height: 14),
          const Text('Tingkat keahlian padel', style: APText.muted),
          const SizedBox(height: 8),
          Wrap(spacing: 8, children: [
            for (final level in ['Pemula (Beginner)', 'Menengah (Intermediate)', 'Mahir (Advanced / Pro)'])
              APChip(level, selected: selectedLevel == level, onTap: () => setModalState(() => selectedLevel = level)),
          ]),
          const SizedBox(height: 20),
          AppButton(
            label: 'Simpan Perubahan',
            onPressed: () async {
              try {
                await UserStore.instance.updateProfile(
                  name: nameCtrl.text.trim().isEmpty ? null : nameCtrl.text.trim(),
                  phone: phoneCtrl.text.trim().isEmpty ? null : phoneCtrl.text.trim(),
                  skillLevel: selectedLevel,
                );
                if (ctx.mounted) Navigator.pop(ctx);
                if (context.mounted) showInfo(context, 'Profil berhasil diperbarui.');
              } on ApiException catch (e) {
                if (context.mounted) showError(context, e);
              }
            },
          ),
        ]),
      ),
    );
  }

  void _showLogoutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Keluar dari akun?'),
        content: const Text('Apakah Anda yakin ingin keluar dari sesi aplikasi Ace Padel?', style: APText.muted),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: APColors.danger),
            onPressed: () {
              Navigator.pop(ctx);
              UserStore.instance.logout();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Sesi akun berhasil dikeluarkan.')),
              );
            },
            child: const Text('Ya, Keluar'),
          ),
        ],
      ),
    );
  }

  void _push(BuildContext context, Widget screen) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => screen));

  Widget _userCard(BuildContext context) => AnimatedBuilder(
        animation: UserStore.instance,
        builder: (context, _) {
          final user = UserStore.instance.profile;
          final photo = user.photoUrl ?? '';
          return APCard(
            padding: const EdgeInsets.fromLTRB(16, 16, 8, 16),
            child: Row(children: [
              CircleAvatar(
                radius: 30,
                backgroundColor: APColors.blueSurface,
                backgroundImage: photo.isNotEmpty ? NetworkImage(photo) : null,
                child: photo.isNotEmpty ? null : const Icon(LucideIcons.userRound, color: APColors.blue, size: 28),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(user.name, style: APText.section),
                  Text(user.isLoggedIn ? user.email : 'Mode tamu - masuk untuk fitur lengkap', style: APText.muted),
                  const SizedBox(height: 6),
                  APTag(user.skillLevel, tone: APTone.blue),
                ]),
              ),
              IconButton(
                tooltip: 'Ubah Profil',
                icon: const Icon(LucideIcons.pencil, size: 20),
                onPressed: () => _showEditProfile(context),
              ),
            ]),
          );
        },
      );

  Widget _momentum(BuildContext context) => APCard(
        color: APColors.blueDeep,
        child: ListenableBuilder(
          listenable: BookingStore.instance,
          builder: (context, _) {
            final played = _playedDays();
            final now = DateTime.now();
            final today = DateTime(now.year, now.month, now.day);
            // 4 minggu x 7 hari, Senin-Minggu; menyala = ada sesi main
            final start = today.add(Duration(days: 7 - today.weekday - 27));
            return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text('Momentum main', style: APText.section.copyWith(color: Colors.white)),
              const SizedBox(height: 12),
              Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('${played.length}', style: APText.pageTitle.copyWith(fontSize: 44, color: APColors.lime, height: 1)),
                    const SizedBox(height: 4),
                    Text('hari main dalam 28 hari', style: APText.muted.copyWith(color: Colors.white70)),
                  ]),
                ),
                Column(children: [
                  Row(children: [
                    for (final d in ['S', 'S', 'R', 'K', 'J', 'S', 'M'])
                      SizedBox(
                        width: 20,
                        child: Text(d,
                            textAlign: TextAlign.center,
                            style: APText.muted.copyWith(color: Colors.white54, fontSize: 10)),
                      ),
                  ]),
                  for (var row = 0; row < 4; row++)
                    Row(children: [
                      for (var col = 0; col < 7; col++)
                        Container(
                          width: 14,
                          height: 14,
                          margin: const EdgeInsets.all(3),
                          decoration: BoxDecoration(
                            color: played.contains(start.add(Duration(days: row * 7 + col)))
                                ? APColors.lime
                                : Colors.white.withValues(alpha: .12),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                    ]),
                ]),
              ]),
              const SizedBox(height: 14),
              AppButton(
                label: 'Buat Recap Story',
                icon: LucideIcons.sparkles,
                variant: AppButtonVariant.lime,
                height: 48,
                onPressed: () => _push(context, const MatchStoryShareScreen()),
              ),
            ]);
          },
        ),
      );

  Widget _stats() => AnimatedBuilder(
        animation: Listenable.merge([StatsStore.instance, BookingStore.instance]),
        builder: (_, __) {
          final st = StatsStore.instance;
          return APCard(
            child: Row(children: [
              Expanded(child: APStat('${st.hoursPlayed * 500}', 'Est. kalori')),
              Expanded(child: APStat('${st.hoursPlayed}', 'Jam main')),
              Expanded(child: APStat(st.rank > 0 ? '#${st.rank}' : '-', 'Ranking')),
            ]),
          );
        },
      );

  /// Sesi main per bulan, 6 bulan terakhir (dari booking yang tidak dibatalkan).
  Widget _monthly() => ListenableBuilder(
        listenable: BookingStore.instance,
        builder: (context, _) {
          final now = DateTime.now();
          final all = [...BookingStore.instance.bookings, ...BookingStore.instance.history]
              .where((b) => b.status == 'Terkonfirmasi' || b.status == 'Check-in Selesai');
          final ids = <String>{};
          final unique = all.where((b) => ids.add(b.id)).toList();
          return APCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text('Sesi per bulan', style: APText.section),
              const SizedBox(height: 12),
              APBars([
                for (var i = 5; i >= 0; i--)
                  APBar(
                    const ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des']
                        [DateTime(now.year, now.month - i).month - 1],
                    unique.where((b) => b.date.year == DateTime(now.year, now.month - i).year && b.date.month == DateTime(now.year, now.month - i).month).length,
                    now: i == 0,
                  ),
              ]),
            ]),
          );
        },
      );

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: 12);
    return ResponsiveContainer(
      child: Scaffold(
        appBar: AppBar(title: const Text('Profil saya')),
        body: APList(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          children: [
            _userCard(context),
            gap,
            _momentum(context),
            gap,
            _stats(),
            gap,
            _monthly(),
            gap,
            SectionHeader('Pencapaian', action: 'Lihat semua', onAction: () => _push(context, const AchievementsScreen())),
            SizedBox(
              height: 96,
              child: AnimatedBuilder(
                animation: StatsStore.instance,
                builder: (_, __) {
                  final list = StatsStore.instance.achievementList;
                  return ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: list.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 14),
                    itemBuilder: (_, i) => AchievementBadge(a: list[i]),
                  );
                },
              ),
            ),
            gap,
            // Portal Mitra (hanya owner/admin yang dikonfirmasi server)
            AnimatedBuilder(
              animation: UserStore.instance,
              builder: (context, _) => !UserStore.instance.isVenueOwner
                  ? const SizedBox.shrink()
                  : Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: APMenu(children: [
                        APMenuTile(
                          icon: LucideIcons.store,
                          title: 'Portal Mitra',
                          subtitle: 'Check-in QR tiket & kelola jadwal slot',
                          onTap: () => _push(context, const VenueDashboardScreen()),
                        ),
                      ]),
                    ),
            ),
            APMenu(children: [
              APMenuTile(
                  icon: LucideIcons.creditCard,
                  title: 'Metode pembayaran',
                  onTap: () => _push(context, const PaymentMethodsScreen())),
              APMenuTile(icon: LucideIcons.heart, title: 'Venue favorit', onTap: () => _push(context, const FavoritesScreen())),
              APMenuTile(icon: LucideIcons.bell, title: 'Notifikasi', onTap: () => _push(context, const NotificationsScreen())),
              APMenuTile(icon: LucideIcons.settings, title: 'Pengaturan', onTap: () => _push(context, const SettingsScreen())),
              APMenuTile(icon: LucideIcons.circleHelp, title: 'Bantuan & FAQ', onTap: () => _push(context, const HelpScreen())),
            ]),
            gap,
            AnimatedBuilder(
              animation: UserStore.instance,
              builder: (context, _) => APMenu(children: [
                UserStore.instance.isLoggedIn
                    ? APMenuTile(icon: LucideIcons.logOut, title: 'Keluar', danger: true, onTap: () => _showLogoutDialog(context))
                    : APMenuTile(
                        icon: LucideIcons.logIn,
                        title: 'Masuk / Daftar',
                        onTap: () => requireLogin(context, 'mengakses akun Anda')),
              ]),
            ),
          ],
        ),
      ),
    );
  }
}
