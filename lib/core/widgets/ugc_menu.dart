import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../services/api_service.dart';
import '../../store.dart';
import '../utils/ui.dart';

/// Menu lapor/blokir untuk konten milik pengguna lain (wajib untuk konten buatan pengguna).
class UgcMenu extends StatelessWidget {
  final String userId;
  final String userName;

  /// Null bila konten ini tidak bisa dilaporkan (hanya bisa diblokir).
  final Future<void> Function()? onReport;

  /// Dipanggil setelah blokir berhasil, untuk memuat ulang daftar.
  final Future<void> Function()? onBlocked;

  const UgcMenu({super.key, required this.userId, required this.userName, this.onReport, this.onBlocked});

  Future<void> _run(BuildContext context, String action) async {
    if (!requireLogin(context, 'melaporkan atau memblokir')) return;
    final block = action == 'block';
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(block ? 'Blokir $userName?' : 'Laporkan ulasan ini?'),
        content: Text(block
            ? 'Ulasan dan mabar dari pengguna ini tidak akan tampil lagi untuk Anda.'
            : 'Admin akan meninjaunya, dan ulasan ini disembunyikan dari Anda.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(block ? 'Blokir' : 'Laporkan')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      if (block) {
        await BlockStore.block(userId);
        await onBlocked?.call();
      } else {
        await onReport!();
      }
      if (context.mounted) showInfo(context, block ? '$userName diblokir.' : 'Laporan terkirim.');
    } on ApiException catch (e) {
      if (context.mounted) showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) => userId.isEmpty || userId == UserStore.instance.profile.id
      ? const SizedBox.shrink()
      : PopupMenuButton<String>(
          tooltip: 'Lapor atau blokir',
          icon: const Icon(LucideIcons.ellipsisVertical, size: 18),
          onSelected: (a) => _run(context, a),
          itemBuilder: (_) => [
            if (onReport != null) const PopupMenuItem(value: 'report', child: Text('Laporkan ulasan')),
            const PopupMenuItem(value: 'block', child: Text('Blokir pengguna')),
          ],
        );
}
