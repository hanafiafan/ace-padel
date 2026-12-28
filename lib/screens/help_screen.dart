import 'package:flutter/material.dart';
import '../core/widgets/app_kit.dart';
import '../core/utils/launch.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});

  final List<Map<String, String>> _faqs = const [
    {
      'q': 'Bagaimana cara membatalkan reservasi?',
      'a': 'Buka tab "Bookings", cari kartu reservasi yang ingin dibatalkan, lalu ketuk tombol silang atau menu batalkan. Konfirmasi pada dialog pembatalan dan slot akan otomatis terlepas.',
    },
    {
      'q': 'Apakah raket dan bola sudah disediakan di venue?',
      'a': 'Sebagian besar venue rekanan Ace Padel menyediakan sewa raket dan bola di lokasi. Anda juga bisa membawa raket pribadi. Cek badge fasilitas pada detail lapangan.',
    },
    {
      'q': 'Kapan saya harus tiba di lapangan?',
      'a': 'Kami menyarankan Anda tiba 10–15 menit sebelum slot jam bermain dimulai untuk proses check-in, persiapan pakaian, dan pemanasan.',
    },
    {
      'q': 'Bagaimana cara menaikkan peringkat di Leaderboard?',
      'a': 'Setiap kali menyelesaikan match dan bermain di venue mitra Ace Padel, Anda akan memperoleh poin match. Menang melawan pemain berperingkat tinggi memberikan bonus poin tambahan.',
    },
    {
      'q': 'Apakah metode pembayaran aman?',
      'a': 'Sangat aman. Anda dapat memilih bayar langsung di lokasi saat check-in, atau melakukan pembayaran instan melalui QRIS dan Virtual Account perbankan terpercaya.',
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(titleSpacing: 0, title: const Text('Bantuan & FAQ')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        children: [
          const APCallout(title: 'Ada yang bisa dibantu?', script: 'kami bantu sampai beres', image: 'assets/art/obj_headset.webp', height: 130, imageLeft: true),
          const SizedBox(height: 12),
          APCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text('Butuh bantuan langsung?', style: APText.section),
              const SizedBox(height: 4),
              const Text('Tim customer care Ace Padel siap membantu setiap hari pukul 08:00 – 22:00 WIB.',
                  style: APText.muted),
              const SizedBox(height: 14),
              AppButton(label: 'Chat WhatsApp', icon: LucideIcons.messageCircle, onPressed: () => APLaunch.whatsapp(context)),
              const SizedBox(height: 8),
              AppButton(
                  label: 'Kirim Email',
                  icon: LucideIcons.mail,
                  variant: AppButtonVariant.outline,
                  onPressed: () => APLaunch.email(context)),
            ]),
          ),
          const SizedBox(height: 12),
          const SectionHeader('Pertanyaan umum'),
          APCard(
            padding: EdgeInsets.zero,
            child: Column(children: [
              for (final f in _faqs)
                ExpansionTile(
                  shape: const Border(),
                  collapsedShape: const Border(),
                  title: Text(f['q']!, style: APText.title),
                  childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  expandedCrossAxisAlignment: CrossAxisAlignment.start,
                  children: [Text(f['a']!, style: APText.muted.copyWith(fontSize: 13))],
                ),
            ]),
          ),
          const SizedBox(height: 24),
          const Text('Ace Padel by hellens.dev\nVersi 1.0.0 • https://hellens.dev',
              textAlign: TextAlign.center, style: APText.muted),
        ],
      ),
    );
  }
}
