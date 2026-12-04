import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_palette.dart';
import '../theme/app_typography.dart';
import 'coptic_cross.dart';
import 'luxe_widgets.dart';

/// Data model for a visible, illustrated Treasure or Service tile on Home.
class SacredShowcaseItem {
  final String title;
  final String subtitle;
  final String imageAsset;
  final IconData icon;
  final String? badge;
  final VoidCallback onTap;

  const SacredShowcaseItem({
    required this.title,
    required this.subtitle,
    required this.imageAsset,
    required this.icon,
    required this.onTap,
    this.badge,
  });
}

/// Reverent section header with Coptic cross ornament, Amiri title, subtitle & count pill.
class SacredSectionHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final String? countLabel;

  const SacredSectionHeader({
    super.key,
    required this.title,
    required this.subtitle,
    this.countLabel,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: p.gold.withValues(alpha: p.isDark ? 0.14 : 0.12),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: p.gold.withValues(alpha: 0.36)),
          ),
          child: Center(
            child: CopticCross(size: 16, color: p.gold),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.sacred(
                  fontSize: 21,
                  fontWeight: FontWeight.w700,
                  color: p.ink,
                  height: 1.2,
                ),
              ),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.ui(
                  fontSize: 11.5,
                  color: p.inkSecondary,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
        if (countLabel != null) ...[
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: p.goldSoft,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: p.goldBorder),
            ),
            child: Text(
              countLabel!,
              style: AppTypography.ui(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: p.gold,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// Wide full-bleed illustrated banner card (e.g., Holy Liturgies Sanctuary, Prayer Rope,
/// Inter-Church Resource Sharing) with protective Midnight Sapphire scrim (>= 9:1 contrast).
class SacredArtworkBannerCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final String imageAsset;
  final IconData icon;
  final String? badge;
  final double minHeight;
  final VoidCallback onTap;

  const SacredArtworkBannerCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.imageAsset,
    required this.icon,
    required this.onTap,
    this.badge,
    this.minHeight = 114,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return PressScale(
      scale: 0.98,
      onTap: () {
        HapticFeedback.lightImpact();
        onTap();
      },
      child: Container(
        constraints: BoxConstraints(minHeight: minHeight),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: p.gold.withValues(alpha: p.isDark ? 0.52 : 0.45),
            width: 1.1,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF050A18).withValues(alpha: p.isDark ? 0.46 : 0.16),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(21),
          child: Stack(
            children: [
              Positioned.fill(
                child: SafeAssetImage(
                  imageAsset,
                  fit: BoxFit.cover,
                ),
              ),
              // Directional Midnight Sapphire Scrim (stronger on RTL text side, warm art peek on left)
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.centerRight,
                      end: Alignment.centerLeft,
                      stops: const [0.0, 0.58, 1.0],
                      colors: [
                        const Color(0xFF0A1328).withValues(alpha: 0.93),
                        const Color(0xFF0E1B38).withValues(alpha: 0.78),
                        const Color(0xFF0A1328).withValues(alpha: 0.42),
                      ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                child: Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: const Color(0xFFEAC774).withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(15),
                        border: Border.all(
                          color: const Color(0xFFEAC774).withValues(alpha: 0.50),
                        ),
                      ),
                      child: Icon(
                        icon,
                        color: const Color(0xFFF3D891),
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (badge != null && badge!.isNotEmpty) ...[
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              margin: const EdgeInsets.only(bottom: 5),
                              decoration: BoxDecoration(
                                color: const Color(0xFFEAC774).withValues(alpha: 0.20),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: const Color(0xFFEAC774).withValues(alpha: 0.45),
                                  width: 0.8,
                                ),
                              ),
                              child: Text(
                                badge!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.ui(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: const Color(0xFFF6DF9E),
                                ),
                              ),
                            ),
                          ],
                          Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.ui(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFFFAF6EE),
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            subtitle,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.ui(
                              fontSize: 12,
                              color: const Color(0xFFD0DCF0),
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: const Color(0xFF0A1328).withValues(alpha: 0.55),
                        border: Border.all(
                          color: const Color(0xFFEAC774).withValues(alpha: 0.40),
                        ),
                      ),
                      child: const Icon(
                        Icons.chevron_left_rounded,
                        color: Color(0xFFF3D891),
                        size: 20,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 2-Column Illustrated Card with bespoke Coptic artwork, protective sapphire scrim,
/// golden icon badge, crisp title, and 1-2 line Arabic subtitle.
class SacredArtworkGridTile extends StatelessWidget {
  final SacredShowcaseItem item;
  final double imageHeight;

  const SacredArtworkGridTile({
    super.key,
    required this.item,
    this.imageHeight = 136,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return PressScale(
      scale: 0.97,
      onTap: () {
        HapticFeedback.lightImpact();
        item.onTap();
      },
      child: Container(
        constraints: BoxConstraints(minHeight: imageHeight),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: p.isDark
                ? const Color(0xFFEAC774).withValues(alpha: 0.24)
                : p.goldBorder.withValues(alpha: 0.55),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF050A18).withValues(alpha: p.isDark ? 0.42 : 0.14),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(19),
          child: Stack(
            children: [
              Positioned.fill(
                child: SafeAssetImage(
                  item.imageAsset,
                  fit: BoxFit.cover,
                ),
              ),
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: const [0.0, 0.42, 1.0],
                      colors: [
                        const Color(0xFF0A1328).withValues(alpha: 0.25),
                        const Color(0xFF0B152C).withValues(alpha: 0.72),
                        const Color(0xFF081022).withValues(alpha: 0.95),
                      ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: const Color(0xFF0A1328).withValues(alpha: 0.72),
                            borderRadius: BorderRadius.circular(11),
                            border: Border.all(
                              color: const Color(0xFFEAC774).withValues(alpha: 0.50),
                            ),
                          ),
                          child: Icon(
                            item.icon,
                            size: 17,
                            color: const Color(0xFFF3D891),
                          ),
                        ),
                        if (item.badge != null && item.badge!.isNotEmpty)
                          Flexible(
                            child: Container(
                              margin: const EdgeInsets.only(right: 6),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2.5,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFF0A1328).withValues(alpha: 0.76),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: const Color(0xFFEAC774).withValues(alpha: 0.45),
                                  width: 0.8,
                                ),
                              ),
                              child: Text(
                                item.badge!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.ui(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w700,
                                  color: const Color(0xFFF6DF9E),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const Spacer(),
                    Text(
                      item.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.ui(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFFFAF6EE),
                        height: 1.22,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      item.subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.ui(
                        fontSize: 10.6,
                        color: const Color(0xFFC8D6EC),
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Responsive 2-column grid of SacredArtworkGridTile items without fixed-height clipping.
class SacredArtworkTwoColumnGrid extends StatelessWidget {
  final List<SacredShowcaseItem> items;
  final double minCardHeight;

  const SacredArtworkTwoColumnGrid({
    super.key,
    required this.items,
    this.minCardHeight = 156,
  });

  @override
  Widget build(BuildContext context) {
    final textScale = MediaQuery.textScalerOf(context).scale(1.0).clamp(1.0, 1.4);
    final tileHeight = (minCardHeight * textScale).ceilToDouble();
    final rows = <Widget>[];
    for (int i = 0; i < items.length; i += 2) {
      final hasSecond = i + 1 < items.length;
      rows.add(
        SizedBox(
          height: tileHeight,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: SacredArtworkGridTile(
                  item: items[i],
                  imageHeight: tileHeight,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: hasSecond
                    ? SacredArtworkGridTile(
                        item: items[i + 1],
                        imageHeight: tileHeight,
                      )
                    : const SizedBox.shrink(),
              ),
            ],
          ),
        ),
      );
      if (i + 2 < items.length) {
        rows.add(const SizedBox(height: 11));
      }
    }
    return Column(children: rows);
  }
}
