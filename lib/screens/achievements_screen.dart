import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../core/widgets/ap_decor.dart';
import '../core/widgets/app_kit.dart';
import '../data.dart';
import '../store.dart';

void showAchievementDetailModal(BuildContext context, Achievement a) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    builder: (ctx) => APSheet(title: a.title, children: [
      Align(
        alignment: Alignment.centerLeft,
        child: APTag(a.unlocked ? 'Terbuka' : 'Dalam progres', tone: a.unlocked ? APTone.success : APTone.warning),
      ),
      const SizedBox(height: 10),
      Text(a.desc, style: APText.body),
      const SizedBox(height: 14),
      if (!a.unlocked) ...[
        LinearProgressIndicator(value: a.ratio, minHeight: 8, borderRadius: BorderRadius.circular(8)),
        const SizedBox(height: 6),
        Text('Progres saat ini: ${a.progress} dari ${a.target} (${(a.ratio * 100).toInt()}%)', style: APText.muted),
        const SizedBox(height: 14),
      ],
      AppButton(label: 'Tutup', onPressed: () => Navigator.pop(ctx)),
    ]),
  );
}

/// Compact achievement badge, reused in Profile and the full screen.
class AchievementBadge extends StatelessWidget {
  final Achievement a;
  final double size;
  const AchievementBadge({super.key, required this.a, this.size = 64});

  @override
  Widget build(BuildContext context) {
    final on = a.unlocked;
    return GestureDetector(
      onTap: () => showAchievementDetailModal(context, a),
      child: Column(
        children: [
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: on ? APColors.blue : APColors.line,
              shape: BoxShape.circle,
            ),
            child:
                APGlyph(a.icon, color: on ? Colors.white : APColors.slate, size: size * 0.5),
          ),
          const SizedBox(height: 6),
          SizedBox(
            width: size + 16,
            child: Text(
              a.title,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: on ? APColors.ink : APColors.slate,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class AchievementsScreen extends StatelessWidget {
  const AchievementsScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(titleSpacing: 0, title: const Text('Pencapaian')),
        body: AnimatedBuilder(
          animation: StatsStore.instance,
          builder: (context, _) {
            final list = StatsStore.instance.achievementList;
            final unlocked = list.where((a) => a.unlocked).length;
            return RefreshIndicator(
              onRefresh: StatsStore.instance.refresh,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                children: [
                  const APCallout(title: 'Kumpulkan semua badge', script: 'sedikit lagi juara', image: 'assets/art/aktor_juara.webp', height: 180),
                  APCard(
                    color: APColors.navy,
                    child: Center(
                      child: APMeter(
                        value: unlocked,
                        total: list.length,
                        caption: 'dari ${list.length} badge terbuka',
                        color: APColors.lime,
                        textColor: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  for (final a in list) _AchievementTile(a: a),
                ],
              ),
            );
          },
        ),
      );
}

class _AchievementTile extends StatelessWidget {
  final Achievement a;
  const _AchievementTile({required this.a});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: APCard(
          onTap: () => showAchievementDetailModal(context, a),
          child: Row(children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(color: a.unlocked ? APColors.blue : APColors.cloud, shape: BoxShape.circle),
              child: APGlyph(a.icon, color: a.unlocked ? Colors.white : APColors.slate),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(a.title, style: APText.title),
                Text(a.desc, style: APText.muted),
                const SizedBox(height: 6),
                if (a.unlocked)
                  const APTag('Selesai', tone: APTone.success, icon: LucideIcons.check)
                else ...[
                  LinearProgressIndicator(value: a.ratio, minHeight: 6, borderRadius: BorderRadius.circular(6)),
                  const SizedBox(height: 4),
                  Text('${a.progress}/${a.target}', style: APText.muted),
                ],
              ]),
            ),
          ]),
        ),
      );
}
