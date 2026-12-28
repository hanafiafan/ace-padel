import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'core/utils/formatters.dart';
import 'core/utils/haptics.dart';
import 'core/utils/ui.dart';
import 'core/widgets/ap_banners.dart';
import 'core/widgets/ap_decor.dart';
import 'core/widgets/app_kit.dart';
import 'data.dart';
import 'store.dart';

export 'core/widgets/app_kit.dart' show SectionHeader;

Widget _courtImage(Court court, {double? width, double? height}) => apImg(
      court.image,
      fallbackUrl: court.imageUrl,
      width: width,
      height: height,
      errorBuilder: (_, __, ___) => SizedBox(
        width: width,
        height: height,
        child: const ColoredBox(color: APColors.navy, child: Center(child: APRacketIcon(color: Colors.white, size: 28))),
      ),
    );

/// Tombol hati yang mengikuti [FavoriteStore].
class FavoriteButton extends StatelessWidget {
  final String courtId;
  const FavoriteButton({super.key, required this.courtId});

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: FavoriteStore.instance,
        builder: (_, __) {
          final fav = FavoriteStore.instance.isFavorite(courtId);
          return IconButton(
            tooltip: fav ? 'Hapus favorit' : 'Tambah favorit',
            icon: Icon(LucideIcons.heart, size: 20, color: fav ? APColors.danger : APColors.slate),
            onPressed: () {
              APHaptics.medium();
              toggleFavorite(context, courtId);
            },
          );
        },
      );
}

/// Kartu court vertikal untuk deretan "Unggulan".
class FeaturedCard extends StatelessWidget {
  final Court court;
  final VoidCallback onTap;
  const FeaturedCard({super.key, required this.court, required this.onTap});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(right: 12),
        child: SizedBox(
          width: 240,
          child: APCard(
            padding: EdgeInsets.zero,
            onTap: onTap,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Expanded(child: _courtImage(court)),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(court.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: APText.title),
                  Text(court.venue, maxLines: 1, overflow: TextOverflow.ellipsis, style: APText.muted),
                  const SizedBox(height: 6),
                  _CourtMeta(court),
                ]),
              ),
            ]),
          ),
        ),
      );
}

/// Rating dan harga, dipakai di kedua bentuk kartu court.
class _CourtMeta extends StatelessWidget {
  final Court court;
  const _CourtMeta(this.court);

  @override
  Widget build(BuildContext context) => Row(children: [
        const Icon(LucideIcons.star, size: 13, color: APColors.star),
        const SizedBox(width: 4),
        Expanded(
          child: Text.rich(
            TextSpan(children: [
              TextSpan(text: '${court.rating}', style: const TextStyle(fontWeight: FontWeight.w700, color: APColors.ink)),
              TextSpan(text: '  •  ${court.indoor ? 'Indoor' : 'Outdoor'}'),
            ]),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: APText.muted,
          ),
        ),
        const SizedBox(width: 6),
        Text(APFormatters.idrCompact(court.pricePerHour), style: APText.price.copyWith(fontSize: 17)),
        const Text(' /jam', style: APText.muted),
      ]);
}

/// Baris court untuk daftar.
class CourtRow extends StatelessWidget {
  final Court court;
  final VoidCallback onTap;
  const CourtRow({super.key, required this.court, required this.onTap});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: APCard(
          padding: const EdgeInsets.all(12),
          onTap: onTap,
          child: Row(children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(APRadius.control),
              child: _courtImage(court, width: 84, height: 84),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Expanded(child: Text(court.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: APText.title)),
                  SizedBox(height: 32, child: FavoriteButton(courtId: court.id)),
                ]),
                Text(court.area, maxLines: 1, overflow: TextOverflow.ellipsis, style: APText.muted),
                const SizedBox(height: 10),
                _CourtMeta(court),
              ]),
            ),
          ]),
        ),
      );
}

/// Lambang dan nama aplikasi.
class AceLogo extends StatelessWidget {
  final double size;
  const AceLogo({super.key, this.size = 38});

  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        AceLogoEmblem(size: size),
        SizedBox(width: size * .25),
        Text.rich(
          const TextSpan(children: [
            TextSpan(text: 'ACE'),
            TextSpan(text: 'PADEL', style: TextStyle(color: APColors.blue)),
          ]),
          style: APText.pageTitle.copyWith(fontSize: size * .6),
        ),
      ]);
}
