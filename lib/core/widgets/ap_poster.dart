import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'app_button.dart';

/// Poster gaya hellens: biru bergradasi, grid tipis, lingkaran lime, foto potongan,
/// judul putih dengan baris kedua lime, dan satu baris tulisan tangan.
class APPoster extends StatelessWidget {
  final String title;
  final String? accent;
  final String? script;
  final String? cta;
  final VoidCallback? onTap;
  final String? image; // PNG/WebP transparan
  final double height;
  final double imageWidth; // bagian lebar poster untuk gambar
  final bool circle;
  final double pop; // tinggi gambar yang menyembul di atas kartu

  const APPoster({
    super.key,
    required this.title,
    this.accent,
    this.script,
    this.cta,
    this.onTap,
    this.image,
    this.height = 200,
    this.imageWidth = .46,
    this.circle = true,
    this.pop = 0,
  });

  @override
  Widget build(BuildContext context) {
    final size = height >= 220 ? 34.0 : 26.0;
    final card = ClipRRect(
      borderRadius: BorderRadius.circular(APRadius.card),
      child: CustomPaint(
          painter: const _PosterPainter(),
          child: LayoutBuilder(builder: (context, box) {
            final art = image == null ? 0.0 : box.maxWidth * imageWidth;
            return Stack(children: [
              if (image != null) ...[
                if (circle)
                  Positioned(
                    right: art * .05,
                    bottom: -art * .18,
                    width: art * .9,
                    height: art * .9,
                    child: const DecoratedBox(decoration: BoxDecoration(color: APColors.lime, shape: BoxShape.circle)),
                  ),
              ],
              Positioned.fill(
                right: image == null ? 0 : art * .86,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 18, 4, 20),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: box.maxWidth - (image == null ? 24 : art * .86) - 24),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                        Text.rich(
                          TextSpan(text: title, children: [
                            if (accent != null) TextSpan(text: '\n$accent', style: const TextStyle(color: APColors.lime)),
                          ]),
                          style: APText.display(size, color: Colors.white, height: 1.02),
                        ),
                        if (script != null) ...[
                          const SizedBox(height: 8),
                          Transform.rotate(angle: -.05, child: Text(script!, style: APText.script(size * .62))),
                        ],
                        if (cta != null) ...[
                          const SizedBox(height: 16),
                          IgnorePointer(
                            ignoring: onTap == null,
                            child: AppButton(label: cta!, variant: AppButtonVariant.lime, height: 42, onPressed: onTap ?? () {}),
                          ),
                        ],
                      ]),
                    ),
                  ),
                ),
              ),
            ]);
          }),
        ),
    );
    // gambar di luar kartu supaya kepala dan raket bisa menyembul
    final poster = SizedBox(
      height: height + pop,
      child: LayoutBuilder(
        builder: (context, box) => Stack(children: [
          Positioned(left: 0, right: 0, bottom: 0, height: height, child: card),
          if (image != null)
            Positioned(
              right: 0,
              bottom: 0,
              top: pop > 0 ? 0 : 10,
              width: box.maxWidth * imageWidth,
              child: IgnorePointer(
                child: ClipRRect(
                  borderRadius: const BorderRadius.only(bottomRight: Radius.circular(APRadius.card)),
                  child: Image.asset(image!, fit: BoxFit.contain, alignment: Alignment.bottomCenter, excludeFromSemantics: true),
                ),
              ),
            ),
        ]),
      ),
    );
    if (onTap == null) return poster;
    return Semantics(button: true, child: GestureDetector(onTap: onTap, child: poster));
  }
}

class _PosterPainter extends CustomPainter {
  const _PosterPainter();

  @override
  void paint(Canvas canvas, Size s) {
    final r = Offset.zero & s;
    canvas.drawRect(
      r,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(.45, -.1),
          radius: 1.15,
          colors: [APColors.blueLight, APColors.blue, APColors.blueDeep],
          stops: [0, .5, 1],
        ).createShader(r),
    );
    final grid = Paint()..color = const Color(0x12FFFFFF);
    for (var x = 28.0; x < s.width; x += 44) {
      canvas.drawRect(Rect.fromLTWH(x, 0, 1, s.height), grid);
    }
    for (var y = 28.0; y < s.height; y += 44) {
      canvas.drawRect(Rect.fromLTWH(0, y, s.width, 1), grid);
    }
  }

  @override
  bool shouldRepaint(_PosterPainter old) => false;
}

