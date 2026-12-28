import 'package:flutter/material.dart';
import '../core/widgets/ap_banners.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../core/widgets/ap_decor.dart';
import '../core/widgets/responsive_container.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../core/utils/ui.dart';
import '../core/widgets/app_kit.dart';
import '../data.dart';
import '../services/api_service.dart';
import '../store.dart';
import '../main.dart' show tabIndex;
import 'doku_payment_sheet.dart';
import 'ticket_screen.dart';

class ConfirmScreen extends StatefulWidget {
  final Court court;
  final DateTime date;
  final String slot;
  final int durationMinutes;
  const ConfirmScreen({
    super.key,
    required this.court,
    required this.date,
    required this.slot,
    this.durationMinutes = 60,
  });

  @override
  State<ConfirmScreen> createState() => _ConfirmScreenState();
}

class _ConfirmScreenState extends State<ConfirmScreen> {
  bool _done = false;
  String _selectedPayment = PaymentPrefStore.instance.method;
  Voucher? _appliedVoucher;
  Booking? _createdBooking;
  final Map<String, int> _selectedAddOns = {};
  String _gearCategory = 'Semua';

  int get _addOnsTotal {
    int total = 0;
    for (final entry in _selectedAddOns.entries) {
      if (entry.value > 0) {
        final item = equipmentAddOns.firstWhere(
          (e) => e.id == entry.key,
          orElse: () => equipmentAddOns.first,
        );
        total += item.price * entry.value;
      }
    }
    return total;
  }

  int get _baseCourtPrice =>
      (widget.court.pricePerHour * widget.durationMinutes / 60).round();

  int get _discountAmount =>
      _appliedVoucher?.calculateDiscount(_baseCourtPrice) ?? 0;

  int get _finalTotal =>
      (_baseCourtPrice + _addOnsTotal - _discountAmount).clamp(0, 999999);

  final List<Map<String, dynamic>> _paymentOptions = [
    {
      'id': 'Bayar di tempat',
      'title': 'Bayar di Venue',
      'subtitle': 'Bayar tunai/kartu di meja resepsionis',
      'icon': LucideIcons.banknote,
    },
    {
      'id': 'QRIS Instant',
      'title': 'QRIS Instant Pay',
      'subtitle': 'BCA, GoPay, OVO, ShopeePay, Dana',
      'icon': LucideIcons.qrCode,
    },
    {
      'id': 'BCA Virtual Account',
      'title': 'BCA Virtual Account',
      'subtitle': 'Transfer otomatis via m-BCA / ATM',
      'icon': LucideIcons.landmark,
    },
    {
      'id': 'Mandiri Virtual Account',
      'title': 'Mandiri Virtual Account',
      'subtitle': 'Transfer instan Livin by Mandiri',
      'icon': LucideIcons.wallet,
    },
  ];

  bool _submitting = false;

  /// Server-side add-on ids, repeated by quantity (server prices them).
  List<String> get _addOnIds => [
        for (final e in _selectedAddOns.entries)
          for (var i = 0; i < e.value; i++) e.key,
      ];

