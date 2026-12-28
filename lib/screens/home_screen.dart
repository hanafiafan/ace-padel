import 'package:flutter/material.dart';
import '../core/widgets/ap_banners.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../core/widgets/ap_decor.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../core/utils/haptics.dart';
import '../core/widgets/responsive_container.dart';
import '../data.dart';
import '../main.dart' show tabIndex;
import '../store.dart';
import '../core/widgets/app_kit.dart';
import '../widgets.dart';
import 'booking_screen.dart';
import 'matches_screen.dart';
import 'coaches_screen.dart';
import 'ticket_screen.dart';
import 'notifications_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _controller = TextEditingController();
  String _query = '';
  String _cat = 'Semua';
  bool? _indoorFilter;

  void _rebuild() {
    if (mounted) setState(() {});
  }

  @override
  void initState() {
    super.initState();
    CatalogStore.instance.addListener(_rebuild);
  }

  Future<void> _refreshAll() async {
    await Future.wait([
      CatalogStore.instance.loadAll(),
      MatchStore.instance.refresh(),
      if (UserStore.instance.isLoggedIn) BookingStore.instance.refresh(),
    ]);
  }

  @override
  void dispose() {
    CatalogStore.instance.removeListener(_rebuild);
    _controller.dispose();
    super.dispose();
  }

  /// Courts for the "nearby" list, filtered by the selected category.
  List<Court> get _byCategory {
    var list = courts;
    if (_indoorFilter != null) {
      list = list.where((c) => c.indoor == _indoorFilter).toList();
    }
    switch (_cat) {
      case 'Indoor':
        return list.where((c) => c.indoor).toList();
      case 'Outdoor':
        return list.where((c) => !c.indoor).toList();
      case 'Rating':
        return [...list]..sort((a, b) => b.rating.compareTo(a.rating));
      default: // Semua, Promo
        return list;
    }
  }

  bool _matches(Court c, String q) {
    if (_indoorFilter != null && c.indoor != _indoorFilter) return false;
    return c.name.toLowerCase().contains(q) ||
        c.venue.toLowerCase().contains(q) ||
        c.area.toLowerCase().contains(q) ||
        (c.indoor ? 'indoor' : 'outdoor').contains(q);
  }

  void _openCourt(Court c) {
    APHaptics.light();
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => BookingScreen(court: c)),
    );
  }

  void _copyPromoCode() {
    APHaptics.success();
    Clipboard.setData(const ClipboardData(text: 'ACEWEEKEND'));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Row(
          children: [
            Icon(LucideIcons.circleCheck, color: AP.lime, size: 20),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'Kode ACEWEEKEND disalin! Diskon Rp25.000 saat booking.',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
        backgroundColor: AP.blueDark,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _showAdvancedFilterSheet() {
    APHaptics.light();
    showModalBottomSheet(
      context: context,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setSheetState) {
        void pick(bool? v) {
          setState(() => _indoorFilter = v);
          setSheetState(() {});
        }

        return APSheet(title: 'Filter lapangan', children: [
          const Text('Tipe lapangan', style: APText.muted),
          const SizedBox(height: 8),
          Wrap(spacing: 8, children: [
            APChip('Semua tipe', selected: _indoorFilter == null, onTap: () => pick(null)),
            APChip('Indoor (AC)', selected: _indoorFilter == true, onTap: () => pick(true)),
            APChip('Outdoor', selected: _indoorFilter == false, onTap: () => pick(false)),
          ]),
          const SizedBox(height: 20),
          AppButton(label: 'Terapkan', onPressed: () => Navigator.pop(ctx)),
        ]);
      }),
    );
  }

  void _push(Widget screen) => Navigator.push(context, MaterialPageRoute(builder: (_) => screen));

  @override
  Widget build(BuildContext context) {
    final q = _query.trim().toLowerCase();
    final searching = q.isNotEmpty;
    final results = searching ? courts.where((c) => _matches(c, q)).toList() : courts;

    return ResponsiveContainer(
      child: SafeArea(
        child: APList(
          onRefresh: _refreshAll,
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          children: [
            Row(children: [
              const AceLogo(size: 36),
              const Spacer(),
              IconButton.outlined(
                tooltip: 'Notifikasi',
                icon: const Icon(LucideIcons.bell, size: 20),
                onPressed: () => _push(const NotificationsScreen()),
              ),
            ]),
            const SizedBox(height: 12),
            AnimatedBuilder(
              animation: UserStore.instance,
              builder: (context, _) => APPoster(
                height: 224,
                pop: 36,
                title: 'Siap main,',
                accent: '${UserStore.instance.profile.name.split(' ').first}?',
                script: '${courts.length} lapangan menunggu',
                cta: 'Pesan lapangan',
                image: 'assets/art/aktor_semangat.webp',
                imageWidth: .58,
                onTap: () => tabIndex.value = 1,
              ),
            ),
            AnimatedBuilder(animation: BookingStore.instance, builder: (context, _) => _nextMatch()),
            const SizedBox(height: 16),
            _searchBar(searching),
            const SizedBox(height: 16),
            if (searching) ...[
              SectionHeader('Hasil untuk "${_query.trim()}"'),
              if (results.isEmpty)
                const AppEmptyState(
                  icon: LucideIcons.search,
                  art: 'assets/art/obj_bola.webp',
                  title: 'Lapangan tidak ditemukan',
                  message: 'Coba kata kunci lain, mis. "Jakarta" atau "indoor".',
                )
              else
                ...results.take(25).map((c) => CourtRow(court: c, onTap: () => _openCourt(c))),
            ] else
              ..._discover(),
          ],
        ),
      ),
    );
  }

  Widget _searchBar(bool searching) => Row(children: [
        Expanded(
          child: TextField(
            controller: _controller,
            onChanged: (v) => setState(() => _query = v),
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'Cari lapangan atau venue...',
              prefixIcon: const Icon(LucideIcons.search, size: 18, color: APColors.slate),
              suffixIcon: searching
                  ? IconButton(
                      tooltip: 'Hapus pencarian',
                      icon: const Icon(LucideIcons.x, size: 18),
                      onPressed: () => setState(() {
                        _controller.clear();
                        _query = '';
                      }),
                    )
                  : null,
            ),
          ),
        ),
        const SizedBox(width: 8),
        IconButton.outlined(
          tooltip: 'Filter',
          isSelected: _indoorFilter != null,
          icon: const Icon(LucideIcons.slidersHorizontal, size: 20),
          onPressed: _showAdvancedFilterSheet,
        ),
      ]);

  Widget _nextMatch() {
    final active = BookingStore.instance.activeBookings;
    if (active.isEmpty) return const SizedBox.shrink();
    final next = active.first;
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: APCard(
        color: APColors.navy,
        onTap: () => _push(TicketScreen(booking: next)),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Jadwal main Anda', style: APText.muted.copyWith(color: APColors.lime, fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              Text(next.court.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: APText.title.copyWith(color: Colors.white)),
              Text('${DateFormat('d MMM yyyy').format(next.date)} • ${next.slot} WIB',
                  style: APText.muted.copyWith(color: Colors.white70)),
            ]),
          ),
          const SizedBox(width: 12),
          const APTag('E-tiket', tone: APTone.lime, icon: LucideIcons.qrCode),
        ]),
      ),
    );
  }

  List<Widget> _discover() => [
        APQuickActions(actions: [
          APQuickAction('assets/art/obj_court.webp', 'Sewa Court', () => tabIndex.value = 1),
          APQuickAction('assets/art/obj_raket.webp', 'Mabar', () => _push(const MatchesScreen())),
          APQuickAction('assets/art/obj_peluit.webp', 'Coach', () => _push(const CoachesScreen())),
          APQuickAction('assets/art/obj_voucher.webp', 'Promo', _copyPromoCode),
        ]),
        const SizedBox(height: 20),
        APBannerCarousel(banners: [
          APBannerData(
            title: 'Diskon',
            accent: 'Rp25.000',
            script: 'khusus akhir pekan',
            cta: 'Salin kode',
            image: 'assets/art/aktor_tunjuk.webp',
            onTap: _copyPromoCode,
          ),
          APBannerData(
            title: 'Kurang lawan?',
            accent: 'Ikut mabar',
            script: 'main bareng tiap malam',
            cta: 'Lihat jadwal',
            image: 'assets/art/aktor_sorak.webp',
            onTap: () => _push(const MatchesScreen()),
          ),
          APBannerData(
            title: 'Pukulan masih',
            accent: 'sering nyangkut?',
            script: 'latihan bareng pelatih',
            cta: 'Pilih coach',
            image: 'assets/art/aktor_bingung.webp',
            onTap: () => _push(const CoachesScreen()),
          ),
          APBannerData(
            title: 'Bawa gear',
            accent: 'atau sewa',
            script: 'raket & bola di venue',
            cta: 'Pilih court',
            image: 'assets/art/aktor_lunge.webp',
            onTap: () => tabIndex.value = 1,
          ),
          APBannerData(
            title: 'Naik peringkat',
            accent: 'musim ini',
            script: 'kumpulkan poin mabar',
            cta: 'Lihat ranking',
            image: 'assets/art/aktor_juara.webp',
            onTap: () => tabIndex.value = 2,
          ),
        ]),
        const SizedBox(height: 16),
        APCallout(
          title: 'Waktunya gerak',
          script: 'satu jam saja cukup',
          cta: 'Cari lapangan',
          image: 'assets/art/aktor_lompat.webp',
          height: 230,
          imageLeft: true,
          onTap: () => tabIndex.value = 1,
        ),
        const SizedBox(height: 12),
        SectionHeader('Unggulan', art: 'assets/art/obj_bola.webp', action: 'Lihat semua', onAction: () => tabIndex.value = 1),
        SizedBox(
          height: 224,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: courts.take(6).map((c) => FeaturedCard(court: c, onTap: () => _openCourt(c))).toList(),
          ),
        ),
        const SizedBox(height: 12),
        SectionHeader('Ayo mabar padel', art: 'assets/art/obj_tas.webp', action: 'Lihat semua', onAction: () => _push(const MatchesScreen())),
        AnimatedBuilder(
          animation: MatchStore.instance,
          builder: (context, _) {
            final matches = MatchStore.instance.matches;
            if (matches.isEmpty) return const SizedBox.shrink();
            final m = matches.first;
            return APMenu(children: [
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                leading: _roundIcon('assets/art/obj_raket.webp'),
                title: Text(m.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                subtitle: Text('${m.court.name} • ${m.time} WIB\nRp${m.pricePerPlayer}k • ${m.maxPlayers - m.currentPlayers} slot tersisa'),
                trailing: const Icon(LucideIcons.chevronRight, size: 18),
                onTap: () => _push(const MatchesScreen()),
              ),
            ]);
          },
        ),
        const SizedBox(height: 8),
        APMenu(children: [
          ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            leading: _roundIcon('assets/art/obj_peluit.webp'),
            title: const Text('Pelatih & coaching'),
            subtitle: const Text('Latih teknik dinding dan smash'),
            trailing: const Icon(LucideIcons.chevronRight, size: 18),
            onTap: () => _push(const CoachesScreen()),
          ),
        ]),
        const SizedBox(height: 12),
        const SectionHeader('Lapangan', art: 'assets/art/obj_pin.webp'),
        APChipRow(children: [
          for (final cat in ['Semua', 'Indoor', 'Outdoor', 'Rating'])
            APChip(cat, selected: _cat == cat, onTap: () => setState(() => _cat = cat)),
        ]),
        const SizedBox(height: 12),
        ..._byCategory.take(8).map((c) => CourtRow(court: c, onTap: () => _openCourt(c))),
        const SizedBox(height: 16),
        APCallout(
          title: 'Lebih seru berdua',
          script: 'ajak teman ke court',
          cta: 'Buka mabar',
          image: 'assets/art/aktor_tos.webp',
          onTap: () => _push(const MatchesScreen()),
        ),
      ];

  Widget _roundIcon(String asset) => Image.asset(asset, width: 48, height: 48, cacheWidth: 144);
}
