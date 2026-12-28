import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../core/widgets/ap_decor.dart';
import '../core/widgets/app_kit.dart';
import '../core/widgets/responsive_container.dart';
import 'dart:async';
import '../core/utils/ui.dart';
import '../data.dart';
import '../services/api_service.dart';
import '../store.dart';

enum LeaderboardScope { global, friends }

class LeaderboardScreen extends StatefulWidget {
  const LeaderboardScreen({super.key});

  @override
  State<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends State<LeaderboardScreen> {
  LeaderboardScope _scope = LeaderboardScope.global;

  @override
  void initState() {
    super.initState();
    FriendStore.instance.refresh(); // GET /leaderboard (+ friends when logged in)
  }

  void _showAddFriendsSheet(BuildContext context) {
    if (!requireLogin(context, 'menambah teman')) return;
    showModalBottomSheet(context: context, isScrollControlled: true, builder: (ctx) => const _AddFriendsModal());
  }

  @override
  Widget build(BuildContext context) {
    return ResponsiveContainer(
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Leaderboard'),
          actions: [
            IconButton(
              tooltip: 'Tambah teman',
              icon: const Icon(LucideIcons.userPlus),
              onPressed: () => _showAddFriendsSheet(context),
            ),
            const SizedBox(width: 8),
          ],
        ),
        body: AnimatedBuilder(
          animation: FriendStore.instance,
          builder: (context, _) {
            final friendStore = FriendStore.instance;
            final global = _scope == LeaderboardScope.global;
            final List<Player> displayed = global ? friendStore.globalBoard : friendStore.friendsBoard;
            final meIndex = displayed.indexWhere((p) => p.isMe);
            final podium = displayed.length >= 3;

            return APList(
              onRefresh: friendStore.refresh,
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
              children: [
                const APPoster(
                  height: 150,
                  pop: 40,
                  title: 'Papan peringkat',
                  accent: 'musim ini',
                  image: 'assets/art/aktor_juara.webp',
                  imageWidth: .44,
                ),
                const SizedBox(height: 12),
                APChipRow(children: [
                  APChip('Global (${friendStore.globalBoard.length})',
                      icon: LucideIcons.globe, selected: global, onTap: () => setState(() => _scope = LeaderboardScope.global)),
                  APChip('Teman (${friendStore.friendIds.length})',
                      icon: LucideIcons.users, selected: !global, onTap: () => setState(() => _scope = LeaderboardScope.friends)),
                ]),
                const SizedBox(height: 8),
                if (displayed.isEmpty)
                  AppEmptyState(
                    icon: LucideIcons.users,
                    art: 'assets/art/obj_trofi.webp',
                    title: 'Belum ada teman di leaderboard',
                    message: 'Tambahkan pemain lain untuk membandingkan skor dan bersaing bersama.',
                    actionLabel: 'Cari & Tambah Teman',
                    onAction: () => _showAddFriendsSheet(context),
                  )
                else ...[
                  if (podium) ...[_Podium(topThree: displayed.take(3).toList()), const SizedBox(height: 16)],
                  if (displayed.length > 4) ...[
                    APCard(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        Text('Selisih poin', style: APText.section),
                        const SizedBox(height: 12),
                        APBars([
                          for (final (i, p) in displayed.take(7).indexed)
                            APBar(p.isMe ? 'Kamu' : '#${i + 1}', p.points, now: p.isMe),
                        ]),
                      ]),
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (meIndex >= 0) ...[
                    _MyRankCard(
                      rank: meIndex + 1,
                      player: displayed[meIndex],
                      scopeLabel: global ? 'Ranking Global' : 'Ranking di Antara Teman',
                    ),
                    const SizedBox(height: 12),
                  ],
                  for (var i = podium ? 3 : 0; i < displayed.length; i++)
                    _RankRow(
                      rank: i + 1,
                      player: displayed[i],
                      isFriend: friendStore.isFriend(displayed[i].id),
                      onToggleFriend: () => _toggleFriendWithSnack(displayed[i]),
                    ),
                  if (!global) ...[
                    const SizedBox(height: 4),
                    AppButton(
                      label: 'Tambah teman',
                      icon: LucideIcons.userPlus,
                      variant: AppButtonVariant.outline,
                      onPressed: () => _showAddFriendsSheet(context),
                    ),
                  ],
                ],
              ],
            );
          },
        ),
      ),
    );
  }

  Future<void> _toggleFriendWithSnack(Player p) async {
    if (!requireLogin(context, 'menambah teman')) return;
    try {
      final willAdd = await FriendStore.instance.toggleFriend(p);
      if (!mounted) return;
      showInfo(context, willAdd
          ? '${p.name} berhasil ditambahkan ke daftar teman!'
          : '${p.name} dihapus dari daftar teman.');
    } on ApiException catch (e) {
      if (mounted) showError(context, e);
    }
  }
}

