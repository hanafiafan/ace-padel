import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../core/utils/ui.dart';
import '../core/widgets/ap_banners.dart';
import '../core/widgets/ap_decor.dart';
import '../core/widgets/app_kit.dart';
import '../core/widgets/app_skeleton.dart';
import '../core/widgets/responsive_container.dart';
import '../data.dart';
import '../main.dart' show tabIndex;
import '../services/api_service.dart';
import '../store.dart';
import 'doku_payment_sheet.dart';
import 'ticket_screen.dart';

class BookingsScreen extends StatefulWidget {
  const BookingsScreen({super.key});

  @override
  State<BookingsScreen> createState() => _BookingsScreenState();
}

class _BookingsScreenState extends State<BookingsScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    if (UserStore.instance.isLoggedIn) BookingStore.instance.refresh();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Widget _list(List<Booking> items, {required bool isActive}) => RefreshIndicator(
        onRefresh: BookingStore.instance.refresh,
        child: ListView.separated(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          physics: const AlwaysScrollableScrollPhysics(),
          itemCount: items.length + (isActive ? 2 : 0),
          separatorBuilder: (_, __) => const SizedBox(height: 12),
          itemBuilder: (_, i) {
            if (isActive && i == 0) return _week(items);
            if (isActive && i == items.length + 1) {
              return const APCallout(title: 'Jangan telat', script: 'pemanasan dulu ya', image: 'assets/art/obj_stopwatch.webp', height: 110);
            }
            return _BookingCard(booking: items[isActive ? i - 1 : i], isActive: isActive);
          },
        ),
      );

  /// Jumlah sesi 7 hari ke depan.
  Widget _week(List<Booking> items) {
    final now = DateTime.now();
    return APCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('7 hari ke depan', style: APText.section),
        const SizedBox(height: 12),
        APBars([
          for (var i = 0; i < 7; i++)
            APBar(
              i == 0 ? 'Hari ini' : DateFormat('E d').format(DateTime(now.year, now.month, now.day + i)),
              items.where((b) => DateUtils.isSameDay(b.date, DateTime(now.year, now.month, now.day + i))).length,
              now: i == 0,
            ),
        ], height: 120),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ResponsiveContainer(
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Booking saya'),
          bottom: TabBar(
            controller: _tabController,
            tabs: const [Tab(text: 'Mendatang'), Tab(text: 'Riwayat')],
          ),
        ),
        body: AnimatedBuilder(
          animation: Listenable.merge([BookingStore.instance, UserStore.instance]),
          builder: (context, _) {
            final store = BookingStore.instance;
            final active = store.bookings;
            final history = store.history;
            if (!UserStore.instance.isLoggedIn) {
              return AppEmptyState(
                icon: LucideIcons.logIn,
                art: 'assets/art/aktor_santai.webp',
                    title: 'Masuk untuk melihat booking',
                message: 'Booking, tiket QR, dan riwayat Anda tersimpan di akun.',
                actionLabel: 'Masuk / Daftar',
                onAction: () => requireLogin(context, 'melihat booking Anda'),
              );
            }
            if (store.isLoading && active.isEmpty && history.isEmpty) {
              return const Padding(padding: EdgeInsets.all(20), child: AppSkeletonList(count: 3, itemHeight: 150));
            }
            if (store.error != null && active.isEmpty && history.isEmpty) {
              return AppEmptyState(
                icon: LucideIcons.wifiOff,
                title: 'Gagal memuat booking',
                message: store.error!,
                actionLabel: 'Coba lagi',
                onAction: store.refresh,
              );
            }

            return TabBarView(
              controller: _tabController,
              children: [
                active.isEmpty
                    ? AppEmptyState(
                        icon: LucideIcons.calendarX,
                        art: 'assets/art/aktor_hp.webp',
                    title: 'Belum ada booking aktif',
                        message: 'Pesan lapangan padel dari tab Home atau Courts.',
                        actionLabel: 'Cari Lapangan Sekarang',
                        onAction: () => tabIndex.value = 1,
                      )
                    : _list(active, isActive: true),
                history.isEmpty
                    ? const AppEmptyState(
                        icon: LucideIcons.history,
                        art: 'assets/art/obj_kalender.webp',
                    title: 'Belum ada riwayat booking',
                        message: 'Booking yang telah selesai atau dibatalkan akan muncul di sini.',
                      )
                    : _list(history, isActive: false),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _BookingCard extends StatelessWidget {
  final Booking booking;
  final bool isActive;

  const _BookingCard({required this.booking, required this.isActive});

  void _showCancelDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Batalkan reservasi?'),
        content: Text(
          'Apakah Anda yakin ingin membatalkan jadwal bermain di ${booking.court.name} pada ${DateFormat('d MMM yyyy').format(booking.date)} pukul ${booking.slot} WIB?\n\nSlot jam ini akan segera dibuka kembali untuk pemain lain.',
          style: APText.muted.copyWith(fontSize: 14),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Kembali')),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              try {
                await BookingStore.instance.cancel(booking);
                if (context.mounted) showInfo(context, 'Reservasi berhasil dibatalkan.');
              } on ApiException catch (e) {
                if (context.mounted) showError(context, e);
              }
            },
            style: TextButton.styleFrom(foregroundColor: APColors.danger),
            child: const Text('Ya, Batalkan'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = booking.court;
    final cancelled = booking.status == 'Dibatalkan';
    final pending = booking.isPendingPayment;

    return APCard(
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => TicketScreen(booking: booking))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          APTag(
            pending ? 'Menunggu Pembayaran' : booking.status,
            tone: cancelled ? APTone.danger : (pending ? APTone.warning : APTone.success),
            icon: cancelled ? LucideIcons.circleX : (pending ? LucideIcons.clock : LucideIcons.circleCheck),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(booking.id,
                textAlign: TextAlign.right,
                overflow: TextOverflow.ellipsis,
                style: APText.muted.copyWith(fontFamily: 'monospace', fontSize: 11)),
          ),
        ]),
        const SizedBox(height: 12),
        Row(children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(APRadius.control),
            child: apImg(
              c.image,
              fallbackUrl: c.imageUrl,
              width: 64,
              height: 64,
              errorBuilder: (_, __, ___) => const SizedBox(
                width: 64,
                height: 64,
                child: ColoredBox(color: APColors.navy, child: Center(child: APRacketIcon(color: Colors.white, size: 24))),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(c.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: APText.title),
              Text('${c.venue} • ${c.area}', maxLines: 1, overflow: TextOverflow.ellipsis, style: APText.muted),
              const SizedBox(height: 4),
              Text(
                'Rp${booking.finalPrice}k • ${booking.paymentMethod}${booking.addOns.isNotEmpty ? ' • ${booking.addOns.length} add-on' : ''}',
                style: APText.muted.copyWith(color: APColors.blue, fontWeight: FontWeight.w700),
              ),
            ]),
          ),
        ]),
        const Divider(height: 24),
        Row(children: [
          const Icon(LucideIcons.calendar, size: 14, color: APColors.slate),
          const SizedBox(width: 6),
          Text(DateFormat('EEE, d MMM yyyy').format(booking.date), style: APText.muted.copyWith(color: APColors.ink)),
          const SizedBox(width: 14),
          const Icon(LucideIcons.clock, size: 14, color: APColors.slate),
          const SizedBox(width: 6),
          Text('${booking.slot} WIB', style: APText.muted.copyWith(color: APColors.ink)),
        ]),
        const SizedBox(height: 4),
        Wrap(alignment: WrapAlignment.end, crossAxisAlignment: WrapCrossAlignment.center, spacing: 4, children: [
          if (isActive && pending)
            TextButton(onPressed: () => showPendingPaymentDialog(context, booking), child: const Text('Bayar')),
          if (isActive)
            TextButton(
              onPressed: () => _showCancelDialog(context),
              style: TextButton.styleFrom(foregroundColor: APColors.danger),
              child: const Text('Batalkan'),
            ),
          TextButton.icon(
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => TicketScreen(booking: booking))),
            icon: const Icon(LucideIcons.qrCode, size: 16),
            label: const Text('Lihat E-Tiket'),
          ),
        ]),
      ]),
    );
  }
}

