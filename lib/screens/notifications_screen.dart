import 'package:flutter/material.dart';
import '../core/widgets/app_kit.dart';
import '../core/widgets/app_skeleton.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../core/utils/ui.dart';
import '../data.dart' show relativeDate;
import '../services/api_service.dart';
import '../store.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final _store = NotificationStore.instance;

  @override
  void initState() {
    super.initState();
    if (UserStore.instance.isLoggedIn) _store.refresh();
  }

  Future<void> _markAllRead() async {
    try {
      await _store.markAllRead();
      if (mounted) showInfo(context, 'Semua notifikasi ditandai telah dibaca.');
    } on ApiException catch (e) {
      if (mounted) showError(context, e);
    }
  }

  static (IconData, Color) _style(String type) {
    switch (type) {
      case 'booking':
        return (LucideIcons.clock, APColors.blue);
      case 'payment':
        return (LucideIcons.badgeCheck, APColors.success);
      case 'match':
        return (LucideIcons.users, APColors.blue);
      case 'friend':
        return (LucideIcons.userPlus, APColors.blue);
      case 'coach':
        return (LucideIcons.medal, APColors.star);
      default:
        return (LucideIcons.bell, APColors.slate);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: const Text('Notifikasi'),
        actions: [
          TextButton(onPressed: _markAllRead, child: const Text('Tandai dibaca')),
          const SizedBox(width: 8),
        ],
      ),
      body: AnimatedBuilder(
        animation: Listenable.merge([_store, UserStore.instance]),
        builder: (context, _) {
          if (!UserStore.instance.isLoggedIn) {
            return AppEmptyState(
              art: 'assets/art/obj_lonceng.webp',
              icon: LucideIcons.bellOff,
              title: 'Belum masuk',
              message: 'Masuk untuk melihat notifikasi Anda.',
              actionLabel: 'Masuk',
              onAction: () => requireLogin(context, 'melihat notifikasi'),
            );
          }
          if (_store.isLoading && _store.items.isEmpty) {
            return const Padding(padding: EdgeInsets.all(20), child: AppSkeletonList(count: 6, itemHeight: 84));
          }
          if (_store.error != null && _store.items.isEmpty) {
            return AppEmptyState(
              art: 'assets/art/obj_lonceng.webp',
              icon: LucideIcons.wifiOff,
              title: 'Gagal memuat',
              message: _store.error!,
              actionLabel: 'Coba lagi',
              onAction: _store.refresh,
            );
          }
          if (_store.items.isEmpty) {
            return const AppEmptyState(
              art: 'assets/art/obj_lonceng.webp',
                icon: LucideIcons.bell, title: 'Belum ada notifikasi', message: 'Kabar booking dan mabar akan muncul di sini.');
          }
          return RefreshIndicator(
            onRefresh: _store.refresh,
            child: ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
              itemCount: _store.items.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, i) {
                final item = _store.items[i];
                final (icon, color) = _style(item.type);
                final unread = !item.read;
                return APCard(
                  selected: unread,
                  onTap: unread ? () => _store.markRead(item) : null,
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Icon(icon, color: color, size: 22),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(item.title, style: unread ? APText.title : APText.body),
                        const SizedBox(height: 4),
                        Text(item.body, style: APText.muted),
                        const SizedBox(height: 6),
                        Text(relativeDate(item.createdAt?.toIso8601String()), style: APText.muted.copyWith(fontSize: 11)),
                      ]),
                    ),
                  ]),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
