import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../core/widgets/app_kit.dart';
import '../store.dart';
import '../widgets.dart';
import 'booking_screen.dart';

class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(titleSpacing: 0, title: const Text('Venue Favorit')),
      body: AnimatedBuilder(
        animation: FavoriteStore.instance,
        builder: (context, _) {
          final favs = FavoriteStore.instance.favoriteCourts;
          if (favs.isEmpty) {
            return AppEmptyState(
              art: 'assets/art/obj_hati.webp',
              icon: LucideIcons.heart,
              title: 'Belum ada venue favorit',
              message: 'Ketuk ikon hati pada lapangan mana pun untuk menyimpannya di sini agar cepat dipesan kembali.',
              actionLabel: 'Eksplor Lapangan',
              onAction: () => Navigator.pop(context),
            );
          }
          return RefreshIndicator(
            onRefresh: FavoriteStore.instance.refresh,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
              children: [
                const APCallout(title: 'Court andalan Anda', script: 'tinggal pilih jam', image: 'assets/art/obj_hati.webp', height: 110),
                const SizedBox(height: 12),
                Text('${favs.length} lapangan tersimpan', style: APText.muted),
                const SizedBox(height: 12),
                for (final court in favs)
                  CourtRow(
                    court: court,
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => BookingScreen(court: court))),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
