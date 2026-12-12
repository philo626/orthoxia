import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/services/nativity_kiahk_service.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/widgets/coptic_cross.dart';
import '../../../core/widgets/luxe_widgets.dart';
import '../nativity_kiahk_hub_view.dart';

/// Seasonal Nativity Fast & Month of Kiahk Hero Card for the Laity Home Dashboard.
/// Automatically appears throughout Nativity Fast (Nov 25 - Jan 6), Kiahk, and Nativity Feast (Jan 7 - 10),
/// then gracefully hides once the season concludes.
class NativityKiahkHomeCard extends StatelessWidget {
  final DateTime? overrideNow;

  const NativityKiahkHomeCard({super.key, this.overrideNow});

  @override
  Widget build(BuildContext context) {
    final status = NativityKiahkService.getStatus(overrideNow);
    if (!status.isActiveSeason) return const SizedBox.shrink();

    final todayStar = NativityKiahkService.starForDay(status.fastDayNumber);

    return PressScale(
      scale: 0.985,
      onTap: () {
        HapticFeedback.selectionClick();
        Navigator.push(
          context,
          luxeRoute(const NativityKiahkHubView(initialTabIndex: 0)),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: const Color(0xFFEAC774).withValues(alpha: 0.72),
            width: 1.4,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF0A142C).withValues(alpha: 0.35),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(22.5),
          child: Stack(
            children: [
              Positioned.fill(
                child: Image.asset(
                  'assets/images/banner_nativity_fast.jpg',
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) =>
                      Container(color: const Color(0xFF0E1B3B)),
                ),
              ),
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topRight,
                      end: Alignment.bottomLeft,
                      colors: [
                        const Color(0xFF0D1A38).withValues(alpha: 0.45),
                        const Color(0xFF070F22).withValues(alpha: 0.94),
                      ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEAC774),
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.auto_awesome_rounded,
                                  size: 13,
                                  color: Color(0xFF141008),
                                ),
                                const SizedBox(width: 4),
                                Flexible(
                                  child: Text(
                                    status.isNativityFeast
                                        ? 'إخريستوس آفماسي!'
                                        : 'اليوم ${status.fastDayNumber} / ٤٣ • باقي ${status.daysUntilNativity} يوم',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.cairo(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w900,
                                      color: const Color(0xFF141008),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        const CopticCross(size: 16, color: Color(0xFFEAC774)),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      status.headlineAr,
                      style: GoogleFonts.amiri(
                        fontSize: 23,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'نجمة النهارده: ${todayStar.title} — «${todayStar.prophecyRef}»',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.cairo(
                        fontSize: 11.8,
                        color: const Color(0xFFF3D591),
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        _quickTabPill(
                          context,
                          icon: Icons.star_rounded,
                          label: '٤٣ نجمة',
                          tabIdx: 0,
                        ),
                        const SizedBox(width: 7),
                        _quickTabPill(
                          context,
                          icon: Icons.local_fire_department_rounded,
                          label: 'خيمة كيهك',
                          tabIdx: 1,
                        ),
                        const SizedBox(width: 7),
                        _quickTabPill(
                          context,
                          icon: Icons.card_giftcard_rounded,
                          label: 'كارت معايدة',
                          tabIdx: 3,
                        ),
                      ],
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

  Widget _quickTabPill(
    BuildContext context, {
    required IconData icon,
    required String label,
    required int tabIdx,
  }) {
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          HapticFeedback.selectionClick();
          Navigator.push(
            context,
            luxeRoute(NativityKiahkHubView(initialTabIndex: tabIdx)),
          );
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: const Color(0xFFEAC774).withValues(alpha: 0.5),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 14, color: const Color(0xFFEAC774)),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.cairo(
                    fontSize: 10.8,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Seasonal Nativity Fast & Kiahk Pastoral Pack for the Priest Home Dashboard:
/// - 1-tap Kiahk & Nativity Altar Chants / Responses Sheet
/// - 1-tap Personalized WhatsApp/Parish Greetings for Confession Children
/// - Direct link to the full Nativity & Kiahk Hub & Greeting Card Studio
class PriestNativityKiahkCard extends StatelessWidget {
  final String priestFullName;
  final String churchName;
  final DateTime? overrideNow;

  const PriestNativityKiahkCard({
    super.key,
    required this.priestFullName,
    required this.churchName,
    this.overrideNow,
  });

  @override
  Widget build(BuildContext context) {
    final status = NativityKiahkService.getStatus(overrideNow);
    if (!status.isActiveSeason) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: const Color(0xFFEAC774).withValues(alpha: 0.65),
          width: 1.3,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0A142C).withValues(alpha: 0.3),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20.5),
        child: Stack(
          children: [
            Positioned.fill(
              child: Image.asset(
                'assets/images/banner_kiahk_tent.jpg',
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) =>
                    Container(color: const Color(0xFF102044)),
              ),
            ),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                    colors: [
                      const Color(0xFF101F42).withValues(alpha: 0.62),
                      const Color(0xFF081022).withValues(alpha: 0.95),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(15),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const CopticCross(size: 16, color: Color(0xFFEAC774)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'موسم صوم الميلاد وشهر كيهك • ركن قدس أبونا',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.cairo(
                            fontSize: 11.5,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFFF3D591),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    status.isNativityFeast
                        ? 'كل سنة وقدسك طيب — إخريستوس آفماسي!'
                        : 'اليوم ${status.fastDayNumber} من ٤٣ • فاضل ${status.daysUntilNativity} يوم على عيد الميلاد',
                    style: GoogleFonts.amiri(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () => _openAltarChantsSheet(context),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFEAC774),
                            foregroundColor: const Color(0xFF141008),
                            padding: const EdgeInsets.symmetric(
                              vertical: 10,
                              horizontal: 8,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.auto_stories_rounded, size: 15),
                              const SizedBox(width: 5),
                              Flexible(
                                child: Text(
                                  'أرباع ومردّات المذبح',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.cairo(
                                    fontSize: 11.2,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => _openParishGreetingsSheet(context),
                          style: OutlinedButton.styleFrom(
                            backgroundColor: Colors.white.withValues(alpha: 0.08),
                            foregroundColor: const Color(0xFFFFFAF0),
                            side: BorderSide(
                              color: const Color(0xFFEAC774).withValues(alpha: 0.65),
                            ),
                            padding: const EdgeInsets.symmetric(
                              vertical: 10,
                              horizontal: 8,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(
                                Icons.send_rounded,
                                size: 14,
                                color: Color(0xFFEAC774),
                              ),
                              const SizedBox(width: 5),
                              Flexible(
                                child: Text(
                                  'معايدة لأولادك',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.cairo(
                                    fontSize: 11.2,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  TextButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        luxeRoute(const NativityKiahkHubView(initialTabIndex: 1)),
                      );
                    },
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.auto_awesome_rounded,
                          size: 15,
                          color: Color(0xFFF3D591),
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            'فتح خيمة كيهك الكاملة وصانع كروت المعايدة',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.cairo(
                              fontSize: 11.5,
                              fontWeight: FontWeight.bold,
                              color: const Color(0xFFF3D591),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openAltarChantsSheet(BuildContext context) {
    final p = context.palette;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        height: MediaQuery.of(ctx).size.height * 0.8,
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 22),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          border: Border(top: BorderSide(color: p.goldBorder)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: p.border,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'أرباع ومردّات كيهك والميلاد للمذبح',
              style: GoogleFonts.amiri(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: p.ink,
              ),
            ),
            Text(
              'نصوص قبطية وعربية سريعة لقدس أبونا في عشية وباكر وقداسات كيهك وليلة العيد.',
              style: GoogleFonts.cairo(fontSize: 11.5, color: p.inkMuted),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: ListView.separated(
                itemCount: NativityKiahkService.priestKiahkChants.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (_, idx) {
                  final c = NativityKiahkService.priestKiahkChants[idx];
                  return Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: p.surfaceSubtle,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: p.goldBorder.withValues(alpha: 0.7)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          c.title,
                          style: GoogleFonts.amiri(
                            fontSize: 19,
                            fontWeight: FontWeight.bold,
                            color: p.ink,
                          ),
                        ),
                        Text(
                          c.timing,
                          style: GoogleFonts.cairo(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: p.gold,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          c.copticText,
                          style: TextStyle(
                            fontFamily: 'Coptic',
                            fontSize: 15,
                            color: p.accent,
                            height: 1.55,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          c.arabicText,
                          style: GoogleFonts.amiri(
                            fontSize: 17.5,
                            color: p.ink,
                            height: 1.6,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'ملاحظة طقسية: ${c.note}',
                          style: GoogleFonts.cairo(
                            fontSize: 11,
                            color: p.inkMuted,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openParishGreetingsSheet(BuildContext context) {
    final p = context.palette;
    final greetings = NativityKiahkService.buildPriestGreetings(
      priestFullName: priestFullName,
      churchName: churchName,
    );
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        height: MediaQuery.of(ctx).size.height * 0.75,
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 22),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          border: Border(top: BorderSide(color: p.goldBorder)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: p.border,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'رسائل معايدة وتهنئة لأولاد قدسك',
              style: GoogleFonts.amiri(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: p.ink,
              ),
            ),
            Text(
              'اضغط أي رسالة لمشاركتها فوراً على جروب واتساب الكنيسة أو أولاد الاعتراف:',
              style: GoogleFonts.cairo(fontSize: 11.5, color: p.inkMuted),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: ListView.separated(
                itemCount: greetings.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (_, idx) {
                  final g = greetings[idx];
                  return InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () {
                      HapticFeedback.lightImpact();
                      Navigator.pop(ctx);
                      SharePlus.instance.share(ShareParams(text: g.body));
                    },
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: p.surfaceSubtle,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: p.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  g.title,
                                  style: GoogleFonts.cairo(
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    color: p.ink,
                                  ),
                                ),
                              ),
                              Icon(Icons.share_rounded, size: 17, color: p.gold),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            g.audience,
                            style: GoogleFonts.cairo(
                              fontSize: 10.5,
                              fontWeight: FontWeight.bold,
                              color: p.accent,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            g.body,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.cairo(
                              fontSize: 11.8,
                              color: p.inkSecondary,
                              height: 1.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
