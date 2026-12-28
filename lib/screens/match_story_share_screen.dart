import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../core/widgets/app_kit.dart';
import '../core/utils/haptics.dart';
import '../core/widgets/ap_banners.dart';
import '../core/widgets/responsive_container.dart';
import '../core/utils/ui.dart';
import '../data.dart';
import '../store.dart';
import '../core/widgets/ap_decor.dart';

class MatchStoryShareScreen extends StatefulWidget {
  final Court? court;
  final Booking? booking;

  const MatchStoryShareScreen({super.key, this.court, this.booking});

  @override
  State<MatchStoryShareScreen> createState() => _MatchStoryShareScreenState();
}

class _MatchStoryShareScreenState extends State<MatchStoryShareScreen> {
  bool _usePhotoBg = true;
  bool _showCalories = true;
  bool _showDupr = true;
  final _opponentCtl = TextEditingController();
  final _scoreCtl = TextEditingController();
  bool _won = true;

  @override
  void dispose() {
    _opponentCtl.dispose();
    _scoreCtl.dispose();
    super.dispose();
  }

  String _dateLabel(DateTime d) => '${d.day}/${d.month}/${d.year}';

  /// Baris info di bawah nama venue: hanya data yang benar-benar ada.
  String _tagline() {
    final b = widget.booking;
    final parts = <String>[
      if (b != null) '${_dateLabel(b.date)} ${b.slot}',
      if (b != null) '${(b.durationMinutes / 60).toStringAsFixed(b.durationMinutes % 60 == 0 ? 0 : 1)} Jam',
      if (_opponentCtl.text.trim().isNotEmpty) 'vs ${_opponentCtl.text.trim()}',
    ];
    return parts.isEmpty ? 'Match padel di Ace Padel' : parts.join(' • ');
  }

  String _shareText(Court court) {
    final score = _scoreCtl.text.trim();
    final opp = _opponentCtl.text.trim();
    final head = _won ? 'MATCH VICTORY! 🎾 Menang' : 'GOOD GAME! 🎾 Main';
    return '$head di ${court.name} (${court.venue})'
        '${opp.isNotEmpty ? ' vs $opp' : ''}${score.isNotEmpty ? ', skor $score' : ''}. '
        'Main padel seru bareng di Ace Padel: https://acepadel.app/court/${court.id}';
  }

  void _share(Court court) {
    APHaptics.success();
    Clipboard.setData(ClipboardData(text: _shareText(court)));
    showInfo(context, 'Story Card siap dibagikan! Info disalin ke clipboard.');
  }

  /// Poster yang dibagikan: navy + lime, satu-satunya bagian gelap di layar ini.
  Widget _poster(Court court) {
    final b = widget.booking;
    final score = _scoreCtl.text.trim();
    return ClipRRect(
      borderRadius: BorderRadius.circular(APRadius.card),
      child: SizedBox(
        width: 320,
        height: 480,
        child: Stack(fit: StackFit.expand, children: [
          const ColoredBox(color: APColors.navy),
          if (_usePhotoBg) ...[
            APPhoto(asset: court.image, fallbackUrl: court.imageUrl),
            ColoredBox(color: APColors.navy.withValues(alpha: .7)),
          ],
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                const AceLogoEmblem(size: 26),
                const SizedBox(width: 8),
                Expanded(child: Text('ACE PADEL', style: APText.title.copyWith(color: Colors.white))),
                APTag(_won ? 'Menang' : 'Good game', tone: APTone.lime),
              ]),
              const SizedBox(height: 18),
              Text(court.name.toUpperCase(),
                  style: APText.pageTitle.copyWith(color: Colors.white),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis),
              const SizedBox(height: 4),
              Text(_tagline(), style: APText.muted.copyWith(color: Colors.white70)),
              if (score.isNotEmpty) ...[
                const SizedBox(height: 16),
                Text('Skor ${_won ? 'menang' : 'kalah'}', style: APText.muted.copyWith(color: Colors.white70)),
                Text(score, style: APText.price.copyWith(color: APColors.lime)),
              ],
              const Spacer(),
              Row(children: [
                if (_showDupr)
                  _stat('Peringkat', StatsStore.instance.rank > 0 ? '#${StatsStore.instance.rank}' : '-'),
                if (_showCalories) _stat('Sesi main', '${StatsStore.instance.activeBookings}'),
                b == null
                    ? _stat('Rating venue', court.rating.toStringAsFixed(1))
                    : _stat('JAM MAIN',
                        (b.durationMinutes / 60).toStringAsFixed(b.durationMinutes % 60 == 0 ? 0 : 1)),
              ]),
              const SizedBox(height: 14),
              Text('acepadel.app', style: APText.muted.copyWith(color: APColors.lime)),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _stat(String label, String value) => Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(value, style: APText.price.copyWith(color: Colors.white)),
          Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: APText.muted.copyWith(color: Colors.white70, fontSize: 11)),
        ]),
      );

  Widget _toggle(String title, String subtitle, bool value, ValueChanged<bool> onChanged) => SwitchListTile(
        contentPadding: EdgeInsets.zero,
        value: value,
        title: Text(title, style: APText.title),
        subtitle: Text(subtitle, style: APText.muted),
        onChanged: (v) {
          APHaptics.light();
          setState(() => onChanged(v));
        },
      );

  @override
  Widget build(BuildContext context) {
    final court = widget.court ?? courts.first;
    return Scaffold(
      appBar: AppBar(titleSpacing: 0, title: const Text('Match recap')),
      bottomNavigationBar: APBottomBar(
        child: AppButton(label: 'Bagikan story', icon: LucideIcons.share2, onPressed: () => _share(court)),
      ),
      body: ResponsiveContainer(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          children: [
            Center(child: FittedBox(fit: BoxFit.scaleDown, child: _poster(court))),
            const SizedBox(height: 16),
            APCard(
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                TextField(
                  controller: _opponentCtl,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(labelText: 'Lawan (opsional)', hintText: 'mis. Budi & Sari'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _scoreCtl,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(labelText: 'Skor (opsional)', hintText: 'mis. 6-4, 3-6, 7-5'),
                ),
                const SizedBox(height: 10),
                Wrap(spacing: 8, children: [
                  for (final win in [true, false])
                    APChip(win ? 'Menang' : 'Kalah', selected: _won == win, onTap: () => setState(() => _won = win)),
                ]),
                _toggle('Foto lapangan sebagai latar', 'Foto arena tempat bermain', _usePhotoBg, (v) => _usePhotoBg = v),
                _toggle('Tampilkan peringkat global', 'Posisi Anda di leaderboard', _showDupr, (v) => _showDupr = v),
                _toggle('Tampilkan jumlah sesi main', 'Total booking yang sudah dimainkan', _showCalories,
                    (v) => _showCalories = v),
              ]),
            ),
          ],
        ),
      ),
    );
  }
}