/// Shows the VA number / QRIS reference for an unpaid online booking and lets
/// the (simulated) gateway confirm it via POST /bookings/:id/pay.
Future<void> showPendingPaymentDialog(BuildContext context, Booking b) async {
  final doku = await ApiService.instance.getPaymentProvider() == 'doku';
  if (!context.mounted) return;
  showDialog(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(b.paymentMethod),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Total tagihan: Rp${b.finalPrice}.000', style: APText.title),
          const SizedBox(height: 10),
          if (doku)
            const Text('Bayar lewat halaman DOKU (QRIS / Virtual Account).', style: APText.muted)
          else ...[
            Text(b.paymentMethod.contains('QRIS') ? 'Kode QRIS' : 'Nomor Virtual Account', style: APText.muted),
            SelectableText(b.paymentRef ?? '-',
                style: APText.title.copyWith(fontFamily: 'monospace', fontSize: 16)),
          ],
          if (b.paymentExpiresAt != null) ...[
            const SizedBox(height: 10),
            Text('Berlaku sampai ${DateFormat('HH:mm').format(b.paymentExpiresAt!)}', style: APText.muted),
          ],
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Tutup')),
        TextButton(
          onPressed: () async {
            Navigator.pop(ctx);
            if (doku) {
              final paid = await showDokuPaymentSheet(context, b, allowClose: true);
              if (paid != null && context.mounted) showInfo(context, 'Pembayaran berhasil.');
              return;
            }
            try {
              await BookingStore.instance.pay(b);
              if (context.mounted) showInfo(context, 'Pembayaran berhasil.');
            } on ApiException catch (e) {
              if (context.mounted) showError(context, e);
            }
          },
          child: Text(doku ? 'Bayar sekarang' : 'Simulasikan Pembayaran'),
        ),
      ],
    ),
  );
}
