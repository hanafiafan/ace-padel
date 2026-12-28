import 'package:flutter/material.dart';
import '../core/widgets/app_kit.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../core/utils/ui.dart';
import '../services/api_service.dart';
import '../store.dart';

class PaymentMethodsScreen extends StatefulWidget {
  const PaymentMethodsScreen({super.key});

  @override
  State<PaymentMethodsScreen> createState() => _PaymentMethodsScreenState();
}

class _PaymentMethodsScreenState extends State<PaymentMethodsScreen> {
  String get _selectedMethod => PaymentPrefStore.instance.method;

  @override
  void initState() {
    super.initState();
    PaymentPrefStore.instance.addListener(_rebuild);
    PaymentPrefStore.instance.refresh(); // GET /payment-method
  }

  void _rebuild() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    PaymentPrefStore.instance.removeListener(_rebuild);
    super.dispose();
  }

  final List<Map<String, dynamic>> _methods = [
    {
      'id': 'Bayar di tempat',
      'title': 'Bayar di Venue',
      'subtitle': 'Bayar tunai atau kartu debit/kredit di resepsionis venue',
      'icon': LucideIcons.banknote,
      'badge': 'Gratis Admin',
    },
    {
      'id': 'QRIS Instant',
      'title': 'QRIS Instant Pay',
      'subtitle': 'BCA, GoPay, OVO, ShopeePay, Dana, LinkAja',
      'icon': LucideIcons.qrCode,
      'badge': 'Otomatis',
    },
    {
      'id': 'BCA Virtual Account',
      'title': 'BCA Virtual Account',
      'subtitle': 'Transfer cepat melalui m-BCA, KlikBCA, atau ATM BCA',
      'icon': LucideIcons.landmark,
      'badge': '24 Jam',
    },
    {
      'id': 'Mandiri Virtual Account',
      'title': 'Mandiri Virtual Account',
      'subtitle': 'Transfer mudah via Livin by Mandiri atau ATM',
      'icon': LucideIcons.wallet,
      'badge': '24 Jam',
    },
  ];

  Future<void> _select(Map<String, dynamic> m) async {
    if (!requireLogin(context, 'menyimpan metode pembayaran')) return;
    try {
      await PaymentPrefStore.instance.save(m['id'] as String); // PUT /payment-method
      if (mounted) showInfo(context, 'Metode utama diubah ke "${m['title']}"');
    } on ApiException catch (e) {
      if (mounted) showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(titleSpacing: 0, title: const Text('Metode Pembayaran')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        children: [
          const APCallout(title: 'Bayar sesuka Anda', script: 'di tempat atau online', image: 'assets/art/obj_dompet.webp', height: 120),
          const SizedBox(height: 12),
          for (final m in _methods)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: APCard(
                selected: _selectedMethod == m['id'],
                padding: EdgeInsets.zero,
                onTap: () => _select(m),
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  leading: Icon(m['icon'] as IconData, color: APColors.blue),
                  title: Text(m['title'] as String),
                  subtitle: Text(m['subtitle'] as String),
                  trailing: Icon(
                    _selectedMethod == m['id'] ? LucideIcons.circleDot : LucideIcons.circle,
                    size: 20,
                    color: _selectedMethod == m['id'] ? APColors.blue : APColors.slate,
                  ),
                ),
              ),
            ),
          const SizedBox(height: 8),
          const APCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Catatan Pembayaran', style: APText.title),
              SizedBox(height: 8),
              Text(
                '• Pembayaran "Bayar di Venue" dapat diselesaikan saat tiba di lokasi sebelum jam main dimulai.\n'
                '• Untuk pembayaran via QRIS dan Virtual Account, reservasi akan terverifikasi otomatis dalam 1 menit.\n'
                '• Pembatalan reservasi dapat dilakukan gratis hingga 2 jam sebelum jadwal bermain.',
                style: APText.muted,
              ),
            ]),
          ),
        ],
      ),
    );
  }
}
