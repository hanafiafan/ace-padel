import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../theme/app_theme.dart';
import '../utils/haptics.dart';

export '../theme/app_theme.dart';
export 'app_button.dart';
export 'app_empty_state.dart';
export 'ap_poster.dart';

/// Kartu putih bersudut besar, mengambang dengan bayangan biru tipis. Pakai [onTap] untuk kartu yang bisa ditekan.
class APCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? color;
  final bool selected;
  const APCard({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.onTap, this.color, this.selected = false});

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(APRadius.card), boxShadow: kCardShadow),
        child: Material(
          color: color ?? (selected ? APColors.blueSurface : APColors.surface),
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(APRadius.card),
            side: selected ? const BorderSide(color: APColors.blue, width: 2) : BorderSide.none,
          ),
          child: onTap == null
              ? Padding(padding: padding, child: child)
              : InkWell(
                  onTap: () {
                    APHaptics.light();
                    onTap!();
                  },
                  child: Padding(padding: padding, child: child),
                ),
        ),
      );
}

/// Judul bagian, opsional dengan satu aksi teks di kanan.
class SectionHeader extends StatelessWidget {
  final String title;
  final String? action;
  final VoidCallback? onAction;
  final String? art; // benda 3D kecil tanpa kotak di depan judul
  const SectionHeader(this.title, {super.key, this.action, this.onAction, this.art});

  @override
  Widget build(BuildContext context) => ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Row(children: [
          if (art != null) ...[Image.asset(art!, width: 36, height: 36, excludeFromSemantics: true), const SizedBox(width: 8)],
          Expanded(child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: APText.section)),
          if (action != null)
            TextButton(
              onPressed: () {
                APHaptics.light();
                onAction?.call();
              },
              child: Text(action!),
            ),
        ]),
      );
}

/// Pilihan bulat (filter, kategori, durasi, slot).
class APChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final IconData? icon;
  const APChip(this.label, {super.key, this.selected = false, this.onTap, this.icon});

  @override
  Widget build(BuildContext context) => ChoiceChip(
        label: Text(label),
        labelStyle: GoogleFonts.plusJakartaSans(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: selected ? Colors.white : (onTap == null ? APColors.slate : APColors.ink),
        ),
        avatar: icon == null ? null : Icon(icon, size: 15, color: selected ? Colors.white : APColors.slate),
        selected: selected,
        onSelected: onTap == null
            ? null
            : (_) {
                APHaptics.light();
                onTap!();
              },
      );
}

/// Deretan chip yang bisa digeser.
class APChipRow extends StatelessWidget {
  final List<Widget> children;
  final EdgeInsetsGeometry padding;
  const APChipRow({super.key, required this.children, this.padding = EdgeInsets.zero});

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: padding,
        child: Row(children: [
          for (final c in children) Padding(padding: const EdgeInsets.only(right: 8), child: c),
        ]),
      );
}

enum APTone { neutral, blue, success, warning, danger, lime }

/// Label status kecil.
class APTag extends StatelessWidget {
  final String label;
  final APTone tone;
  final IconData? icon;
  const APTag(this.label, {super.key, this.tone = APTone.neutral, this.icon});

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (tone) {
      APTone.neutral => (APColors.cloud, APColors.slate),
      APTone.blue => (APColors.blueSurface, APColors.blue),
      APTone.success => (APColors.successLight, APColors.success),
      APTone.warning => (APColors.warningLight, APColors.warning),
      APTone.danger => (APColors.dangerLight, APColors.danger),
      APTone.lime => (APColors.lime, APColors.onLime),
    };
    return DecoratedBox(
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icon != null) ...[Icon(icon, size: 12, color: fg), const SizedBox(width: 4)],
          Text(label, style: TextStyle(color: fg, fontSize: 11.5, fontWeight: FontWeight.w700)),
        ]),
      ),
    );
  }
}

/// Angka besar dengan keterangan, untuk ringkasan statistik.
class APStat extends StatelessWidget {
  final String value;
  final String label;
  const APStat(this.value, this.label, {super.key});

  @override
  Widget build(BuildContext context) => Column(mainAxisSize: MainAxisSize.min, children: [
        FittedBox(child: Text(value, style: APText.price.copyWith(fontSize: 24))),
        const SizedBox(height: 2),
        Text(label, textAlign: TextAlign.center, style: APText.muted),
      ]);
}

/// Baris "label .... nilai" untuk rincian harga dan struk.
class APKeyValue extends StatelessWidget {
  final String label;
  final String value;
  final bool strong;
  final Color? color;
  const APKeyValue(this.label, this.value, {super.key, this.strong = false, this.color});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(child: Text(label, style: strong ? APText.title : APText.muted.copyWith(fontSize: 13.5))),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: strong
                  ? APText.price.copyWith(color: color)
                  : TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: color ?? APColors.ink),
            ),
          ),
        ]),
      );
}

/// Daftar menu dalam satu kartu, dipisah garis.
class APMenu extends StatelessWidget {
  final List<Widget> children;
  const APMenu({super.key, required this.children});

  @override
  Widget build(BuildContext context) => APCard(
        padding: EdgeInsets.zero,
        child: Column(children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) const Divider(indent: 56),
            children[i],
          ],
        ]),
      );
}

class APMenuTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool danger;
  const APMenuTile({super.key, required this.icon, required this.title, this.subtitle, this.trailing, this.onTap, this.danger = false});

  @override
  Widget build(BuildContext context) => ListTile(
        minTileHeight: 60,
        leading: Icon(icon, size: 20, color: danger ? APColors.danger : APColors.blue),
        title: Text(title, style: danger ? APText.title.copyWith(color: APColors.danger) : null),
        subtitle: subtitle == null ? null : Text(subtitle!),
        trailing: trailing ?? (onTap == null ? null : const Icon(LucideIcons.chevronRight, size: 18, color: APColors.slate)),
        onTap: onTap == null
            ? null
            : () {
                APHaptics.light();
                onTap!();
              },
      );
}

/// Bar aksi utama yang menempel di bawah layar.
class APBottomBar extends StatelessWidget {
  final Widget child;
  const APBottomBar({super.key, required this.child});

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: const BoxDecoration(color: APColors.surface, border: Border(top: BorderSide(color: APColors.line))),
        child: SafeArea(top: false, child: Padding(padding: const EdgeInsets.fromLTRB(20, 12, 20, 12), child: child)),
      );
}

/// Bingkai lembar bawah: pegangan, judul, isi yang bisa digulir.
class APSheet extends StatelessWidget {
  final String title;
  final List<Widget> children;
  const APSheet({super.key, required this.title, required this.children});

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Center(
                child: Container(
                    width: 36, height: 4, decoration: BoxDecoration(color: APColors.lineDark, borderRadius: BorderRadius.circular(2))),
              ),
              const SizedBox(height: 16),
              Text(title, style: APText.section),
              const SizedBox(height: 12),
              ...children,
            ]),
          ),
        ),
      );
}
