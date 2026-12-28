import '../core/widgets/ap_banners.dart';
import 'package:flutter/material.dart';
import '../core/widgets/ap_decor.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../core/utils/haptics.dart';
import '../core/utils/ui.dart';
import '../core/widgets/app_kit.dart';
import '../core/widgets/ugc_menu.dart';
import '../services/api_service.dart';
import '../core/widgets/responsive_container.dart';
import '../data.dart';
import '../store.dart';
import 'confirm_screen.dart';

class BookingScreen extends StatefulWidget {
  final Court court;
  const BookingScreen({super.key, required this.court});

  @override
  State<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends State<BookingScreen> {
  late DateTime _selectedDay;
  static const _durationMinutes = 60; // server books one hourly slot per reservation
  String? _slot;

  late final List<DateTime> _days;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    _days = List.generate(7, (i) => today.add(Duration(days: i)));
    _selectedDay = _days.first;
    BookingStore.instance.addListener(_rebuild);
    BookingStore.instance.loadSlots(widget.court, _selectedDay);
    ReviewStore.instance.load(widget.court.id);
  }

  void _rebuild() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    BookingStore.instance.removeListener(_rebuild);
    super.dispose();
  }

  void _confirm() {
    final slot = _slot;
    if (slot == null) return;
    if (!requireLogin(context, 'memesan lapangan')) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ConfirmScreen(
          court: widget.court,
          date: _selectedDay,
          slot: slot,
          durationMinutes: _durationMinutes,
        ),
      ),
    ).then((_) => BookingStore.instance.loadSlots(widget.court, _selectedDay)); // refresh slot
  }

  void _showWriteReviewDialog() {
    if (!requireLogin(context, 'menulis ulasan')) return;
    double selectedRating = 5.0;
    final commentCtrl = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => APSheet(title: 'Beri Ulasan untuk ${widget.court.name}', children: [
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            for (var i = 1; i <= 5; i++)
              IconButton(
                tooltip: '$i bintang',
                isSelected: i <= selectedRating,
                icon: Icon(LucideIcons.star, size: 32, color: i <= selectedRating ? APColors.star : APColors.lineDark),
                onPressed: () => setSheetState(() => selectedRating = i.toDouble()),
              ),
          ]),
          const SizedBox(height: 12),
          TextField(
            controller: commentCtrl,
            maxLines: 3,
            decoration: const InputDecoration(hintText: 'Ceritakan pengalaman bermain Anda di sini...'),
          ),
          const SizedBox(height: 16),
          AppButton(
            label: 'Kirim Ulasan',
            onPressed: () async {
              final comment = commentCtrl.text.trim();
              if (comment.isEmpty) return;
              try {
                await ReviewStore.instance.submit(widget.court.id, selectedRating, comment);
                if (ctx.mounted) Navigator.pop(ctx);
                if (mounted) showInfo(context, 'Terima kasih! Ulasan Anda berhasil diterbitkan.');
              } on ApiException catch (e) {
                if (mounted) showError(context, e);
              }
            },
          ),
        ]),
      ),
    );
  }

  IconData _facilityIcon(String text) {
    final t = text.toLowerCase();
    if (t.contains('raket')) return kRacketIcon;
    if (t.contains('bola')) return kBallIcon;
    if (t.contains('shower')) return LucideIcons.bath;
    if (t.contains('locker')) return LucideIcons.lock;
    if (t.contains('wifi')) return LucideIcons.wifi;
    if (t.contains('parkir')) return LucideIcons.car;
    if (t.contains('cafe') || t.contains('minuman')) return LucideIcons.coffee;
    return LucideIcons.circleCheck;
  }

  void _share() {
    final c = widget.court;
    Clipboard.setData(ClipboardData(
      text:
          'Ayo main padel di ${c.name} (${c.venue}, ${c.area}) - Mulai Rp${c.pricePerHour}k/jam. Pesan slot lewat Ace Padel: https://acepadel.app/court/${c.id}',
    ));
    showInfo(context, 'Tautan & info ${c.name} disalin ke clipboard.');
  }

  Widget _appBar() {
    final c = widget.court;
    final overlay = IconButton.styleFrom(backgroundColor: Colors.black45, foregroundColor: Colors.white);
    return SliverAppBar(
      pinned: true,
      expandedHeight: 220,
      backgroundColor: APColors.navy,
      systemOverlayStyle: SystemUiOverlayStyle.light,
      leading: IconButton(
        tooltip: 'Kembali',
        style: overlay,
        icon: const Icon(LucideIcons.arrowLeft, size: 20),
        onPressed: () => Navigator.maybePop(context),
      ),
      actions: [
        AnimatedBuilder(
          animation: FavoriteStore.instance,
          builder: (context, _) {
            final isFav = FavoriteStore.instance.isFavorite(c.id);
            return IconButton(
              tooltip: isFav ? 'Hapus favorit' : 'Tambah favorit',
              style: overlay,
              icon: Icon(LucideIcons.heart, size: 20, color: isFav ? APColors.lime : Colors.white),
              onPressed: () {
                APHaptics.medium();
                toggleFavorite(context, c.id);
              },
            );
          },
        ),
        IconButton(tooltip: 'Bagikan', style: overlay, icon: const Icon(LucideIcons.share2, size: 20), onPressed: _share),
        const SizedBox(width: 8),
      ],
      flexibleSpace: FlexibleSpaceBar(
        background: apImg(
          c.image,
          fallbackUrl: c.imageUrl,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => const ColoredBox(color: APColors.navy),
        ),
      ),
    );
  }

  Widget _header() {
    final c = widget.court;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      APTag(c.indoor ? 'Indoor Court' : 'Outdoor Court', tone: APTone.blue),
      const SizedBox(height: 8),
      Text(c.name, style: APText.pageTitle),
      const SizedBox(height: 4),
      Row(children: [
        const Icon(LucideIcons.mapPin, size: 14, color: APColors.slate),
        const SizedBox(width: 4),
        Flexible(child: Text('${c.venue} • ${c.area}', maxLines: 1, overflow: TextOverflow.ellipsis, style: APText.muted)),
        const SizedBox(width: 12),
        const Icon(LucideIcons.star, size: 14, color: APColors.star),
        const SizedBox(width: 4),
        Text('${c.rating}', style: APText.title),
      ]),
    ]);
  }

  Widget _about() {
    final c = widget.court;
    return APCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Tentang venue', style: APText.section),
        const SizedBox(height: 8),
        Text(c.description, style: APText.muted.copyWith(height: 1.5)),
        const Divider(height: 28),
        const Text('Fasilitas', style: APText.title),
        const SizedBox(height: 10),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final f in c.facilities)
            Row(mainAxisSize: MainAxisSize.min, children: [
              APGlyph(_facilityIcon(f), size: 15, color: APColors.blue),
              const SizedBox(width: 6),
              Text(f, style: APText.muted.copyWith(color: APColors.ink)),
              const SizedBox(width: 6),
            ]),
        ]),
      ]),
    );
  }

  Widget _rentals() => SizedBox(
        height: 164,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: equipmentAddOns.length,
          separatorBuilder: (_, __) => const SizedBox(width: 12),
          itemBuilder: (_, i) {
            final item = equipmentAddOns[i];
            Widget glyph() => Center(child: APGlyph(item.icon, size: 28, color: APColors.blue));
            return SizedBox(
              width: 150,
              child: APCard(
                padding: const EdgeInsets.all(10),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  SizedBox(
                    width: double.infinity,
                    height: 80,
                    child: item.image.isEmpty
                        ? glyph()
                        : Image.asset(item.image, fit: BoxFit.contain, errorBuilder: (_, __, ___) => glyph()),
                  ),
                  const Spacer(),
                  Text(item.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: APText.title.copyWith(fontSize: 13)),
                  Text('+Rp${item.price}k', style: APText.price.copyWith(fontSize: 16)),
                ]),
              ),
            );
          },
        ),
      );

  Widget _dateChip(DateTime d) {
    final selected = d == _selectedDay;
    return SizedBox(
      width: 60,
      child: APCard(
        padding: EdgeInsets.zero,
        color: selected ? APColors.blue : null,
        onTap: () {
          setState(() {
            _selectedDay = d;
            _slot = null; // reset karena ketersediaan beda per hari
          });
          BookingStore.instance.loadSlots(widget.court, d);
        },
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Text(DateFormat('EEE').format(d).toUpperCase(),
              style: APText.muted.copyWith(fontSize: 11, color: selected ? Colors.white70 : APColors.slate)),
          const SizedBox(height: 2),
          Text('${d.day}', style: APText.pageTitle.copyWith(fontSize: 22, color: selected ? Colors.white : APColors.ink)),
        ]),
      ),
    );
  }

  List<Widget> _slotGroup(String title, String range, Iterable<String> slots) => [
        Padding(
          padding: const EdgeInsets.only(top: 12, bottom: 8),
          child: Row(children: [
            Expanded(child: Text(title, style: APText.title)),
            Text(range, style: APText.muted),
          ]),
        ),
        GridView.count(
          crossAxisCount: 3,
          padding: EdgeInsets.zero,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
          childAspectRatio: 2.3,
          children: slots.map(_slotTile).toList(),
        ),
      ];

  Widget _slotTile(String slot) {
    final taken = BookingStore.instance.isTaken(widget.court, _selectedDay, slot);
    final selected = slot == _slot;
    return Semantics(
      selected: selected,
      enabled: !taken,
      child: APCard(
        padding: EdgeInsets.zero,
        color: selected ? APColors.blue : (taken ? APColors.line : null),
        onTap: taken ? null : () => setState(() => _slot = slot),
        child: Center(
          child: Text(
            slot,
            style: APText.title.copyWith(
              color: selected ? Colors.white : (taken ? APColors.slate : APColors.ink),
              decoration: taken ? TextDecoration.lineThrough : null,
            ),
          ),
        ),
      ),
    );
  }

  Widget _reviewCard(CourtReview r) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: APCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: APColors.blueSurface,
                child: Text(r.userName.isNotEmpty ? r.userName[0].toUpperCase() : 'P',
                    style: APText.title.copyWith(color: APColors.blue)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(r.userName, maxLines: 1, overflow: TextOverflow.ellipsis, style: APText.title),
                  Text('${r.skillLevel} • ${r.date}', style: APText.muted),
                ]),
              ),
              APTag('${r.rating}', tone: APTone.warning, icon: LucideIcons.star),
              UgcMenu(
                userId: r.userId,
                userName: r.userName,
                onReport: () => ReviewStore.instance.report(r.courtId, r.id),
                onBlocked: () => ReviewStore.instance.load(r.courtId),
              ),
            ]),
            const SizedBox(height: 10),
            Text(r.comment, style: APText.body),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: 16);
    return ResponsiveContainer(
      child: Scaffold(
        body: CustomScrollView(slivers: [
          _appBar(),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            sliver: SliverList.list(children: [
              _header(),
              gap,
              _about(),
              gap,
              const SectionHeader('Sewa di venue'),
              _rentals(),
              gap,
              const SectionHeader('Pilih tanggal'),
              SizedBox(
                height: 68,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _days.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (_, i) => _dateChip(_days[i]),
                ),
              ),
              gap,
              const SectionHeader('Pilih jam main'),
              const Text('Durasi $_durationMinutes menit per reservasi', style: APText.muted),
              ..._slotGroup('Pagi', '08:00 – 11:00', allSlots.take(4)),
              ..._slotGroup('Siang & sore', '12:00 – 17:00', allSlots.skip(4).take(6)),
              ..._slotGroup('Malam (jam favorit)', '18:00 – 21:00', allSlots.skip(10)),
              gap,
              SectionHeader('Ulasan pemain', action: 'Tulis Ulasan', onAction: _showWriteReviewDialog),
              AnimatedBuilder(
                animation: ReviewStore.instance,
                builder: (context, _) {
                  final reviews = ReviewStore.instance.getReviewsForCourt(widget.court.id);
                  if (reviews.isEmpty) {
                    return const APCard(
                      child: Text('Belum ada ulasan untuk lapangan ini. Jadilah yang pertama memberi ulasan!',
                          textAlign: TextAlign.center, style: APText.muted),
                    );
                  }
                  return Column(children: reviews.map(_reviewCard).toList());
                },
              ),
            ]),
          ),
        ]),
        bottomNavigationBar: _bottomBar(),
      ),
    );
  }

  Widget _bottomBar() => APBottomBar(
        child: Row(children: [
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Total', style: APText.muted),
              Text('Rp${widget.court.pricePerHour}k', style: APText.price.copyWith(fontSize: 24)),
            ],
          ),
          const SizedBox(width: 20),
          Expanded(
            child: AppButton(
              label: _slot == null ? 'Pilih jam main' : 'Lanjut konfirmasi',
              onPressed: _slot == null ? null : _confirm,
            ),
          ),
        ]),
      );
}
