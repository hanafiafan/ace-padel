import 'package:flutter/material.dart';

/// Bentuk kartu/tombol standar aplikasi (sudut membulat).
class ChamferBorder extends OutlinedBorder {
  final double br;
  final double tl;
  const ChamferBorder({this.br = 14, this.tl = 0, super.side});

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.all(side.width);

  // shortcut: nama "Chamfer" dipertahankan agar pemanggil tidak berubah; kini sudut membulat biasa.
  Path _path(Rect r) =>
      Path()..addRRect(RRect.fromRectAndRadius(r, const Radius.circular(12)));

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) => _path(rect.deflate(side.width));
  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) => _path(rect);

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    if (side.style == BorderStyle.none) return;
    canvas.drawPath(_path(rect.deflate(side.width / 2)), side.toPaint());
  }

  @override
  ChamferBorder copyWith({BorderSide? side}) => ChamferBorder(br: br, tl: tl, side: side ?? this.side);
  @override
  OutlinedBorder scale(double t) => ChamferBorder(br: br * t, tl: tl * t, side: side.scale(t));
}

