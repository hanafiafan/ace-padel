import 'package:flutter/material.dart';
import 'match_story_share_screen.dart';
import '../core/utils/launch.dart';
import '../core/utils/ui.dart';
import '../core/widgets/app_kit.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../core/widgets/responsive_container.dart';
import '../data.dart';

class TicketScreen extends StatelessWidget {
  final Booking booking;

  const TicketScreen({super.key, required this.booking});

  void _showSaveCalendarSheet(BuildContext context) {
    final c = booking.court;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => APSheet(title: 'Simpan ke kalender', children: [
        Text('Main Padel @ ${c.name}', style: APText.title),
        const SizedBox(height: 4),
        Text(
            '${DateFormat('EEEE, d MMM yyyy').format(booking.date)} • ${booking.slot} WIB (${booking.durationMinutes} menit)',
            style: APText.muted),
        Text('${c.venue}, ${c.area}', style: APText.muted),
        const SizedBox(height: 16),
        AppButton(
          label: 'Buka Google Calendar',
          icon: LucideIcons.calendarCheck,
          onPressed: () {
            Navigator.pop(ctx);
            APLaunch.open(context, _calendarUri(), failMessage: 'Tidak bisa membuka Google Calendar.');
          },
        ),
      ]),
    );
  }

  /// Template Google Calendar: acara sudah terisi, pengguna tinggal menyimpan.
  Uri _calendarUri() {
    final c = booking.court;
    final parts = booking.slot.split(':');
    final start = DateTime(booking.date.year, booking.date.month, booking.date.day,
        int.tryParse(parts[0]) ?? 0, int.tryParse(parts.length > 1 ? parts[1] : '0') ?? 0);
    final end = start.add(Duration(minutes: booking.durationMinutes));
    final f = DateFormat("yyyyMMdd'T'HHmmss");
    return Uri.https('calendar.google.com', '/calendar/render', {
      'action': 'TEMPLATE',
      'text': 'Main Padel @ ${c.name}',
      'dates': '${f.format(start)}/${f.format(end)}',
      'location': '${c.venue}, ${c.area}',
      'details': 'Kode booking: ${booking.id}',
    });
  }

  void _showDirectionsSheet(BuildContext context) {
    final c = booking.court;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => APSheet(title: 'Petunjuk arah', children: [
        Text('${c.venue} • ${c.area}', style: APText.muted),
        const SizedBox(height: 12),
        for (final app in ['Google Maps', 'Waze'])
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(LucideIcons.navigation, size: 20, color: APColors.blue),
            title: Text('Mulai rute dengan $app'),
            trailing: const Icon(LucideIcons.chevronRight, size: 18),
            onTap: () {
              Navigator.pop(ctx);
              APLaunch.route(context, place: '${c.venue}, ${c.area}', waze: app == 'Waze');
            },
          ),
      ]),
    );
  }

  void _share(BuildContext context) {
    final c = booking.court;
    Clipboard.setData(ClipboardData(
      text:
          '🎾 E-TICKET ACE PADEL\nKode Booking: ${booking.id}\nVenue: ${c.name} (${c.venue}, ${c.area})\nJadwal: ${DateFormat('EEEE, d MMM yyyy').format(booking.date)} • ${booking.slot} WIB\nTotal Biaya: Rp${booking.finalPrice}.000 (${booking.paymentMethod})\nStatus: ${booking.status}',
    ));
    showInfo(context, 'Detail E-Ticket berhasil disalin ke clipboard.');
  }

  Widget _ticket() {
    final c = booking.court;
    final cancelled = booking.status == 'Dibatalkan';
    return APCard(
      padding: const EdgeInsets.all(20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          APTag(cancelled ? 'Dibatalkan' : 'Terkonfirmasi', tone: cancelled ? APTone.danger : APTone.success),
          const SizedBox(width: 8),
          Expanded(
            child: Text(booking.id,
                textAlign: TextAlign.right,
                overflow: TextOverflow.ellipsis,
                style: APText.muted.copyWith(fontFamily: 'monospace', fontWeight: FontWeight.w700)),
          ),
        ]),
        const SizedBox(height: 14),
        Text(c.name, style: APText.pageTitle),
        Text('${c.venue} • ${c.area}', style: APText.muted),
        const Divider(height: 28),
        APKeyValue('Tanggal', DateFormat('EEEE, d MMM yyyy').format(booking.date)),
        APKeyValue('Waktu main', '${booking.slot} WIB (1 jam)'),
        APKeyValue('Metode bayar', booking.paymentMethod),
        if (booking.addOns.isNotEmpty) ...[
          APKeyValue('Perlengkapan tambahan', '+Rp${booking.addOnsTotal}k'),
          for (final addon in booking.addOns) Text('• $addon', style: APText.muted),
        ],
        if (booking.discount > 0) APKeyValue('Hemat', '-Rp${booking.discount}k', color: APColors.success),
        APKeyValue('Total biaya', 'Rp${booking.finalPrice}k', strong: true),
        const Divider(height: 28),
        Center(child: _QrCodeMockup(bookingId: booking.id)),
        const SizedBox(height: 10),
        const Text('Tunjukkan tiket ini di meja resepsionis saat check-in',
            textAlign: TextAlign.center, style: APText.muted),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: const Text('E-Ticket Reservasi'),
        actions: [
          IconButton(tooltip: 'Bagikan Tiket', icon: const Icon(LucideIcons.share2), onPressed: () => _share(context)),
          const SizedBox(width: 8),
        ],
      ),
      body: ResponsiveContainer(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          children: [
            _ticket(),
            const SizedBox(height: 16),
            AppButton(label: 'Petunjuk Arah', icon: LucideIcons.navigation, onPressed: () => _showDirectionsSheet(context)),
            const SizedBox(height: 10),
            AppButton(
              label: 'Simpan Kalender',
              icon: LucideIcons.calendarCheck,
              variant: AppButtonVariant.outline,
              onPressed: () => _showSaveCalendarSheet(context),
            ),
            const SizedBox(height: 4),
            TextButton.icon(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => MatchStoryShareScreen(court: booking.court, booking: booking)),
              ),
              icon: const Icon(LucideIcons.sparkles, size: 18),
              label: const Text('Buat Match Recap Story'),
            ),
            const APCallout(title: 'Cek tas Anda', script: 'sepatu, raket, air minum', image: 'assets/art/obj_sepatu.webp', height: 110, imageLeft: true),
          ],
        ),
      ),
    );
  }
}

