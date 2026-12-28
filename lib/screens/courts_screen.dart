import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../core/utils/haptics.dart';
import '../core/widgets/app_kit.dart';
import '../core/widgets/app_skeleton.dart';
import '../core/widgets/responsive_container.dart';
import '../data.dart';
import '../store.dart';
import '../widgets.dart';
import 'booking_screen.dart';

class CourtsScreen extends StatefulWidget {
  const CourtsScreen({super.key});

  @override
  State<CourtsScreen> createState() => _CourtsScreenState();
}

class _CourtsScreenState extends State<CourtsScreen> {
  bool? _indoor; // null = semua
  String? _city; // null = semua kota
  String _sortBy = 'Rekomendasi'; // Rekomendasi, Rating, Harga Terendah, Harga Tertinggi
  String? _requiredFacility;
  final _controller = TextEditingController();
  String _query = '';
  bool _isGridView = false;

  void _showVenueMapModal() {
    APHaptics.medium();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => APSheet(title: 'Peta Cluster Venue', children: [
        const Text('Lokasi arena padel aktif di Jakarta & Bali', style: APText.muted),
        const SizedBox(height: 12),
        for (final city in {for (final c in courts) c.city})
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: APCard(
              padding: const EdgeInsets.all(14),
              onTap: () {
                setState(() => _city = city);
                Navigator.pop(ctx);
              },
              child: Row(children: [
                const Icon(LucideIcons.mapPin, size: 20, color: APColors.blue),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('$city (${courts.where((c) => c.city == city).length} arena)', style: APText.title),
                    Text(
                      courts.where((c) => c.city == city).map((c) => c.name).join(', '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: APText.muted,
                    ),
                  ]),
                ),
                const Icon(LucideIcons.chevronRight, size: 18, color: APColors.slate),
              ]),
            ),
          ),
      ]),
    );
  }

  void _rebuild() {
    if (mounted) setState(() {});
  }

  @override
  void initState() {
    super.initState();
    CatalogStore.instance.addListener(_rebuild);
  }

  @override
  void dispose() {
    CatalogStore.instance.removeListener(_rebuild);
    _controller.dispose();
    super.dispose();
  }

  void _openCourt(Court c) async {
    final booked = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => BookingScreen(court: c)),
    );
    if (booked == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Booking ${c.name} berhasil!')),
      );
    }
  }

  List<Court> get _filtered {
    final q = _query.trim().toLowerCase();
    final fac = _requiredFacility?.toLowerCase();
    final list = courts.where((c) {
      if (_indoor != null && c.indoor != _indoor) return false;
      if (_city != null && c.city != _city) return false;
      if (fac != null && !c.facilities.any((f) => f.toLowerCase().contains(fac))) return false;
      if (q.isNotEmpty &&
          !(c.name.toLowerCase().contains(q) || c.venue.toLowerCase().contains(q) || c.area.toLowerCase().contains(q))) {
        return false;
      }
      return true;
    }).toList();

    switch (_sortBy) {
      case 'Rating':
        list.sort((a, b) => b.rating.compareTo(a.rating));
      case 'Harga Terendah':
        list.sort((a, b) => a.pricePerHour.compareTo(b.pricePerHour));
      case 'Harga Tertinggi':
        list.sort((a, b) => b.pricePerHour.compareTo(a.pricePerHour));
    }
    return list;
  }

  Future<void> _pickCity() async {
    final picked = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _CityPicker(selected: _city),
    );
    if (picked != null) {
      setState(() => _city = picked == '__ALL__' ? null : picked);
    }
  }

  void _showSortFilterSheet() {
    String tempSort = _sortBy;
    String? tempFac = _requiredFacility;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => APSheet(title: 'Filter & urutkan', children: [
          const Text('Urutkan berdasarkan', style: APText.muted),
          const SizedBox(height: 8),
          Wrap(spacing: 8, children: [
            for (final s in ['Rekomendasi', 'Rating', 'Harga Terendah', 'Harga Tertinggi'])
              APChip(s, selected: tempSort == s, onTap: () => setSheetState(() => tempSort = s)),
          ]),
          const SizedBox(height: 12),
          const Text('Fasilitas wajib', style: APText.muted),
          const SizedBox(height: 8),
          Wrap(spacing: 8, children: [
            for (final f in ['Raket', 'Shower', 'Parkir', 'WiFi', 'Cafe'])
              APChip(f, selected: tempFac == f, onTap: () => setSheetState(() => tempFac = tempFac == f ? null : f)),
          ]),
          const SizedBox(height: 20),
          AppButton(
            label: 'Terapkan filter',
            onPressed: () {
              setState(() {
                _sortBy = tempSort;
                _requiredFacility = tempFac;
              });
              Navigator.pop(ctx);
            },
          ),
          TextButton(
            onPressed: () => setSheetState(() {
              tempSort = 'Rekomendasi';
              tempFac = null;
            }),
            child: const Text('Reset'),
          ),
        ]),
      ),
    );
  }

  void _reset() {
    setState(() {
      _city = null;
      _indoor = null;
      _query = '';
      _sortBy = 'Rekomendasi';
      _requiredFacility = null;
      _controller.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final list = _filtered;
    // kota populer untuk chip cepat
    const quick = ['Jakarta', 'Tangerang', 'Badung', 'Denpasar', 'Gianyar'];
    final hasActiveFilter = _sortBy != 'Rekomendasi' || _requiredFacility != null;
    const side = EdgeInsets.symmetric(horizontal: 20);

    return ResponsiveContainer(
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Cari lapangan'),
          actions: [
            TextButton.icon(
              onPressed: _showVenueMapModal,
              icon: const Icon(LucideIcons.map, size: 16),
              label: const Text('Peta'),
            ),
            IconButton(
              tooltip: _isGridView ? 'Tampilan List' : 'Tampilan Grid',
              icon: Icon(_isGridView ? LucideIcons.list : LucideIcons.layoutGrid),
              onPressed: () {
                APHaptics.light();
                setState(() => _isGridView = !_isGridView);
              },
            ),
            IconButton(
              tooltip: 'Filter & Urutkan',
              icon: Badge(
                isLabelVisible: hasActiveFilter,
                backgroundColor: APColors.blue,
                child: const Icon(LucideIcons.slidersHorizontal),
              ),
              onPressed: _showSortFilterSheet,
            ),
            const SizedBox(width: 8),
          ],
        ),
        body: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Padding(
            padding: side,
            child: TextField(
              controller: _controller,
              onChanged: (v) => setState(() => _query = v),
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Cari nama atau lokasi venue',
                prefixIcon: const Icon(LucideIcons.search, size: 18, color: APColors.slate),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Hapus pencarian',
                        icon: const Icon(LucideIcons.x, size: 18),
                        onPressed: () => setState(() {
                          _controller.clear();
                          _query = '';
                        }),
                      ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          APChipRow(padding: side, children: [
            APChip(_city ?? 'Pilih kota', icon: LucideIcons.building2, selected: _city != null, onTap: _pickCity),
            APChip('Semua', selected: _city == null, onTap: () => setState(() => _city = null)),
            for (final c in quick) APChip(c, selected: _city == c, onTap: () => setState(() => _city = c)),
          ]),
          APChipRow(padding: side, children: [
            APChip('Semua tipe', selected: _indoor == null, onTap: () => setState(() => _indoor = null)),
            APChip('Indoor', selected: _indoor == true, onTap: () => setState(() => _indoor = true)),
            APChip('Outdoor', selected: _indoor == false, onTap: () => setState(() => _indoor = false)),
          ]),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
            child: Text(
              '${list.length} lapangan ditemukan${_sortBy == 'Rekomendasi' ? '' : ' • $_sortBy'}',
              style: APText.muted,
            ),
          ),
          Expanded(
            child: list.isEmpty
                ? (CatalogStore.instance.isLoading
                    ? const Padding(padding: side, child: AppSkeletonList(count: 3, itemHeight: 110))
                    : SingleChildScrollView(
                        child: AppEmptyState(
                          icon: LucideIcons.mapPin,
                          art: 'assets/art/obj_court.webp',
                    title: 'Tidak ada lapangan',
                          message: 'Coba kota atau kriteria filter lain.',
                          actionLabel: 'Reset Filter',
                          onAction: _reset,
                        ),
                      ))
                : RefreshIndicator(
                    onRefresh: () async {
                      APHaptics.medium();
                      await CatalogStore.instance.refreshCourts();
                    },
                    child: LayoutBuilder(
                      builder: (context, constraints) => _isGridView || constraints.maxWidth > 600
                          ? GridView.builder(
                              padding: const EdgeInsets.fromLTRB(20, 0, 8, 24),
                              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                                maxCrossAxisExtent: 380,
                                mainAxisSpacing: 12,
                                childAspectRatio: 1.15,
                              ),
                              itemCount: list.length,
                              itemBuilder: (_, i) => FeaturedCard(court: list[i], onTap: () => _openCourt(list[i])),
                            )
                          : ListView.builder(
                              padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                              itemCount: list.length + 1,
                              itemBuilder: (_, i) => i == 0
                                  ? const Padding(
                                      padding: EdgeInsets.only(bottom: 12),
                                      child: APPoster(
                                        height: 140,
                                        pop: 24,
                                        title: 'Pilih lapangan,',
                                        accent: 'gas main',
                                        image: 'assets/art/obj_court.webp',
                                        imageWidth: .48,
                                        circle: false,
                                      ),
                                    )
                                  : CourtRow(court: list[i - 1], onTap: () => _openCourt(list[i - 1])),
                            ),
                    ),
                  ),
          ),
        ]),
      ),
    );
  }
}

class _CityPicker extends StatefulWidget {
  final String? selected;
  const _CityPicker({this.selected});

  @override
  State<_CityPicker> createState() => _CityPickerState();
}

class _CityPickerState extends State<_CityPicker> {
  String _query = '';

  void _pick(String value) {
    FocusScope.of(context).unfocus();
    Navigator.pop(context, value);
  }

  Widget _option(String label, String value, bool selected) => ListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(label),
        trailing: selected ? const Icon(LucideIcons.check, color: APColors.blue) : null,
        onTap: () => _pick(value),
      );

  @override
  Widget build(BuildContext context) {
    final q = _query.trim().toLowerCase();
    final list = q.isEmpty ? cities : cities.where((c) => c.toLowerCase().contains(q)).toList();

    return APSheet(title: 'Pilih kota / wilayah', children: [
      TextField(
        onChanged: (v) => setState(() => _query = v),
        decoration: const InputDecoration(
          hintText: 'Cari kota...',
          prefixIcon: Icon(LucideIcons.search, size: 18, color: APColors.slate),
        ),
      ),
      const SizedBox(height: 8),
      _option('Semua Kota', '__ALL__', widget.selected == null),
      for (final c in list) _option(c, c, widget.selected == c),
    ]);
  }
}
