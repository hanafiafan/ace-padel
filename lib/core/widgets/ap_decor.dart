import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// `ListView(children: …)` dengan pull-to-refresh opsional.
class APList extends StatelessWidget {
  final EdgeInsetsGeometry? padding;
  final List<Widget> children;
  final bool shrinkWrap;
  final ScrollPhysics? physics;
  final ScrollController? controller;
  /// Adds pull-to-refresh.
  final Future<void> Function()? onRefresh;
  const APList({super.key, this.padding, required this.children, this.shrinkWrap = false, this.physics, this.controller, this.onRefresh});

  @override
  Widget build(BuildContext context) {
    final list = ListView(
      padding: padding,
      shrinkWrap: shrinkWrap,
      physics: onRefresh != null ? const AlwaysScrollableScrollPhysics() : physics,
      controller: controller,
      children: children,
    );
    return onRefresh == null ? list : RefreshIndicator(onRefresh: onRefresh!, child: list);
  }
}

/// Ikon raket padel (digambar sendiri; Lucide tidak punya). Dipakai seperti
/// `Icon`: warna & ukuran default mengikuti IconTheme, jadi aman di NavigationBar.
class APRacketIcon extends StatelessWidget {
  final double? size;
  final Color? color;
  const APRacketIcon({super.key, this.size, this.color});

  @override
  Widget build(BuildContext context) {
    final t = IconTheme.of(context);
    final s = size ?? t.size ?? 24;
    return Center(
      widthFactor: 1,
      heightFactor: 1,
      child: SizedBox.square(
        dimension: s,
        child: CustomPaint(painter: _RacketIconPainter(color ?? t.color ?? Colors.black, s)),
      ),
    );
  }
}

class _RacketIconPainter extends CustomPainter {
  final Color color;
  final double s;
  _RacketIconPainter(this.color, this.s);

  @override
  void paint(Canvas c, Size size) {
    final w = s / 12; // 2px pada ukuran 24
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = w
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    c.save();
    c.translate(s / 2, s / 2);
    c.rotate(math.pi / 8); // Dinamis 22.5 derajat sudut smash
    c.translate(-s / 2, -s / 2);

    // Kepala raket: bentuk diamond/teardrop padel modern
    final head = Path()
      ..moveTo(s * .5, s * .04)
      ..cubicTo(s * .86, s * .04, s * .90, s * .42, s * .62, s * .64)
      ..lineTo(s * .38, s * .64)
      ..cubicTo(s * .10, s * .42, s * .14, s * .04, s * .5, s * .04)
      ..close();
    c.drawPath(head, p);

    // Aerodynamic bridge/throat
    final bridge = Path()
      ..moveTo(s * .42, s * .64)
      ..lineTo(s * .46, s * .72)
      ..moveTo(s * .58, s * .64)
      ..lineTo(s * .54, s * .72);
    c.drawPath(bridge, p..strokeWidth = w * 0.9);

    // Grip handle bertekstur
    final fill = Paint()..color = color;
    c.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(s * .43, s * .72, s * .14, s * .25), Radius.circular(s * .03)),
      fill,
    );

    // Lubang perforasi sweet-spot (5 lubang)
    for (final o in [
      const Offset(.38, .20),
      const Offset(.62, .20),
      const Offset(.50, .32),
      const Offset(.38, .44),
      const Offset(.62, .44),
    ]) {
      c.drawCircle(Offset(s * o.dx, s * o.dy), w * .48, fill);
    }
    c.restore();
  }

  @override
  bool shouldRepaint(covariant _RacketIconPainter o) => o.color != color || o.s != s;
}

/// Emblem resmi Ace Padel: Chamfer shield volt-lime dengan siluet raket padel
/// berlubang dan aksen bola kinetik melesat.
class AceLogoEmblem extends StatelessWidget {
  final double size;
  final bool withGlow;
  const AceLogoEmblem({super.key, this.size = 36, this.withGlow = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFEAFF66), APColors.lime, Color(0xFFA6CC00)],
        ),
        borderRadius: BorderRadius.circular(size * 0.28),
        boxShadow: withGlow
            ? [
                BoxShadow(
                  color: APColors.lime.withValues(alpha: 0.55),
                  blurRadius: size * 0.45,
                  offset: Offset(0, size * 0.12),
                ),
              ]
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.18),
                  blurRadius: size * 0.2,
                  offset: Offset(0, size * 0.08),
                ),
              ],
      ),
      child: Center(
        child: SizedBox.square(
          dimension: size * 0.62,
          child: CustomPaint(
            painter: _RacketIconPainter(const Color(0xFF070B24), size * 0.62),
          ),
        ),
      ),
    );
  }
}

/// Penanda ikon khusus (Lucide tidak punya raket/bola padel). Dipakai di data
/// yang bertipe IconData; tampilkan lewat [APGlyph].
const kRacketIcon = IconData(0xE9A01);
const kBallIcon = IconData(0xE9A02);

/// `Icon` yang paham [kRacketIcon]/[kBallIcon]; selain itu sama dengan Icon biasa.
class APGlyph extends StatelessWidget {
  final IconData icon;
  final Color? color;
  final double? size;
  const APGlyph(this.icon, {super.key, this.color, this.size});

  @override
  Widget build(BuildContext context) {
    if (icon == kRacketIcon) return APRacketIcon(color: color, size: size);
    if (icon == kBallIcon) return APBallIcon(color: color, size: size);
    return Icon(icon, color: color, size: size);
  }
}

/// Bola tenis/padel: lingkaran dengan dua jahitan melengkung.
class APBallIcon extends StatelessWidget {
  final double? size;
  final Color? color;
  const APBallIcon({super.key, this.size, this.color});

  @override
  Widget build(BuildContext context) {
    final t = IconTheme.of(context);
    final s = size ?? t.size ?? 24;
    return Center(
      widthFactor: 1,
      heightFactor: 1,
      child: SizedBox.square(
        dimension: s,
        child: CustomPaint(painter: _BallIconPainter(color ?? t.color ?? Colors.black, s)),
      ),
    );
  }
}

class _BallIconPainter extends CustomPainter {
  final Color color;
  final double s;
  _BallIconPainter(this.color, this.s);

  @override
  void paint(Canvas c, Size size) {
    final w = s / 12;
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = w
      ..strokeCap = StrokeCap.round;
    final r = s / 2 - w / 2;
    final ctr = Offset(s / 2, s / 2);
    c.drawCircle(ctr, r, p);
    // jahitan: dua busur dari lingkaran bantu di kiri & kanan, dipotong oleh bola
    c.save();
    c.clipPath(Path()..addOval(Rect.fromCircle(center: ctr, radius: r)));
    c.drawCircle(Offset(s * -.18, s * .5), s * .62, p);
    c.drawCircle(Offset(s * 1.18, s * .5), s * .62, p);
    c.restore();
  }

  @override
  bool shouldRepaint(covariant _BallIconPainter o) => o.color != color || o.s != s;
}

