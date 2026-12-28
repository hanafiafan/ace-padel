import 'dart:async';
import 'package:flutter/material.dart';
import '../../services/api_service.dart';
import '../theme/app_theme.dart';
import '../utils/haptics.dart';
import 'ap_poster.dart';

/// Bundled asset (`assets/...`) or a server path (`/img/..`, `/uploads/..`).
ImageProvider apImageProvider(String src) => src.startsWith('assets/')
    ? AssetImage(src) as ImageProvider
    : NetworkImage(ApiService.instance.absUrl(src));

/// Image from a bundled asset when present, else from the server (`fallbackUrl`).
Widget apImg(
  String src, {
  String fallbackUrl = '',
  double? width,
  double? height,
  BoxFit fit = BoxFit.cover,
  Alignment alignment = Alignment.center,
  ImageErrorWidgetBuilder? errorBuilder,
}) {
  final err = errorBuilder ?? (_, __, ___) => const ColoredBox(color: APColors.blueDark);
  if (src.isEmpty && fallbackUrl.isEmpty) return Builder(builder: (c) => err(c, 'empty', null));
  if (src.startsWith('assets/')) {
    return Image.asset(src, width: width, height: height, fit: fit, alignment: alignment,
        errorBuilder: fallbackUrl.isEmpty
            ? err
            : (c, e, s) => Image.network(ApiService.instance.absUrl(fallbackUrl),
                width: width, height: height, fit: fit, alignment: alignment, errorBuilder: err));
  }
  return Image.network(ApiService.instance.absUrl(src.isEmpty ? fallbackUrl : src),
      width: width, height: height, fit: fit, alignment: alignment, errorBuilder: err);
}

/// Photo with a bottom-weighted black scrim, so text on top stays legible.
class APPhoto extends StatelessWidget {
  final String asset;
  final Alignment alignment;
  final double scrim; // 0..1 strength of the dark overlay
  final Widget? child;
  final String fallbackUrl;
  const APPhoto({super.key, required this.asset, this.fallbackUrl = '', this.alignment = Alignment.center, this.scrim = .72, this.child});

  @override
  Widget build(BuildContext context) => Stack(fit: StackFit.expand, children: [
        apImg(asset, fallbackUrl: fallbackUrl, alignment: alignment),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Colors.black.withValues(alpha: .08), Colors.black.withValues(alpha: scrim)],
            ),
          ),
        ),
        if (child != null) child!,
      ]);
}

class APBannerData {
  final String title;
  final String accent;
  final String script;
  final String cta;
  final String image;
  final VoidCallback onTap;
  const APBannerData({
    required this.title,
    required this.accent,
    required this.script,
    required this.cta,
    required this.image,
    required this.onTap,
  });
}

/// Auto-advancing poster carousel with a pill indicator.
class APBannerCarousel extends StatefulWidget {
  final List<APBannerData> banners;
  final double height;
  const APBannerCarousel({super.key, required this.banners, this.height = 196});

  @override
  State<APBannerCarousel> createState() => _APBannerCarouselState();
}

class _APBannerCarouselState extends State<APBannerCarousel> {
  final _c = PageController(viewportFraction: .92);
  int _i = 0;
  Timer? _t;

  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!_c.hasClients || widget.banners.length < 2) return;
      _c.animateToPage((_i + 1) % widget.banners.length, duration: const Duration(milliseconds: 500), curve: Curves.easeOutCubic);
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      SizedBox(
        height: widget.height,
        child: PageView.builder(
          controller: _c,
          itemCount: widget.banners.length,
          onPageChanged: (i) => setState(() => _i = i),
          itemBuilder: (_, i) {
            final b = widget.banners[i];
            return Padding(
              padding: const EdgeInsets.only(right: 10),
              child: APPoster(
                height: widget.height,
                title: b.title,
                accent: b.accent,
                script: b.script,
                cta: b.cta,
                image: b.image,
                onTap: () {
                  APHaptics.light();
                  b.onTap();
                },
              ),
            );
          },
        ),
      ),
      const SizedBox(height: 10),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        for (var i = 0; i < widget.banners.length; i++)
          AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            margin: const EdgeInsets.symmetric(horizontal: 2.5),
            width: i == _i ? 18 : 6,
            height: 6,
            decoration: BoxDecoration(
              color: i == _i ? APColors.blue : APColors.lineDark,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
      ]),
    ]);
  }
}

class APQuickAction {
  final String image;
  final String label;
  final VoidCallback onTap;
  const APQuickAction(this.image, this.label, this.onTap);
}

/// Empat aksi utama: benda 3D di ubin putih.
class APQuickActions extends StatelessWidget {
  final List<APQuickAction> actions;
  const APQuickActions({super.key, required this.actions});

  @override
  Widget build(BuildContext context) => Row(children: [
        for (final a in actions)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Semantics(
                button: true,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    APHaptics.light();
                    a.onTap();
                  },
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    AspectRatio(
                      aspectRatio: 1,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: APColors.surface,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: kCardShadow,
                        ),
                        child: Padding(padding: const EdgeInsets.all(8), child: Image.asset(a.image, cacheWidth: 256)),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(a.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: APColors.ink, fontSize: 12.5, fontWeight: FontWeight.w700)),
                  ]),
                ),
              ),
            ),
          ),
      ]);
}
