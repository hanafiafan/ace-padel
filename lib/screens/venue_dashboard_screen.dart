import 'package:flutter/material.dart';
import '../core/widgets/app_kit.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../data.dart';
import '../core/utils/ui.dart';
import '../services/api_service.dart';
import '../store.dart';

class VenueDashboardScreen extends StatefulWidget {
  const VenueDashboardScreen({super.key});

  @override
  State<VenueDashboardScreen> createState() => _VenueDashboardScreenState();
}

class _VenueDashboardScreenState extends State<VenueDashboardScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _codeController = TextEditingController();

  OwnerStore get _o => OwnerStore.instance;
  Court get _selectedCourt => _o.selected!;
  DateTime get _selectedDate => _o.date;

  // Ticket verification state
  bool _isVerifying = false;
  Booking? _verifiedBooking;
  String? _verificationMessage;
  bool _verificationSuccess = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _o.init(); // /owner/courts, /owner/stats, /owner/schedule, /owner/bookings
  }

  @override
  void dispose() {
    _tabController.dispose();
    _codeController.dispose();
    super.dispose();
  }

  void _verifyTicket(String code) async {
    final clean = code.trim().toUpperCase();
    if (clean.isEmpty) {
      showInfo(context, 'Masukkan kode booking terlebih dahulu.');
      return;
    }

    setState(() {
      _isVerifying = true;
      _verifiedBooking = null;
      _verificationMessage = null;
    });

    final r = await _o.verify(clean);
    if (!mounted) return;
    setState(() {
      _isVerifying = false;
      _verifiedBooking = r.booking;
      _verificationSuccess = r.valid;
      _verificationMessage = r.message;
    });
  }

  Future<void> _confirmCheckIn(Booking booking) async {
    try {
      final msg = await _o.checkIn(booking.id);
      if (!mounted) return;
      setState(() {
        _verifiedBooking = booking.copyWith(status: 'Check-in Selesai');
        _verificationMessage = msg;
      });
      showInfo(context, 'Check-in selesai untuk booking #${booking.id}!');
    } on ApiException catch (e) {
      if (mounted) showError(context, e);
    }
  }

  void _showMaintenanceDialog(String slot) {
    var reason = 'Perawatan Rutin Lapangan';
    const reasons = [
      'Perawatan Rutin Lapangan',
      'Pembersihan Kaca & Net',
      'Event / Turnamen Internal',
      'Perbaikan Karpet Rumput',
    ];
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialog) => AlertDialog(
          title: Text('Tutup Slot $slot?'),
          content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Slot $slot pada ${_formatDateShort(_selectedDate)} akan ditutup untuk reservasi umum.',
                style: APText.muted),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: reason,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Alasan penutupan'),
              items: [
                for (final r in reasons) DropdownMenuItem(value: r, child: Text(r, overflow: TextOverflow.ellipsis)),
              ],
              onChanged: (v) => setDialog(() => reason = v ?? reason),
            ),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
            TextButton(
              onPressed: () async {
                Navigator.pop(ctx);
                try {
                  await _o.toggleSlot(slot, block: true, reason: reason);
                  if (mounted) showInfo(this.context, 'Slot $slot berhasil ditutup untuk $reason.');
                } on ApiException catch (e) {
                  if (mounted) showError(this.context, e);
                }
              },
              child: const Text('Tutup Slot'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _unblockSlot(String slot) async {
    try {
      await _o.toggleSlot(slot, block: false);
      if (mounted) showInfo(context, 'Slot $slot dibuka kembali untuk umum.');
    } on ApiException catch (e) {
      if (mounted) showError(context, e);
    }
  }

  /// Walk-in / manual booking by the cashier.
  void _showWalkInDialog(String slot) {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Booking Walk-in $slot'),
        content: TextField(controller: ctrl, decoration: const InputDecoration(labelText: 'Nama pelanggan')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              try {
                await _o.manualBooking(slot, ctrl.text.trim().isEmpty ? 'Tamu' : ctrl.text.trim());
                if (mounted) showInfo(context, 'Booking walk-in $slot dibuat.');
              } on ApiException catch (e) {
                if (mounted) showError(context, e);
              }
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: const Text('Portal Pengelola'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Mode Pemain')),
          const SizedBox(width: 8),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: const [Tab(text: 'Validasi'), Tab(text: 'Jadwal'), Tab(text: 'Laporan')],
        ),
      ),
      body: AnimatedBuilder(
        animation: _o,
        builder: (context, _) {
          if (_o.selected == null) {
            if (_o.isLoading) return const Center(child: CircularProgressIndicator());
            return AppEmptyState(
              icon: LucideIcons.store,
              title: 'Belum ada lapangan',
              message: _o.error ?? 'Belum ada lapangan yang terdaftar atas akun Anda.',
              actionLabel: 'Muat ulang',
              onAction: _o.init,
            );
          }
          return TabBarView(
            controller: _tabController,
            children: [_buildValidationTab(), _buildScheduleTab(), _buildReportTab()],
          );
        },
      ),
    );
  }

  Widget _tab(List<Widget> children) => RefreshIndicator(
        onRefresh: _o.refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(20),
          children: [_venuePicker(), const SizedBox(height: 12), ...children],
        ),
      );

  Widget _venuePicker() => DropdownButtonFormField<Court>(
        key: ValueKey(_selectedCourt.id),
        initialValue: _o.ownCourts.where((c) => c.id == _selectedCourt.id).firstOrNull,
        isExpanded: true,
        decoration: const InputDecoration(labelText: 'Lapangan', prefixIcon: Icon(LucideIcons.store, size: 20)),
        items: [
          for (final c in _o.ownCourts)
            DropdownMenuItem(value: c, child: Text('${c.name} • ${c.venue}', overflow: TextOverflow.ellipsis)),
        ],
        onChanged: (c) {
          if (c != null) _o.select(c);
        },
      );

  // ================= TAB 1: VALIDASI TIKET ================= //
  Widget _buildValidationTab() {
    final waiting = _o.courtBookings.where((b) => b.status == 'Terkonfirmasi').take(2).toList();
    final done = _o.courtBookings.where((b) => b.isCheckedIn).toList();
    return _tab([
      APCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('Cek tiket masuk', style: APText.section),
          const SizedBox(height: 4),
          const Text('Ketik kode booking yang tertera di e-ticket pemain.', style: APText.muted),
          const SizedBox(height: 12),
          TextField(
            controller: _codeController,
            textCapitalization: TextCapitalization.characters,
            onSubmitted: _verifyTicket,
            decoration: InputDecoration(
              labelText: 'Kode booking',
              hintText: 'Contoh: ACE-C1-1800',
              suffixIcon: IconButton(
                  tooltip: 'Hapus', icon: const Icon(LucideIcons.x, size: 18), onPressed: _codeController.clear),
            ),
          ),
          const SizedBox(height: 10),
          AppButton(label: 'Cek Tiket', isLoading: _isVerifying, onPressed: () => _verifyTicket(_codeController.text)),
          if (waiting.isNotEmpty) ...[
            const SizedBox(height: 12),
            const Text('Menunggu check-in', style: APText.muted),
            Wrap(spacing: 8, children: [
              for (final b in waiting)
                APChip(b.id, onTap: () {
                  _codeController.text = b.id;
                  _verifyTicket(b.id);
                }),
            ]),
          ],
        ]),
      ),
      if (_verificationMessage != null) ...[const SizedBox(height: 12), _buildVerificationCard()],
      const SizedBox(height: 12),
      SectionHeader('Sudah check-in (${done.length})'),
      if (done.isEmpty)
        const Text('Belum ada pemain yang check-in.', style: APText.muted)
      else
        APCard(
          padding: EdgeInsets.zero,
          child: Column(children: [
            for (final b in done)
              ListTile(
                leading: const Icon(LucideIcons.circleCheck, color: APColors.success),
                title: Text(b.id),
                subtitle: Text('Slot ${b.slot} WIB • ${b.paymentMethod}'),
              ),
          ]),
        ),
    ]);
  }

  Widget _buildVerificationCard() {
    final b = _verifiedBooking;
    final checkedIn = b?.isCheckedIn ?? false;
    final cancelled = b?.status == 'Dibatalkan';
    final ok = _verificationSuccess && !cancelled;
    return APCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Align(
          alignment: Alignment.centerLeft,
          child: APTag(
            checkedIn ? 'Sudah check-in' : (ok ? 'Tiket valid' : 'Tidak valid'),
            tone: checkedIn ? APTone.blue : (ok ? APTone.success : APTone.danger),
          ),
        ),
        const SizedBox(height: 8),
        Text(_verificationMessage ?? '', style: APText.title),
        if (b != null) ...[
          const Divider(height: 24),
          APKeyValue('Kode tiket', b.id),
          APKeyValue('Lapangan', '${b.court.name} (${b.court.venue})'),
          APKeyValue('Jadwal main', '${_formatDateShort(b.date)} | ${b.slot} WIB'),
          APKeyValue('Metode bayar', b.paymentMethod),
          APKeyValue('Total biaya', 'Rp${b.finalPrice}.000', strong: true),
          APKeyValue('Status', b.status),
          if (!checkedIn && ok) ...[
            const SizedBox(height: 12),
            AppButton(label: 'Konfirmasi check-in', icon: LucideIcons.userCheck, onPressed: () => _confirmCheckIn(b)),
          ],
        ],
      ]),
    );
  }

  // ================= TAB 2: JADWAL & SLOT ================= //
  Widget _buildScheduleTab() {
    final now = DateTime.now();
    return _tab([
      APChipRow(
        padding: EdgeInsets.zero,
        children: [
          for (var i = 0; i < 7; i++)
            () {
              final d = now.add(Duration(days: i));
              final label = i == 0 ? 'Hari Ini' : (i == 1 ? 'Besok' : _dayName(d.weekday));
              return APChip('$label ${d.day} ${_monthName(d.month)}',
                  selected: DateUtils.isSameDay(_selectedDate, d), onTap: () => _o.setDate(d));
            }(),
        ],
      ),
      const SizedBox(height: 8),
      for (final slot in allSlots) _buildSlotCard(slot, _o.schedule[slot]),
    ]);
  }

  Widget _buildSlotCard(String slot, Booking? booking) {
    final maintenance = booking?.isMaintenance ?? false;
    final booked = booking != null && !maintenance;
    final (String status, APTone tone) = maintenance
        ? ('Ditutup', APTone.warning)
        : booked
            ? (booking.isCheckedIn ? 'Sudah check-in' : booking.status, APTone.blue)
            : ('Tersedia', APTone.success);

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: APCard(
        padding: const EdgeInsets.fromLTRB(16, 10, 8, 10),
        child: Row(children: [
          SizedBox(width: 56, child: Text(slot, style: APText.section)),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              APTag(status, tone: tone),
              const SizedBox(height: 4),
              Text(
                booked
                    ? 'ID: ${booking.id} • ${booking.paymentMethod}'
                    : (maintenance ? 'Perawatan lapangan' : 'Tarif: Rp${_selectedCourt.pricePerHour}.000'),
                style: APText.muted,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ]),
          ),
          if (booking == null) ...[
            IconButton(
                tooltip: 'Booking walk-in',
                onPressed: () => _showWalkInDialog(slot),
                icon: const Icon(LucideIcons.userPlus, size: 20, color: APColors.blue)),
            IconButton(
                tooltip: 'Tutup slot',
                onPressed: () => _showMaintenanceDialog(slot),
                icon: const Icon(LucideIcons.wrench, size: 20, color: APColors.slate)),
          ] else if (maintenance)
            TextButton(onPressed: () => _unblockSlot(slot), child: const Text('Buka Slot'))
          else if (!booking.isCheckedIn)
            TextButton(
              onPressed: () {
                _codeController.text = booking.id;
                _tabController.animateTo(0);
                _verifyTicket(booking.id);
              },
              child: const Text('Check-in'),
            ),
        ]),
      ),
    );
  }

  // ================= TAB 3: LAPORAN ================= //
  Widget _buildReportTab() {
    final stats = _o.courtStats();
    final total = stats['totalBookings'] as int? ?? 0;
    final checkedIn = stats['checkedInCount'] as int? ?? 0;
    final revenue = stats['estimatedRevenue'] as int? ?? 0;
    final pay = (stats['paymentCounts'] as Map?)?.cast<String, int>() ?? const <String, int>{};
    final payTotal = pay.values.fold<int>(0, (a, b) => a + b);
    final rows = pay.entries.toList()..sort((a, b) => b.value.compareTo(a.value));

    return _tab([
      APCard(
        color: APColors.navy,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Estimasi pendapatan venue', style: APText.muted.copyWith(color: Colors.white70)),
          Text(revenue == 0 ? 'Rp0' : 'Rp$revenue.000', style: APText.pageTitle.copyWith(color: APColors.lime)),
          Text('Berdasarkan sesi booking aktif dan selesai di lapangan ini.',
              style: APText.muted.copyWith(color: Colors.white70)),
        ]),
      ),
      const SizedBox(height: 12),
      APCard(
        child: Row(children: [
          Expanded(child: APStat('$total', 'Total reservasi')),
          Expanded(child: APStat('$checkedIn', 'Check-in selesai')),
        ]),
      ),
      const SizedBox(height: 12),
      APCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const Text('Metode pembayaran pemain', style: APText.title),
          const SizedBox(height: 10),
          if (payTotal == 0) const Text('Belum ada transaksi untuk venue ini.', style: APText.muted),
          if (payTotal > 0)
            for (final e in rows) ...[
              APKeyValue(e.key, '${(e.value * 100 / payTotal).round()}%'),
              LinearProgressIndicator(value: e.value / payTotal, minHeight: 6, borderRadius: BorderRadius.circular(4)),
              const SizedBox(height: 8),
            ],
        ]),
      ),
    ]);
  }

  String _formatDateShort(DateTime d) {
    return '${d.day} ${_monthName(d.month)} ${d.year}';
  }

  String _dayName(int weekday) {
    switch (weekday) {
      case 1:
        return 'Sen';
      case 2:
        return 'Sel';
      case 3:
        return 'Rab';
      case 4:
        return 'Kam';
      case 5:
        return 'Jum';
      case 6:
        return 'Sab';
      default:
        return 'Min';
    }
  }

  String _monthName(int m) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des'
    ];
    return months[m - 1];
  }
}
