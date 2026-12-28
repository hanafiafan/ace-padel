import 'dart:async';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../core/utils/launch.dart';
import '../core/utils/ui.dart';
import '../core/widgets/app_kit.dart';
import '../data.dart';
import '../services/api_service.dart';
import '../store.dart';

/// DOKU payment sheet: runs checkout, opens the hosted page, polls the status.
/// Resolves to the paid [Booking], or null when cancelled/expired/closed.
/// [allowClose] adds "Bayar nanti" (keeps the booking pending).
Future<Booking?> showDokuPaymentSheet(BuildContext context, Booking b, {bool allowClose = false}) {
  return showModalBottomSheet<Booking>(
    context: context,
    isScrollControlled: true,
    isDismissible: false,
    enableDrag: false,
    builder: (_) => DokuPaymentSheet(booking: b, allowClose: allowClose),
  );
}

enum _Phase { starting, waiting, failed, expired }

class DokuPaymentSheet extends StatefulWidget {
  final Booking booking;
  final bool allowClose;
  const DokuPaymentSheet({super.key, required this.booking, this.allowClose = false});

  @override
  State<DokuPaymentSheet> createState() => _DokuPaymentSheetState();
}

class _DokuPaymentSheetState extends State<DokuPaymentSheet> {
  static const _pollEvery = Duration(seconds: 4);

  late Booking _b = widget.booking;
  _Phase _phase = _Phase.starting;
  String _error = '';
  String? _url;
  bool _checking = false;
  bool _cancelling = false;
  Timer? _poll;
  Timer? _tick;
  Duration _left = Duration.zero;

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void dispose() {
    _poll?.cancel();
    _tick?.cancel();
    super.dispose();
  }

  void _stopTimers() {
    _poll?.cancel();
    _tick?.cancel();
  }

  Future<void> _start() async {
    setState(() => _phase = _Phase.starting);
    try {
      final url = _b.paymentUrl ?? await BookingStore.instance.checkout(_b);
      if (!mounted) return;
      _url = url;
      _beginWaiting();
      APLaunch.open(context, Uri.parse(url), failMessage: 'Tidak bisa membuka halaman pembayaran. Tekan tombol di bawah.');
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _phase = _Phase.failed;
      });
    }
  }

  void _beginWaiting() {
    _updateLeft();
    setState(() => _phase = _Phase.waiting);
    _stopTimers();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) => _updateLeft());
    _poll = Timer.periodic(_pollEvery, (_) => _check(silent: true));
  }

  void _updateLeft() {
    final exp = _b.paymentExpiresAt;
    final left = exp == null ? const Duration(minutes: 15) : exp.difference(DateTime.now());
    if (exp != null && left <= Duration.zero) {
      _expire();
      return;
    }
    if (mounted) setState(() => _left = left);
  }

  void _expire() {
    _stopTimers();
    if (mounted) setState(() => _phase = _Phase.expired);
  }

  Future<void> _check({bool silent = false}) async {
    if (_checking || _phase != _Phase.waiting) return;
    _checking = true;
    if (!silent && mounted) setState(() {});
    try {
      final (nb, paid) = await BookingStore.instance.refreshPayment(_b);
      if (!mounted) return;
      _b = nb;
      if (paid || nb.isPaid) {
        _stopTimers();
        Navigator.pop(context, nb);
        return;
      }
      if (nb.isCancelled || nb.paymentStatus == 'Kedaluwarsa') {
        _expire();
        return;
      }
      if (!silent) showInfo(context, 'Pembayaran belum kami terima. Selesaikan di halaman DOKU lalu cek lagi.');
    } on ApiException catch (e) {
      if (!silent && mounted) showError(context, e);
    } finally {
      _checking = false;
      if (mounted) setState(() {});
    }
  }

  Future<void> _cancel() async {
    setState(() => _cancelling = true);
    _stopTimers();
    try {
      await BookingStore.instance.cancel(_b);
    } on ApiException catch (_) {}
    if (mounted) Navigator.pop(context);
  }

  String get _mmss {
    final m = _left.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = _left.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: APSheet(
        title: switch (_phase) {
          _Phase.expired => 'Waktu pembayaran habis',
          _Phase.failed => 'Pembayaran belum bisa dimulai',
          _ => 'Pembayaran DOKU',
        },
        children: switch (_phase) {
          _Phase.starting => _starting(),
          _Phase.waiting => _waiting(),
          _ => _problem(),
        },
      ),
    );
  }

  List<Widget> _starting() => const [
        Padding(padding: EdgeInsets.symmetric(vertical: 24), child: Center(child: CircularProgressIndicator())),
        Text('Menyiapkan pembayaran DOKU...', textAlign: TextAlign.center, style: APText.muted),
      ];

  List<Widget> _waiting() => [
        APCard(
          color: APColors.cloud,
          child: Column(children: [
            APKeyValue('Metode', _b.paymentMethod),
            APKeyValue('Total tagihan', 'Rp${_b.finalPrice}.000', strong: true),
            APKeyValue('Selesaikan dalam', _mmss),
          ]),
        ),
        const SizedBox(height: 10),
        const Text(
          'Selesaikan pembayaran lewat QRIS / Virtual Account di halaman DOKU. '
          'Status diperiksa otomatis setiap 4 detik.',
          textAlign: TextAlign.center,
          style: APText.muted,
        ),
        const SizedBox(height: 16),
        AppButton(
          label: 'Buka halaman DOKU',
          icon: LucideIcons.externalLink,
          onPressed: () => APLaunch.open(context, Uri.parse(_url!), failMessage: 'Tidak bisa membuka halaman pembayaran.'),
        ),
        const SizedBox(height: 10),
        AppButton(
          label: 'Cek status',
          variant: AppButtonVariant.outline,
          isLoading: _checking,
          onPressed: _check,
        ),
        if (widget.allowClose)
          TextButton(onPressed: _cancelling ? null : () => Navigator.pop(context), child: const Text('Bayar nanti')),
        _cancelButton(),
      ];

  List<Widget> _problem() {
    final expired = _phase == _Phase.expired;
    return [
      Text(
        expired ? 'Booking dibatalkan otomatis dan slot dibuka kembali. Silakan pesan ulang.' : _error,
        style: APText.muted.copyWith(fontSize: 14),
      ),
      const SizedBox(height: 16),
      if (expired)
        AppButton(
          label: 'Tutup',
          onPressed: () {
            BookingStore.instance.refresh();
            Navigator.pop(context);
          },
        )
      else ...[
        AppButton(label: 'Coba lagi', icon: LucideIcons.refreshCw, onPressed: _start),
        _cancelButton(),
      ],
    ];
  }

  Widget _cancelButton() => TextButton(
        onPressed: _cancelling ? null : _cancel,
        style: TextButton.styleFrom(foregroundColor: APColors.danger),
        child: const Text('Batalkan booking'),
      );
}
