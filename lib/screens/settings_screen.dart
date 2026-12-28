import '../core/utils/launch.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/utils/haptics.dart';
import '../core/widgets/app_kit.dart';
import '../core/widgets/responsive_container.dart';
import '../core/utils/ui.dart';
import '../services/api_service.dart';
import '../store.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  static const _prefs = {
    'notif_reminder': ('Pengingat Jadwal', 'Notifikasi 1 jam sebelum waktu booking dimulai', true),
    'haptics': ('Getaran', 'Getar saat tombol disentuh', true),
  };

  final Map<String, bool> _values = {for (final e in _prefs.entries) e.key: e.value.$3};
  String _cacheSize = '0.0 MB';
  String _apiStatus = 'MENGECEK…';
  bool _apiOnline = false;

  @override
  void initState() {
    super.initState();
    _load();
    _refreshCacheSize();
    _pingApi();
  }

  void _refreshCacheSize() {
    final mb = PaintingBinding.instance.imageCache.currentSizeBytes / (1024 * 1024);
    _cacheSize = '${mb.toStringAsFixed(1)} MB';
  }

  Future<void> _pingApi() async {
    final t = Stopwatch()..start();
    try {
      await ApiService.instance.get('/health', auth: false);
      if (!mounted) return;
      setState(() {
        _apiOnline = true;
        _apiStatus = 'ONLINE • ${t.elapsedMilliseconds}ms';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _apiOnline = false;
        _apiStatus = 'OFFLINE';
      });
    }
  }

  Future<void> _load() async {
    try {
      final sp = await SharedPreferences.getInstance();
      if (!mounted) return;
      setState(() {
        for (final k in _prefs.keys) {
          _values[k] = sp.getBool(k) ?? _values[k]!;
        }
        APHaptics.enabled = _values['haptics']!;
      });
    } catch (_) {}
  }

  Future<void> _set(String k, bool v) async {
    APHaptics.light();
    setState(() => _values[k] = v);
    if (k == 'haptics') APHaptics.enabled = v;
    try {
      await (await SharedPreferences.getInstance()).setBool(k, v);
    } catch (_) {}
  }

  Future<void> _clearCache() async {
    APHaptics.medium();
    PaintingBinding.instance.imageCache
      ..clear()
      ..clearLiveImages();
    if (!mounted) return;
    setState(() {
      _refreshCacheSize();
    });
    showInfo(context, 'Cache aset dan data visual berhasil dibersihkan.');
  }

  Future<void> _exportData() async {
    final data = {
      'exportedAt': DateTime.now().toIso8601String(),
      'stats': StatsStore.instance.stats,
      'bookings': [
        for (final b in BookingStore.instance.bookings)
          {'id': b.id, 'court': b.court.name, 'date': b.date.toIso8601String(), 'slot': b.slot, 'status': b.status},
      ],
    };
    await Clipboard.setData(ClipboardData(text: const JsonEncoder.withIndent('  ').convert(data)));
    APHaptics.success();
    if (mounted) showInfo(context, 'Data profil & riwayat booking (JSON) disalin ke clipboard.');
  }

  Widget _switchItem(String key) {
    final entry = _prefs[key]!;
    return SwitchListTile(
      value: _values[key]!,
      onChanged: (v) => _set(key, v),
      title: Text(entry.$1, style: APText.title),
      subtitle: Text(entry.$2, style: APText.muted),
    );
  }

  Future<void> _showBlocked() async {
    try {
      final users = await BlockStore.list();
      if (!mounted) return;
      await showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        builder: (ctx) => APSheet(title: 'Pengguna diblokir', children: [
          if (users.isEmpty) const Text('Belum ada pengguna yang diblokir.', style: APText.muted),
          for (final u in users)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(u.name, style: APText.title),
              trailing: TextButton(
                onPressed: () async {
                  Navigator.pop(ctx);
                  try {
                    await BlockStore.unblock(u.id);
                    if (mounted) showInfo(context, 'Blokir ${u.name} dibuka.');
                  } on ApiException catch (e) {
                    if (mounted) showError(context, e);
                  }
                },
                child: const Text('Buka blokir'),
              ),
            ),
        ]),
      );
    } on ApiException catch (e) {
      if (mounted) showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ResponsiveContainer(
      child: Scaffold(
        appBar: AppBar(titleSpacing: 0, title: const Text('Pengaturan')),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
          children: [
            const SectionHeader('Preferensi'),
            APMenu(children: [_switchItem('notif_reminder'), _switchItem('haptics')]),
            const SizedBox(height: 12),
            const SectionHeader('Data & privasi'),
            APMenu(children: [
              APMenuTile(
                icon: LucideIcons.trash2,
                title: 'Bersihkan Cache Aset',
                subtitle: 'Ukuran penyimpanan cache: $_cacheSize',
                onTap: _clearCache,
              ),
              APMenuTile(
                icon: LucideIcons.fileSpreadsheet,
                title: 'Ekspor Data & Riwayat Pertandingan',
                subtitle: 'Salin data profil & statistik (JSON) ke clipboard',
                trailing: const Icon(LucideIcons.download, size: 18, color: APColors.slate),
                onTap: _exportData,
              ),
              if (UserStore.instance.isLoggedIn)
                APMenuTile(
                  icon: LucideIcons.ban,
                  title: 'Pengguna diblokir',
                  subtitle: 'Lihat dan buka blokir',
                  onTap: _showBlocked,
                ),
              APMenuTile(
                icon: LucideIcons.userX,
                title: 'Hapus akun',
                subtitle: 'Ajukan penghapusan akun dan data pribadi',
                onTap: () => APLaunch.open(context, Uri.parse('https://acepadel.hellens.dev/privacy.html#penghapusan')),
              ),
            ]),
            const SizedBox(height: 12),
            const SectionHeader('Informasi sistem'),
            APMenu(children: [
              const APMenuTile(icon: LucideIcons.info, title: 'Versi Aplikasi', trailing: Text('v1.0.0 (build 1)', style: APText.muted)),
              APMenuTile(
                icon: LucideIcons.server,
                title: 'Status API Gateway',
                trailing: APTag(_apiStatus, tone: _apiOnline ? APTone.success : APTone.danger),
              ),
              const APMenuTile(icon: LucideIcons.code, title: 'Pengembang', trailing: Text('hellens.dev • Afan', style: APText.muted)),
            ]),
          ],
        ),
      ),
    );
  }
}