  /// POST /bookings. Returns null on failure (message already shown).
  Future<Booking?> _createBooking() async {
    if (_submitting) return null;
    if (!requireLogin(context, 'memesan lapangan')) return null;
    setState(() => _submitting = true);
    try {
      return await BookingStore.instance.book(
        widget.court,
        widget.date,
        widget.slot,
        paymentMethod: _selectedPayment,
        voucherCode: _appliedVoucher?.code,
        addOnIds: _addOnIds,
      );
    } on ApiException catch (e) {
      if (!mounted) return null;
      if (e.isConflict) {
        showInfo(context, 'Slot itu baru saja dipesan pemain lain. Silakan pilih jam lain.');
        Navigator.pop(context); // kembali ke pilih jam (slot sudah di-refresh)
      } else {
        showError(context, e);
      }
      return null;
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  void _finish(Booking b) {
    setState(() {
      _createdBooking = b;
      _done = true;
    });
  }

  /// Pay-at-venue: create the booking directly.
  Future<void> _confirm() async {
    final b = await _createBooking();
    if (b != null && mounted) _finish(b);
  }

  /// Simulated gateway callback for online methods.
  Future<void> _payNow(Booking b) async {
    try {
      final paid = await BookingStore.instance.pay(b);
      if (mounted) _finish(paid);
    } on ApiException catch (e) {
      if (mounted) showError(context, e);
    }
  }

  /// Dismissing the payment sheet cancels the unpaid booking so the slot reopens.
  Future<void> _abandon(Booking b) async {
    try {
      await BookingStore.instance.cancel(b);
    } on ApiException catch (_) {}
  }

  /// POST /vouchers/validate (server is authoritative). Returns true if applied.
  Future<bool> _applyVoucher(String code) async {
    try {
      final (v, _) = await CatalogStore.instance.validateVoucher(code, _baseCourtPrice);
      if (!mounted) return false;
      setState(() => _appliedVoucher = v);
      showInfo(context, 'Voucher ${v.code} berhasil dipasang!');
      return true;
    } on ApiException catch (e) {
      if (mounted) showError(context, e);
      return false;
    }
  }

  void _showVoucherPicker() {
    final codeCtrl = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => APSheet(title: 'Gunakan voucher promo', children: [
        Row(children: [
          Expanded(
            child: TextField(
              controller: codeCtrl,
              textCapitalization: TextCapitalization.characters,
              decoration: const InputDecoration(
                hintText: 'Masukkan kode promo',
                prefixIcon: Icon(LucideIcons.tag, size: 18, color: APColors.slate),
              ),
            ),
          ),
          const SizedBox(width: 10),
          AppButton(
            label: 'Pakai',
            onPressed: () async {
              final typed = codeCtrl.text.trim().toUpperCase();
              if (typed.isEmpty) return;
              if (await _applyVoucher(typed) && ctx.mounted) Navigator.pop(ctx);
            },
          ),
        ]),
        const SizedBox(height: 16),
        const Text('Voucher tersedia untukmu', style: APText.muted),
        const SizedBox(height: 8),
        for (final v in CatalogStore.instance.vouchers)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: APCard(
              selected: _appliedVoucher?.code == v.code,
              padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
              child: Row(children: [
                const Icon(LucideIcons.ticket, size: 22, color: APColors.blue),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Wrap(spacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
                      Text(v.code, style: APText.title),
                      APTag('Hemat Rp${v.calculateDiscount(_baseCourtPrice)}k', tone: APTone.success),
                    ]),
                    const SizedBox(height: 4),
                    Text(v.description, style: APText.muted),
                  ]),
                ),
                TextButton(
                  style: _appliedVoucher?.code == v.code ? TextButton.styleFrom(foregroundColor: APColors.danger) : null,
                  onPressed: () async {
                    if (_appliedVoucher?.code == v.code) {
                      setState(() => _appliedVoucher = null);
                      Navigator.pop(ctx);
                    } else if (await _applyVoucher(v.code) && ctx.mounted) {
                      Navigator.pop(ctx);
                    }
                  },
                  child: Text(_appliedVoucher?.code == v.code ? 'Lepas' : 'Gunakan'),
                ),
              ]),
            ),
          ),
      ]),
    );
  }

  void _showPaymentPicker() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => APSheet(title: 'Pilih metode pembayaran', children: [
        for (final opt in _paymentOptions)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: APCard(
              selected: _selectedPayment == opt['id'],
              padding: EdgeInsets.zero,
              onTap: () {
                setState(() => _selectedPayment = opt['id'] as String);
                Navigator.pop(ctx);
              },
              child: ListTile(
                leading: Icon(opt['icon'] as IconData, color: APColors.blue),
                title: Text(opt['title'] as String),
                subtitle: Text(opt['subtitle'] as String),
                trailing: Icon(
                  _selectedPayment == opt['id'] ? LucideIcons.circleDot : LucideIcons.circle,
                  size: 20,
                  color: _selectedPayment == opt['id'] ? APColors.blue : APColors.slate,
                ),
              ),
            ),
          ),
      ]),
    );
  }

  Future<void> _handlePaymentFlow() async {
    if (_selectedPayment == 'Bayar di tempat') {
      await _confirm();
      return;
    }
    // Online: reserve the slot first (status Menunggu) to get the VA / QRIS reference.
    final b = await _createBooking();
    if (b == null || !mounted) return;
    if (await ApiService.instance.getPaymentProvider() == 'doku') {
      if (!mounted) return;
      final paid = await showDokuPaymentSheet(context, b);
      if (paid != null && mounted) _finish(paid);
      return;
    }
    if (!mounted) return;
    if (_selectedPayment == 'QRIS Instant') {
      _showQrisSheet(b);
    } else {
      _showVaSheet(b);
    }
  }

  /// Lembar simulasi gateway (QRIS / VA). Menutupnya lewat "Batalkan" membatalkan booking.
  void _showGatewaySheet(Booking b, {required String title, required List<Widget> body, required String payLabel}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      isDismissible: false,
      enableDrag: false,
      builder: (ctx) => APSheet(title: title, children: [
        ...body,
        const SizedBox(height: 20),
        AppButton(
          label: payLabel,
          onPressed: () {
            Navigator.pop(ctx);
            _payNow(b);
          },
        ),
        TextButton(
          onPressed: () {
            Navigator.pop(ctx);
            _abandon(b);
          },
          style: TextButton.styleFrom(foregroundColor: APColors.slate),
          child: const Text('Batalkan Pembayaran'),
        ),
      ]),
    );
  }

  void _showQrisSheet(Booking b) {
    _showGatewaySheet(b, title: 'QRIS', payLabel: 'Simulasikan Pembayaran', body: [
      Text('${widget.court.venue} • Ace Padel', textAlign: TextAlign.center, style: APText.muted),
      Text('Rp${b.finalPrice}.000', textAlign: TextAlign.center, style: APText.price.copyWith(fontSize: 30)),
      const SizedBox(height: 16),
      Center(
        child: APCard(
          child: Stack(alignment: Alignment.center, children: [
            CustomPaint(size: const Size(180, 180), painter: _QrisPatternPainter()),
            const CircleAvatar(radius: 24, backgroundColor: Colors.white, child: APRacketIcon(color: APColors.blue, size: 28)),
          ]),
        ),
      ),
      const SizedBox(height: 12),
      Text(
        b.paymentExpiresAt != null
            ? 'Selesaikan pembayaran sebelum ${DateFormat('HH:mm').format(b.paymentExpiresAt!)}'
            : 'Selesaikan pembayaran dalam 15 menit',
        textAlign: TextAlign.center,
        style: APText.title,
      ),
      SelectableText(b.paymentRef ?? '', textAlign: TextAlign.center, style: APText.muted.copyWith(fontFamily: 'monospace')),
      const SizedBox(height: 6),
      const Text('Scan menggunakan BCA Mobile, GoPay, OVO, ShopeePay, Dana, atau LinkAja',
          textAlign: TextAlign.center, style: APText.muted),
    ]);
  }

  void _showVaSheet(Booking b) {
    final vaNumber = RegExp(r'.{1,4}').allMatches(b.paymentRef ?? '').map((m) => m.group(0)).join(' ');
    final bankName = _selectedPayment.contains('BCA') ? 'BCA Virtual Account' : 'Mandiri Virtual Account';

    _showGatewaySheet(b, title: bankName, payLabel: 'Simulasikan Transfer', body: [
      APCard(
        color: APColors.cloud,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const Text('Nomor Virtual Account', style: APText.muted),
          Row(children: [
            Expanded(
              child: Text(vaNumber, style: APText.title.copyWith(fontFamily: 'monospace', fontSize: 18)),
            ),
            TextButton.icon(
              onPressed: () {
                Clipboard.setData(ClipboardData(text: vaNumber.replaceAll(' ', '')));
                showInfo(context, 'Nomor VA berhasil disalin!');
              },
              icon: const Icon(LucideIcons.copy, size: 14),
              label: const Text('Salin'),
            ),
          ]),
          const Divider(height: 16),
          APKeyValue('Total Tagihan', 'Rp${b.finalPrice}.000', strong: true),
        ]),
      ),
      const SizedBox(height: 14),
      const Text('Petunjuk transfer', style: APText.title),
      const SizedBox(height: 4),
      const Text(
          '1. Buka aplikasi m-Banking atau ATM Anda\n2. Pilih menu Transfer > Virtual Account\n3. Masukkan nomor VA di atas lalu pastikan nama tertera "Ace Padel"\n4. Konfirmasi transaksi',
          style: APText.muted),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final payAtVenue = _selectedPayment == 'Bayar di tempat';
    return ResponsiveContainer(
      child: Scaffold(
        appBar: AppBar(
          titleSpacing: _done ? 20 : 0,
          title: Text(_done ? 'Booking Berhasil' : 'Konfirmasi Reservasi'),
          automaticallyImplyLeading: !_done,
        ),
        body: _done ? _success() : _summary(),
        bottomNavigationBar: _done
            ? null
            : APBottomBar(
                child: AppButton(
                  label: payAtVenue ? 'Konfirmasi Booking Sekarang' : 'Lanjut ke Pembayaran',
                  isLoading: _submitting,
                  onPressed: _handlePaymentFlow,
                ),
              ),
      ),
    );
  }

  Widget _courtCard() {
    final c = widget.court;
    return APCard(
      padding: const EdgeInsets.all(12),
      child: Row(children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(APRadius.control),
          child: apImg(
            c.image,
            fallbackUrl: c.imageUrl,
            width: 72,
            height: 72,
            errorBuilder: (_, __, ___) =>
                const SizedBox(width: 72, height: 72, child: ColoredBox(color: APColors.navy)),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(c.name, style: APText.section),
            Text('${c.venue} • ${c.area}', style: APText.muted),
          ]),
        ),
      ]),
    );
  }

  Widget _gearTile(EquipmentAddOn item) {
    final count = _selectedAddOns[item.id] ?? 0;
    Widget glyph() => Center(child: APGlyph(item.icon, size: 26, color: APColors.blue));
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: APCard(
        selected: count > 0,
        padding: const EdgeInsets.fromLTRB(10, 10, 4, 10),
        child: Row(children: [
          Container(
            width: 56,
            height: 56,
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(APRadius.control)),
            child: item.image.isEmpty
                ? glyph()
                : Image.asset(item.image, fit: BoxFit.contain, errorBuilder: (_, __, ___) => glyph()),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(item.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: APText.title.copyWith(fontSize: 13.5)),
              Text('${item.brand} • +Rp${item.price}.000', maxLines: 1, overflow: TextOverflow.ellipsis, style: APText.muted),
            ]),
          ),
          IconButton(
            tooltip: 'Kurangi ${item.name}',
            icon: const Icon(LucideIcons.minus, size: 16),
            onPressed: count > 0 ? () => setState(() => _selectedAddOns[item.id] = count - 1) : null,
          ),
          Text('$count', style: APText.title),
          IconButton(
            tooltip: 'Tambah ${item.name}',
            icon: const Icon(LucideIcons.plus, size: 16, color: APColors.blue),
            onPressed: () => setState(() => _selectedAddOns[item.id] = count + 1),
          ),
        ]),
      ),
    );
  }

  // ---- Ringkasan sebelum konfirmasi ----
  Widget _summary() {
    int countOf(String category) => equipmentAddOns.where((e) => e.category == category).length;
    final categories = {
      'Semua': 'Semua gear',
      'racket': 'Raket pro (${countOf('racket')})',
      'balls': 'Bola resmi (${countOf('balls')})',
      'refreshment': 'Refreshment',
    };
    const gap = SizedBox(height: 12);
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      children: [
        _courtCard(),
        gap,
        APCard(
          child: Column(children: [
            APKeyValue('Tanggal', DateFormat('EEE, d MMM yyyy').format(widget.date)),
            APKeyValue('Jam', '${widget.slot} – ${_plusOneHour(widget.slot)}'),
            APKeyValue('Lokasi', widget.court.area),
          ]),
        ),
        gap,
        APMenu(children: [
          APMenuTile(
            icon: LucideIcons.banknote,
            title: 'Pembayaran',
            subtitle: _selectedPayment,
            onTap: _showPaymentPicker,
          ),
          APMenuTile(
            icon: LucideIcons.tag,
            title: 'Voucher Promo',
            subtitle: _appliedVoucher == null ? 'Pilih voucher' : '${_appliedVoucher!.code} (-Rp${_discountAmount}k)',
            trailing: _appliedVoucher == null
                ? null
                : IconButton(
                    tooltip: 'Lepas voucher',
                    icon: const Icon(LucideIcons.x, size: 18),
                    onPressed: () => setState(() => _appliedVoucher = null),
                  ),
            onTap: _showVoucherPicker,
          ),
        ]),
        gap,
        const SectionHeader('Sewa perlengkapan'),
        const Text('Sewa raket dan bola di venue (opsional)', style: APText.muted),
        const SizedBox(height: 4),
        APChipRow(children: [
          for (final e in categories.entries)
            APChip(e.value, selected: _gearCategory == e.key, onTap: () => setState(() => _gearCategory = e.key)),
        ]),
        for (final item in equipmentAddOns)
          if (_gearCategory == 'Semua' || item.category == _gearCategory) _gearTile(item),
        gap,
        const SectionHeader('Rincian pembayaran'),
        APCard(
          child: Column(children: [
            APKeyValue('Harga sewa (${widget.durationMinutes} mnt)', 'Rp${_baseCourtPrice}k'),
            if (_addOnsTotal > 0) APKeyValue('Perlengkapan tambahan', '+Rp${_addOnsTotal}k'),
            if (_discountAmount > 0)
              APKeyValue('Diskon voucher promo', '-Rp${_discountAmount}k', color: APColors.success),
            const APKeyValue('Biaya layanan aplikasi', 'Gratis', color: APColors.success),
            const Divider(height: 20),
            APKeyValue('Total Pembayaran', 'Rp${_finalTotal}k', strong: true),
          ]),
        ),
      ],
    );
  }

  // ---- State sukses ----
  Widget _success() {
    final b = _createdBooking;
    void goTo(int tab) {
      tabIndex.value = tab;
      Navigator.popUntil(context, (r) => r.isFirst);
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
      children: [
        Image.asset('assets/art/aktor_tos.webp', height: 230, fit: BoxFit.contain, excludeFromSemantics: true),
        const SizedBox(height: 20),
        Text('Booking berhasil!', textAlign: TextAlign.center, style: APText.pageTitle),
        const SizedBox(height: 4),
        Text(
          (b?.isPaid ?? false) ? 'Reservasi dikonfirmasi dan pembayaran lunas.' : 'Reservasi Anda telah dikonfirmasi oleh sistem.',
          textAlign: TextAlign.center,
          style: APText.muted,
        ),
        const SizedBox(height: 20),
        _courtCard(),
        const SizedBox(height: 12),
        APCard(
          child: Column(children: [
            APKeyValue('Tanggal Main', DateFormat('EEEE, d MMM yyyy').format(widget.date)),
            APKeyValue('Waktu Slot', '${widget.slot} WIB (1 jam)'),
            APKeyValue('Metode Pembayaran', _selectedPayment),
            if (b != null) APKeyValue('Kode Reservasi', b.id, color: APColors.blue),
            const Divider(height: 20),
            APKeyValue('Total Biaya', 'Rp${b?.finalPrice ?? _finalTotal}k', strong: true),
          ]),
        ),
        const SizedBox(height: 20),
        if (b != null) ...[
          AppButton(
            label: 'Lihat E-Ticket & QR',
            icon: LucideIcons.qrCode,
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => TicketScreen(booking: b))),
          ),
          const SizedBox(height: 10),
        ],
        AppButton(label: 'Lihat Booking Saya', variant: AppButtonVariant.outline, onPressed: () => goTo(3)),
        TextButton(onPressed: () => goTo(0), child: const Text('Kembali ke Beranda')),
      ],
    );
  }

  static String _plusOneHour(String slot) {
    final h = int.parse(slot.split(':').first);
    return '${(h + 1).toString().padLeft(2, '0')}:00';
  }
}