/// Stylized realistic QR Code generator mockup
class _QrCodeMockup extends StatelessWidget {
  final String bookingId;

  const _QrCodeMockup({required this.bookingId});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 140,
      height: 140,
      color: Colors.white, // QR selalu gelap-di-atas-putih agar terbaca pemindai
      child: CustomPaint(
        painter: _QrPainter(seed: bookingId.hashCode),
      ),
    );
  }
}

class _QrPainter extends CustomPainter {
  final int seed;

  _QrPainter({required this.seed});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF151C4E)
      ..style = PaintingStyle.fill;

    final step = size.width / 21;

    // Corner finder patterns
    void drawFinder(double x, double y) {
      canvas.drawRect(Rect.fromLTWH(x, y, 7 * step, 7 * step), paint);
      canvas.drawRect(
        Rect.fromLTWH(x + step, y + step, 5 * step, 5 * step),
        Paint()..color = Colors.white,
      );
      canvas.drawRect(
        Rect.fromLTWH(x + 2 * step, y + 2 * step, 3 * step, 3 * step),
        paint,
      );
    }

    drawFinder(0, 0);
    drawFinder(size.width - 7 * step, 0);
    drawFinder(0, size.height - 7 * step);

    // Pseudorandom grid points inside based on seed
    for (int r = 0; r < 21; r++) {
      for (int c = 0; c < 21; c++) {
        // Skip corner finder areas
        if ((r < 8 && c < 8) ||
            (r < 8 && c > 12) ||
            (r > 12 && c < 8)) {
          continue;
        }
        final val = ((r * 31 + c * 17 + seed) % 7) < 3;
        if (val) {
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(c * step + 0.5, r * step + 0.5, step - 1, step - 1),
              const Radius.circular(1.5),
            ),
            paint,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