// ================= MODAL TAMBAH TEMAN ================= //
class _AddFriendsModal extends StatefulWidget {
  const _AddFriendsModal();

  @override
  State<_AddFriendsModal> createState() => _AddFriendsModalState();
}

class _AddFriendsModalState extends State<_AddFriendsModal> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';
  Timer? _debounce;
  List<Player>? _results; // null = show top players from the leaderboard
  bool _searching = false;

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  /// GET /players/search?q= (debounced).
  void _onQuery(String val) {
    setState(() => _query = val);
    _debounce?.cancel();
    if (val.trim().isEmpty) {
      setState(() => _results = null);
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 300), () async {
      setState(() => _searching = true);
      try {
        final r = await FriendStore.instance.search(val.trim());
        if (mounted && _query == val) setState(() => _results = r);
      } on ApiException catch (e) {
        if (mounted) showError(context, e);
      } finally {
        if (mounted) setState(() => _searching = false);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final friendStore = FriendStore.instance;
    final filtered = _results ?? friendStore.globalBoard.where((p) => !p.isMe).toList();

    return APSheet(title: 'Tambah teman pemain', children: [
      const Text('Cari pemain padel untuk dimasukkan ke leaderboard teman Anda.', style: APText.muted),
      const SizedBox(height: 14),
      TextField(
        controller: _searchCtrl,
        onChanged: _onQuery,
        decoration: InputDecoration(
          hintText: 'Cari nama atau @username pemain...',
          prefixIcon: const Icon(LucideIcons.search, color: APColors.slate, size: 18),
          suffixIcon: _query.isEmpty
              ? null
              : IconButton(
                  tooltip: 'Hapus pencarian',
                  icon: const Icon(LucideIcons.x, size: 18),
                  onPressed: () {
                    _searchCtrl.clear();
                    _onQuery('');
                  },
                ),
        ),
      ),
      const SizedBox(height: 8),
      if (_searching)
        const Padding(padding: EdgeInsets.symmetric(vertical: 24), child: Center(child: CircularProgressIndicator()))
      else if (filtered.isEmpty)
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 24),
          child: Text('Pemain tidak ditemukan.', textAlign: TextAlign.center, style: APText.muted),
        )
      else
        for (final p in filtered)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: _Avatar(p),
            title: Text(p.name, maxLines: 1, overflow: TextOverflow.ellipsis),
            subtitle: Text('${p.handle} • ${p.points} pts', maxLines: 1, overflow: TextOverflow.ellipsis),
            trailing: APChip(
              friendStore.isFriend(p.id) ? 'Berteman' : 'Tambah',
              selected: friendStore.isFriend(p.id),
              onTap: () async {
                try {
                  final added = await friendStore.toggleFriend(p);
                  if (!context.mounted) return;
                  setState(() {});
                  showInfo(context, added ? '${p.name} ditambahkan ke teman!' : '${p.name} dihapus dari teman.');
                } on ApiException catch (e) {
                  if (context.mounted) showError(context, e);
                }
              },
            ),
          ),
    ]);
  }
}