/// Ajakan tanpa kotak: aktor atau benda berdiri langsung di latar halaman.
class APCallout extends StatelessWidget {
  final String title;
  final String? script;
  final String? cta;
  final VoidCallback? onTap;
  final String image;
  final bool imageLeft;
  final double height;
  const APCallout({super.key, required this.title, required this.image, this.script, this.cta, this.onTap, this.imageLeft = false, this.height = 170});

  @override
  Widget build(BuildContext context) {
    final art = Expanded(
      flex: 4,
      child: Image.asset(image, height: height, fit: BoxFit.contain, alignment: Alignment.bottomCenter, excludeFromSemantics: true),
    );
    final text = Expanded(
      flex: 5,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
        Text(title, style: APText.display(24)),
        if (script != null) ...[
          const SizedBox(height: 4),
          Text(script!, style: APText.script(19, color: APColors.blue)),
        ],
        if (cta != null) ...[
          const SizedBox(height: 12),
          AppButton(label: cta!, height: 42, onPressed: onTap),
        ],
      ]),
    );
    return Row(children: imageLeft ? [art, const SizedBox(width: 12), text] : [text, const SizedBox(width: 12), art]);
  }
}

class APBar {
  final String label;
  final num value;
  final String? text; // angka di atas batang
  final bool now;
  const APBar(this.label, this.value, {this.text, this.now = false});
}

/// Grafik batang membulat: biru untuk puncak, lime untuk "sekarang", navy untuk sisanya.
class APBars extends StatelessWidget {
  final List<APBar> bars;
  final double height;
  const APBars(this.bars, {super.key, this.height = 140});

  @override
  Widget build(BuildContext context) {
    final peak = bars.fold<num>(1, (p, b) => math.max(p, b.value));
    return SizedBox(
      height: height,
      child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        for (final b in bars)
          Expanded(
            child: Semantics(
              label: '${b.label}: ${b.text ?? b.value}',
              excludeSemantics: true,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                  Text(b.value == 0 ? '' : b.text ?? '${b.value}', maxLines: 1, style: APText.display(13)),
                  const SizedBox(height: 4),
                  Container(
                    height: 12 + (height - 52) * (b.value / peak),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      color: b.now
                          ? APColors.lime
                          : b.value == 0
                              ? APColors.line
                              : b.value == peak
                                  ? APColors.blue
                                  : APColors.navy,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(b.label, maxLines: 1, overflow: TextOverflow.clip, style: APText.muted.copyWith(fontSize: 11)),
                ]),
              ),
            ),
          ),
      ]),
    );
  }
}

/// Busur 44 garis dengan angka besar di tengah.
class APMeter extends StatelessWidget {
  final int value;
  final int total;
  final String caption;
  final Color color;
  final Color textColor;
  const APMeter({super.key, required this.value, required this.total, required this.caption, this.color = APColors.blue, this.textColor = APColors.ink});

  @override
  Widget build(BuildContext context) => Semantics(
        label: '$value dari $total $caption',
        excludeSemantics: true,
        child: SizedBox(
          width: 168,
          height: 132,
          child: CustomPaint(
            painter: _MeterPainter(total == 0 ? 0 : (value / total).clamp(0, 1).toDouble(), color, textColor.withValues(alpha: .16)),
            child: Padding(
              padding: const EdgeInsets.only(top: 42),
              child: Column(children: [
                Text('$value', style: APText.display(38, color: textColor, height: 1)),
                const SizedBox(height: 4),
                Text(caption, textAlign: TextAlign.center, style: APText.muted.copyWith(color: textColor.withValues(alpha: .7), fontSize: 11.5)),
              ]),
            ),
          ),
        ),
      );
}

class _MeterPainter extends CustomPainter {
  final double fill;
  final Color on, off;
  const _MeterPainter(this.fill, this.on, this.off);

  @override
  void paint(Canvas canvas, Size s) {
    const n = 44;
    final c = Offset(s.width / 2, s.width / 2);
    final r = s.width / 2 - 4;
    for (var i = 0; i < n; i++) {
      final a = math.pi * (150 + i * 240 / (n - 1)) / 180;
      final dir = Offset(math.cos(a), math.sin(a));
      canvas.drawLine(
        c + dir * (r - 14),
        c + dir * r,
        Paint()
          ..color = i < (fill * n).round() ? on : off
          ..strokeWidth = 4
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(_MeterPainter old) => old.fill != fill || old.on != on;
}