class _QrisPatternPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paintDark = Paint()..color = const Color(0xFF151C4E);
    final paintLight = Paint()..color = Colors.white;

    const gridSize = 21;
    final cellSize = size.width / gridSize;

    // Helper to draw a finder pattern at (gx, gy)
    void drawFinder(int gx, int gy) {
      // 7x7 dark outer
      canvas.drawRect(
        Rect.fromLTWH(gx * cellSize, gy * cellSize, 7 * cellSize, 7 * cellSize),
        paintDark,
      );
      // 5x5 light inner
      canvas.drawRect(
        Rect.fromLTWH((gx + 1) * cellSize, (gy + 1) * cellSize, 5 * cellSize, 5 * cellSize),
        paintLight,
      );
      // 3x3 dark center
      canvas.drawRect(
        Rect.fromLTWH((gx + 2) * cellSize, (gy + 2) * cellSize, 3 * cellSize, 3 * cellSize),
        paintDark,
      );
    }

    drawFinder(0, 0); // Top left
    drawFinder(gridSize - 7, 0); // Top right
    drawFinder(0, gridSize - 7); // Bottom left

    // Deterministic pseudo pattern for remaining cells
    for (int y = 0; y < gridSize; y++) {
      for (int x = 0; x < gridSize; x++) {
        // Skip finder areas
        if ((x < 8 && y < 8) ||
            (x >= gridSize - 8 && y < 8) ||
            (x < 8 && y >= gridSize - 8)) {
          continue;
        }
        // Skip center logo area (around cell 8..12)
        if (x >= 8 && x <= 12 && y >= 8 && y <= 12) {
          continue;
        }
        // Pseudo pattern
        if (((x * 17 + y * 31 + (x ^ y)) % 7) < 3) {
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(x * cellSize + 0.5, y * cellSize + 0.5,
                  cellSize - 1, cellSize - 1),
              const Radius.circular(1.5),
            ),
            paintDark,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