// ================= PODIUM & BARIS ================= //
const _medal = {1: APColors.star, 2: Color(0xFF8D97B5), 3: Color(0xFFB5703A)};

class _Avatar extends StatelessWidget {
  final Player player;
  final double radius;
  final Color color;
  const _Avatar(this.player, {this.radius = 20, this.color = APColors.blue});

  @override
  Widget build(BuildContext context) => CircleAvatar(
        radius: radius,
        backgroundColor: color,
        child: Text(player.initials,
            style: TextStyle(
                color: color == APColors.lime ? APColors.onLime : Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: radius * .65)),
      );
}

class _Podium extends StatelessWidget {
  final List<Player> topThree;
  const _Podium({required this.topThree});

  Widget _item(Player p, int rank, double height) => Expanded(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          _Avatar(p, radius: rank == 1 ? 32 : 26),
          const SizedBox(height: 8),
          Text(p.name.split(' ').first, maxLines: 1, overflow: TextOverflow.ellipsis, style: APText.title),
          const SizedBox(height: 8),
          Container(
            height: height,
            width: double.infinity,
            padding: const EdgeInsets.only(top: 8),
            decoration: const BoxDecoration(
              color: APColors.navy,
              borderRadius: BorderRadius.vertical(top: Radius.circular(APRadius.card)),
            ),
            child: Column(children: [
              Text('$rank', style: APText.pageTitle.copyWith(color: _medal[rank])),
              Text('${p.points}', style: APText.title.copyWith(color: APColors.lime)),
              Text('pts', style: APText.muted.copyWith(color: Colors.white70, fontSize: 11)),
            ]),
          ),
        ]),
      );

  @override
  Widget build(BuildContext context) => Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        _item(topThree[1], 2, 100),
        const SizedBox(width: 10),
        _item(topThree[0], 1, 124),
        const SizedBox(width: 10),
        _item(topThree[2], 3, 90),
      ]);
}

class _MyRankCard extends StatelessWidget {
  final int rank;
  final Player player;
  final String scopeLabel;
  const _MyRankCard({required this.rank, required this.player, required this.scopeLabel});

  @override
  Widget build(BuildContext context) => APCard(
        color: APColors.navy,
        child: Row(children: [
          Text('#$rank', style: APText.section.copyWith(color: APColors.lime)),
          const SizedBox(width: 12),
          _Avatar(player, color: APColors.lime),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Kamu • $scopeLabel',
                  maxLines: 1, overflow: TextOverflow.ellipsis, style: APText.title.copyWith(color: Colors.white)),
              Text('${player.wins} menang • ${player.matches} main', style: APText.muted.copyWith(color: Colors.white70)),
            ]),
          ),
          const SizedBox(width: 8),
          Text('${player.points} poin', style: APText.price.copyWith(color: APColors.lime, fontSize: 18)),
        ]),
      );
}

class _RankRow extends StatelessWidget {
  final int rank;
  final Player player;
  final bool isFriend;
  final VoidCallback onToggleFriend;

  const _RankRow({required this.rank, required this.player, required this.isFriend, required this.onToggleFriend});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: APCard(
          selected: player.isMe,
          padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
          child: Row(children: [
            SizedBox(width: 28, child: Text('$rank', style: APText.title.copyWith(color: APColors.slate))),
            _Avatar(player, radius: 18),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(player.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: APText.title),
                Text('${player.wins} menang • ${player.handle}',
                    maxLines: 1, overflow: TextOverflow.ellipsis, style: APText.muted),
              ]),
            ),
            const SizedBox(width: 8),
            Text('${player.points}', style: APText.price.copyWith(fontSize: 17)),
            if (player.isMe)
              const SizedBox(width: 48, height: 48)
            else
              IconButton(
                tooltip: isFriend ? 'Hapus teman' : 'Tambah teman',
                icon: Icon(isFriend ? LucideIcons.userCheck : LucideIcons.userPlus,
                    size: 18, color: isFriend ? APColors.success : APColors.blue),
                onPressed: onToggleFriend,
              ),
          ]),
        ),
      );
}
