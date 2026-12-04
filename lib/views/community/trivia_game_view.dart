import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_palette.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/coptic_cross.dart';
import '../../core/widgets/luxe_widgets.dart';
import '../../core/widgets/sapphire_home_widgets.dart';
import '../../providers/trivia_provider.dart';
import 'daily_five_trivia_view.dart';
import 'online_trivia_arena_view.dart';

/// Sacred Illuminated Coptic Trivia & Deacon Scholarship Arena
/// («ساحة المسابقات وتلمذة الشمامسة»):
/// - Illustrated Midnight Royal Sapphire & Soft Gold Hero with Rank, XP, Coins & Streak
/// - Crystal-clear explanatory Mode Buttons (Daily 5, Online Multiplayer, Leaderboard, Guide)
/// - Visual Question Category Buttons with icons & clear subtitles
/// - Self-explanatory Lifelines (50/50, Patristic Hint, Skip) explaining exact cost & effect
/// - Works seamlessly in BOTH Dark Sapphire and Light Parchment themes!
class TriviaGameView extends StatelessWidget {
  const TriviaGameView({super.key});

  static ({IconData icon, String subtitle}) _modeMeta(TriviaGameMode mode) {
    switch (mode) {
      case TriviaGameMode.endless:
        return (
          icon: Icons.all_inclusive_rounded,
          subtitle: 'أسئلة متنوعة من كل كنوز الكنيسة',
        );
      case TriviaGameMode.bibleDetective:
        return (
          icon: Icons.menu_book_rounded,
          subtitle: 'أسفار وآيات وشخصيات كتابية',
        );
      case TriviaGameMode.deaconsHymns:
        return (
          icon: Icons.music_note_rounded,
          subtitle: 'ألحان ومردات وطقس الخدمة',
        );
      case TriviaGameMode.liturgyRites:
        return (
          icon: Icons.church_rounded,
          subtitle: 'سير القديسين وأقوال الآباء والطقس',
        );
    }
  }

  void _showRulesAndRanksSheet(BuildContext context, TriviaProvider prov) {
    HapticFeedback.selectionClick();
    final p = context.palette;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        height: MediaQuery.of(ctx).size.height * 0.78,
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 22),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          border: Border(top: BorderSide(color: p.goldBorder, width: 1.4)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: p.border,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  CopticCross(size: 17, color: p.gold),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'دليل المسابقات والرتب والعملات',
                      style: AppTypography.sacred(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: p.ink,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.close_rounded, color: p.inkMuted),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Expanded(
                child: ListView(
                  children: [
                    _guideInfoTile(
                      p: p,
                      icon: Icons.bolt_rounded,
                      title: 'نقاط الخبرة (XP) وترقية الرتبة',
                      body:
                          'كل إجابة صحيحة تمنحك +٢٥ XP، ولو وصلت لسلسلة ٥ إجابات صحيحة متتالية تاخد +١٠ XP مكافأة إضافية وترتقي في رتب تلمذة الشمامسة.',
                    ),
                    const SizedBox(height: 8),
                    _guideInfoTile(
                      p: p,
                      icon: Icons.monetization_on_rounded,
                      title: 'العملات الذهبية ووسائل المساعدة',
                      body:
                          'كل إجابة صح تكسبك +١٠ عملات ذهبية تقدر تستخدمها في: حذف إجابتين غلط (١٥ عملة)، إظهار تلميح آبائي قبل الحل (١٠ عملات)، أو تخطي السؤال بدون خسارة السلسلة (١٠ عملات).',
                    ),
                    const SizedBox(height: 8),
                    _guideInfoTile(
                      p: p,
                      icon: Icons.groups_rounded,
                      title: 'أنواع المسابقات المتاحة',
                      body:
                          '• تحدي اليوم (٥ أسئلة): نفس الـ ٥ أسئلة لكل أصحابك يومياً حتى بدون نت.\n• العب أونلاين مع أصحابك: اعمل غرفة برمز سريع وتنافسوا لايف.\n• الأسئلة اللانهائية: أكثر من ٣٥,٠٠٠ سؤال متجدد في الكتاب المقدس والطقس والألحان وسير القديسين.',
                    ),
                    if (prov.tiers.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      Text(
                        'سلّم الرتب الكنسية:',
                        style: AppTypography.ui(
                          fontSize: 13.5,
                          fontWeight: FontWeight.bold,
                          color: p.gold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      for (final t in prov.tiers)
                        Container(
                          margin: const EdgeInsets.only(bottom: 7),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 10),
                          decoration: BoxDecoration(
                            color: prov.currentTier.id == t.id
                                ? p.goldSoft
                                : p.surfaceElevated,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: prov.currentTier.id == t.id
                                  ? p.gold
                                  : p.border,
                            ),
                          ),
                          child: Row(
                            children: [
                              Text(t.badge,
                                  style: const TextStyle(fontSize: 22)),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  t.name,
                                  style: AppTypography.ui(
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    color: p.ink,
                                  ),
                                ),
                              ),
                              Text(
                                '${toArabicDigits('${t.minScore}')} XP',
                                style: AppTypography.ui(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.bold,
                                  color: prov.score >= t.minScore
                                      ? p.sage
                                      : p.inkMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _guideInfoTile({
    required AppPalette p,
    required IconData icon,
    required String title,
    required String body,
  }) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: p.surfaceElevated,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: p.goldSoft,
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, color: p.gold, size: 19),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTypography.ui(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: p.ink,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  body,
                  style: AppTypography.ui(
                    fontSize: 11.8,
                    color: p.inkSecondary,
                    height: 1.55,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    return Consumer<TriviaProvider>(
      builder: (context, triviaProv, _) {
        final q = triviaProv.currentQuestion;
        final tier = triviaProv.currentTier;
        final nextTier = triviaProv.nextTier;

        if (q == null) {
          return Center(child: CircularProgressIndicator(color: p.gold));
        }

        const arabicLetters = ['أ', 'ب', 'ج', 'د'];
        final answeredRight = triviaProv.isAnswered &&
            triviaProv.selectedAnswerIndex == q.correctIndex;

        return Scaffold(
          backgroundColor: p.canvas,
          body: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 740),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 118),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // 1. ILLUSTRATED SANCTUARY ARENA HERO + RANK, XP, COINS & STREAK
                    _buildArenaHeroCard(context, p, triviaProv, tier, nextTier),

                    const SizedBox(height: 14),

                    // 2. CLEAR COMPETITION HUB BUTTONS (Every button clearly explains what it does!)
                    _sectionTitle(
                      p: p,
                      icon: Icons.emoji_events_rounded,
                      title: 'اختار نوع المسابقة',
                      hint: 'اضغط على أي زر للبدء فوراً',
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: _competitionActionCard(
                            p: p,
                            icon: Icons.bolt_rounded,
                            badge: 'بدون نت',
                            title: 'تحدي اليوم (٥ أسئلة)',
                            subtitle:
                                'نفس الـ ٥ أسئلة لكل أصحابك اليوم + بطاقة مشاركة',
                            highlighted: true,
                            onTap: () {
                              HapticFeedback.lightImpact();
                              Navigator.push(
                                context,
                                luxeRoute(const DailyFiveTriviaView()),
                              );
                            },
                          ),
                        ),
                        const SizedBox(width: 9),
                        Expanded(
                          child: _competitionActionCard(
                            p: p,
                            icon: Icons.groups_rounded,
                            badge: 'لايف',
                            title: 'العب مع أصحابك',
                            subtitle:
                                'اعمل غرفة برمز سريع وتنافسوا سوا أونلاين',
                            highlighted: false,
                            onTap: () {
                              HapticFeedback.lightImpact();
                              Navigator.push(
                                context,
                                luxeRoute(
                                    const OnlineTriviaArenaView(initialTab: 0)),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 9),
                    Row(
                      children: [
                        Expanded(
                          child: _competitionActionCard(
                            p: p,
                            icon: Icons.leaderboard_rounded,
                            badge: 'ترتيبك',
                            title: 'لوحة المتصدرين',
                            subtitle:
                                'شوف ترتيبك اليومي وسط أصحابك في التحدي',
                            highlighted: false,
                            onTap: () {
                              HapticFeedback.lightImpact();
                              Navigator.push(
                                context,
                                luxeRoute(
                                    const OnlineTriviaArenaView(initialTab: 1)),
                              );
                            },
                          ),
                        ),
                        const SizedBox(width: 9),
                        Expanded(
                          child: _competitionActionCard(
                            p: p,
                            icon: Icons.help_outline_rounded,
                            badge: 'شرح واضح',
                            title: 'دليل الرتب والنقاط',
                            subtitle:
                                'افهم كل الأزرار، العملات، وترقية الرتب الكنسية',
                            highlighted: false,
                            onTap: () =>
                                _showRulesAndRanksSheet(context, triviaProv),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 16),

                    // 3. CLEAR QUESTION CATEGORY BUTTONS (Explain every TriviaGameMode!)
                    _sectionTitle(
                      p: p,
                      icon: Icons.category_rounded,
                      title: 'اختار مجال الأسئلة اللانهائية',
                      hint: '٣٥,٠٠٠+ سؤال متجدد',
                    ),
                    const SizedBox(height: 8),
                    LayoutBuilder(
                      builder: (ctx, constraints) {
                        final halfWidth = (constraints.maxWidth - 8) / 2;
                        return Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: TriviaGameMode.values.map((mode) {
                            final selected = triviaProv.activeMode == mode;
                            final meta = _modeMeta(mode);
                            return SizedBox(
                              width: halfWidth,
                              child: InkWell(
                                borderRadius: BorderRadius.circular(15),
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  triviaProv.setGameMode(mode);
                                },
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 220),
                                  padding: const EdgeInsets.all(11),
                                  decoration: BoxDecoration(
                                    color: selected
                                        ? p.goldSoft
                                        : p.surfaceElevated,
                                    borderRadius: BorderRadius.circular(15),
                                    border: Border.all(
                                      color: selected ? p.gold : p.border,
                                      width: selected ? 1.5 : 1,
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Icon(
                                            meta.icon,
                                            size: 16,
                                            color:
                                                selected ? p.gold : p.inkMuted,
                                          ),
                                          const Spacer(),
                                          if (selected)
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      horizontal: 6,
                                                      vertical: 1),
                                              decoration: BoxDecoration(
                                                color: p.gold,
                                                borderRadius:
                                                    BorderRadius.circular(7),
                                              ),
                                              child: Text(
                                                'مُفعّل ✓',
                                                style: AppTypography.ui(
                                                  fontSize: 9.5,
                                                  fontWeight: FontWeight.bold,
                                                  color:
                                                      const Color(0xFF0A1224),
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        mode.label,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: AppTypography.ui(
                                          fontSize: 12,
                                          fontWeight: FontWeight.bold,
                                          color: p.ink,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        meta.subtitle,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: AppTypography.ui(
                                          fontSize: 10.2,
                                          color: p.inkSecondary,
                                          height: 1.35,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        );
                      },
                    ),

                    const SizedBox(height: 16),

                    // 4. MUSEUM-GRADE QUESTION CARD + SELF-EXPLANATORY HELPER BUTTONS
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 280),
                      child: Container(
                        key: ValueKey(q.id),
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: p.surfaceElevated,
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(
                            color: p.goldBorder,
                            width: 1.3,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: p.shadow,
                              blurRadius: 16,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              alignment: WrapAlignment.spaceBetween,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 11, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: p.goldSoft,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(color: p.goldBorder),
                                  ),
                                  child: Text(
                                    q.category,
                                    style: AppTypography.ui(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.bold,
                                      color: p.gold,
                                    ),
                                  ),
                                ),
                                Text(
                                  'السؤال #${toArabicDigits('${triviaProv.questionNumber}')} • +٢٥ XP',
                                  style: AppTypography.ui(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.bold,
                                    color: p.inkSecondary,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            Text(
                              q.question,
                              style: AppTypography.sacred(
                                fontSize: 21.5,
                                fontWeight: FontWeight.bold,
                                color: p.ink,
                                height: 1.55,
                              ),
                            ),
                            const SizedBox(height: 16),

                            // Patristic Hint Box if revealed before answering
                            if (triviaProv.hintRevealed &&
                                !triviaProv.isAnswered) ...[
                              Container(
                                margin: const EdgeInsets.only(bottom: 14),
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: p.goldSoft,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(color: p.gold),
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Icon(Icons.auto_awesome_rounded,
                                        color: p.gold, size: 18),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        'تلميح آبائي: ${q.explanation}',
                                        style: AppTypography.ui(
                                          fontSize: 12,
                                          color: p.ink,
                                          height: 1.5,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],

                            // Answer Options (أ، ب، ج، د)
                            for (int i = 0; i < q.options.length; i++) ...[
                              if (!triviaProv.hiddenOptions.contains(i)) ...[
                                _buildOptionTile(
                                  p: p,
                                  index: i,
                                  letter:
                                      arabicLetters[i % arabicLetters.length],
                                  text: q.options[i],
                                  correctIndex: q.correctIndex,
                                  selectedIndex: triviaProv.selectedAnswerIndex,
                                  isAnswered: triviaProv.isAnswered,
                                  onTap: () {
                                    HapticFeedback.lightImpact();
                                    triviaProv.selectAnswer(i);
                                  },
                                ),
                                const SizedBox(height: 9),
                              ],
                            ],

                            // Self-Explanatory Helper Buttons (وسائل المساعدة)
                            if (!triviaProv.isAnswered) ...[
                              const SizedBox(height: 8),
                              Text(
                                'وسائل المساعدة (اضغط أي زر لاستخدامه بعملاتك):',
                                style: AppTypography.ui(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: p.inkMuted,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Expanded(
                                    child: _buildLifelineButton(
                                      p: p,
                                      icon: Icons.filter_2_rounded,
                                      title: 'حذف إجابتين',
                                      explain: 'يشيل ٢ غلط',
                                      cost: '١٥ عملة',
                                      enabled:
                                          triviaProv.hiddenOptions.isEmpty &&
                                              triviaProv.coins >= 15,
                                      onTap: () {
                                        HapticFeedback.mediumImpact();
                                        triviaProv.useFiftyFifty();
                                      },
                                    ),
                                  ),
                                  const SizedBox(width: 7),
                                  Expanded(
                                    child: _buildLifelineButton(
                                      p: p,
                                      icon: Icons.lightbulb_outline_rounded,
                                      title: 'تلميح آبائي',
                                      explain: 'شرح مساعد',
                                      cost: '١٠ عملات',
                                      enabled: !triviaProv.hintRevealed &&
                                          triviaProv.coins >= 10,
                                      onTap: () {
                                        HapticFeedback.mediumImpact();
                                        triviaProv.useHint();
                                      },
                                    ),
                                  ),
                                  const SizedBox(width: 7),
                                  Expanded(
                                    child: _buildLifelineButton(
                                      p: p,
                                      icon: Icons.skip_next_rounded,
                                      title: 'تخطي السؤال',
                                      explain: 'يحفظ السلسلة',
                                      cost: '١٠ عملات',
                                      enabled: triviaProv.coins >= 10,
                                      onTap: () {
                                        HapticFeedback.mediumImpact();
                                        triviaProv.skipQuestion();
                                      },
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),

                    // 5. POST-ANSWER EXPLANATION + NEXT & SHARE BUTTONS
                    if (triviaProv.isAnswered) ...[
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: answeredRight
                              ? p.sage.withValues(alpha: p.isDark ? 0.16 : 0.12)
                              : p.surfaceElevated,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: answeredRight ? p.sage : p.goldBorder,
                            width: 1.3,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  answeredRight
                                      ? Icons.verified_rounded
                                      : Icons.auto_stories_rounded,
                                  color: answeredRight ? p.sage : p.gold,
                                  size: 20,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    answeredRight
                                        ? 'أحسنت! إجابة صحيحة ✓ (+٢٥ XP و +١٠ عملات)'
                                        : 'إضاءة آبائية وكتابية:',
                                    style: AppTypography.ui(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.bold,
                                      color: answeredRight ? p.sage : p.gold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              q.explanation,
                              style: AppTypography.ui(
                                fontSize: 13,
                                color: p.ink,
                                height: 1.55,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            flex: 2,
                            child: ElevatedButton.icon(
                              onPressed: () {
                                HapticFeedback.selectionClick();
                                triviaProv.nextQuestion();
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: p.gold,
                                foregroundColor: const Color(0xFF0A1224),
                                minimumSize: const Size(0, 50),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(15),
                                ),
                              ),
                              icon: const Icon(Icons.bolt_rounded),
                              label: Text(
                                'السؤال التالي',
                                style: AppTypography.ui(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 9),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () {
                                HapticFeedback.selectionClick();
                                final opts = [
                                  for (int i = 0; i < q.options.length; i++)
                                    '${arabicLetters[i % 4]}) ${q.options[i]}'
                                ].join('\n');
                                Clipboard.setData(ClipboardData(
                                  text:
                                      '☦ سؤال من مسابقات تطبيق أرثوذكسيا:\n${q.question}\n$opts',
                                ));
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      'تم نسخ السؤال لمشاركته مع أصحابك ✓',
                                      style: AppTypography.ui(),
                                    ),
                                  ),
                                );
                              },
                              style: OutlinedButton.styleFrom(
                                foregroundColor: p.ink,
                                side: BorderSide(color: p.goldBorder),
                                minimumSize: const Size(0, 50),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(15),
                                ),
                              ),
                              icon: Icon(Icons.share_rounded,
                                  size: 18, color: p.gold),
                              label: Text(
                                'شارك',
                                style: AppTypography.ui(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildArenaHeroCard(
    BuildContext context,
    AppPalette p,
    TriviaProvider triviaProv,
    dynamic tier,
    dynamic nextTier,
  ) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: const Color(0xFFEAC774).withValues(alpha: 0.55),
          width: 1.3,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF050A18)
                .withValues(alpha: p.isDark ? 0.50 : 0.18),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(23),
        child: Stack(
          children: [
            const Positioned.fill(
              child: SafeAssetImage(
                'assets/images/home_trivia_arena.jpg',
                fit: BoxFit.cover,
              ),
            ),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                    colors: [
                      const Color(0xFF0A1328).withValues(alpha: 0.92),
                      const Color(0xFF101D3D).withValues(alpha: 0.84),
                      const Color(0xFF091124).withValues(alpha: 0.94),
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
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: const Color(0xFF0A1224).withValues(alpha: 0.7),
                          border: Border.all(
                              color: const Color(0xFFEAC774), width: 1.5),
                        ),
                        child: Center(
                          child: Text(
                            '${tier.badge}',
                            style: const TextStyle(fontSize: 23),
                          ),
                        ),
                      ),
                      const SizedBox(width: 11),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${tier.name}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.sacred(
                                fontSize: 19,
                                fontWeight: FontWeight.bold,
                                color: const Color(0xFFF6DF9E),
                              ),
                            ),
                            Text(
                              'رصيدك: ${toArabicDigits('${triviaProv.score}')} XP • إجاباتك: ${toArabicDigits('${triviaProv.totalAnswered}')}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.ui(
                                fontSize: 11.2,
                                color: const Color(0xFFC5D3EC),
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'دليل الرتب والنقاط',
                        onPressed: () =>
                            _showRulesAndRanksSheet(context, triviaProv),
                        icon: const Icon(Icons.info_outline_rounded,
                            color: Color(0xFFEAC774), size: 22),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Stat Pills Row (Coins + Streak clearly labeled!)
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      _heroStatPill(
                        icon: Icons.monetization_on_rounded,
                        color: const Color(0xFFEAC774),
                        label:
                            'العملات: ${toArabicDigits('${triviaProv.coins}')}',
                      ),
                      _heroStatPill(
                        icon: Icons.local_fire_department_rounded,
                        color: const Color(0xFFFFA94D),
                        label:
                            'سلسلتك: ${toArabicDigits('${triviaProv.streak}')}',
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          nextTier != null
                              ? 'الرتبة القادمة: ${nextTier.name}'
                              : 'وصلت إلى أعلى رتبة كنسية مباركة ☦',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.ui(
                            fontSize: 11,
                            color: const Color(0xFFF6DF9E),
                          ),
                        ),
                      ),
                      if (nextTier != null)
                        Text(
                          '${toArabicDigits('${triviaProv.score}')} / ${toArabicDigits('${nextTier.minScore}')} XP',
                          style: AppTypography.ui(
                            fontSize: 10.8,
                            color: const Color(0xFFC5D3EC),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: triviaProv.tierProgress,
                      minHeight: 7,
                      backgroundColor: Colors.white.withValues(alpha: 0.14),
                      valueColor: const AlwaysStoppedAnimation<Color>(
                        Color(0xFFEAC774),
                      ),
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

  Widget _heroStatPill({
    required IconData icon,
    required Color color,
    required String label,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: const Color(0xFF0A1224).withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.55)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 15),
          const SizedBox(width: 5),
          Text(
            label,
            style: AppTypography.ui(
              fontSize: 11.5,
              fontWeight: FontWeight.bold,
              color: const Color(0xFFFAF6EE),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle({
    required AppPalette p,
    required IconData icon,
    required String title,
    required String hint,
  }) {
    return Row(
      children: [
        Icon(icon, size: 17, color: p.gold),
        const SizedBox(width: 7),
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.sacred(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: p.ink,
            ),
          ),
        ),
        Text(
          hint,
          style: AppTypography.ui(fontSize: 10.8, color: p.inkMuted),
        ),
      ],
    );
  }

  Widget _competitionActionCard({
    required AppPalette p,
    required IconData icon,
    required String badge,
    required String title,
    required String subtitle,
    required bool highlighted,
    required VoidCallback onTap,
  }) {
    return PressScale(
      scale: 0.98,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: highlighted ? p.goldSoft : p.surfaceElevated,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: highlighted ? p.gold : p.border,
            width: highlighted ? 1.4 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: highlighted ? p.gold : p.goldSoft,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    icon,
                    size: 19,
                    color: highlighted ? const Color(0xFF0A1224) : p.gold,
                  ),
                ),
                const Spacer(),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    color: p.surfaceSubtle,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: p.border),
                  ),
                  child: Text(
                    badge,
                    style: AppTypography.ui(
                      fontSize: 9.8,
                      fontWeight: FontWeight.bold,
                      color: p.gold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.ui(
                fontSize: 12.8,
                fontWeight: FontWeight.bold,
                color: p.ink,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              subtitle,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.ui(
                fontSize: 10.5,
                color: p.inkSecondary,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLifelineButton({
    required AppPalette p,
    required IconData icon,
    required String title,
    required String explain,
    required String cost,
    required bool enabled,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: enabled ? onTap : null,
      borderRadius: BorderRadius.circular(14),
      child: Opacity(
        opacity: enabled ? 1.0 : 0.42,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 6),
          decoration: BoxDecoration(
            color: p.surfaceSubtle,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: enabled ? p.goldBorder : p.border),
          ),
          child: Column(
            children: [
              Icon(icon, color: p.gold, size: 19),
              const SizedBox(height: 3),
              Text(
                title,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.ui(
                  fontSize: 10.8,
                  fontWeight: FontWeight.bold,
                  color: p.ink,
                ),
              ),
              Text(
                explain,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.ui(
                  fontSize: 9.5,
                  color: p.inkSecondary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                cost,
                style: AppTypography.ui(
                  fontSize: 9.5,
                  fontWeight: FontWeight.bold,
                  color: p.gold,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOptionTile({
    required AppPalette p,
    required int index,
    required String letter,
    required String text,
    required int correctIndex,
    required int? selectedIndex,
    required bool isAnswered,
    required VoidCallback onTap,
  }) {
    Color borderColor = p.border;
    Color bgColor = p.surfaceSubtle;
    Color textColor = p.ink;
    Color badgeColor = p.gold;

    if (isAnswered) {
      if (index == correctIndex) {
        borderColor = p.sage;
        bgColor = p.sage.withValues(alpha: p.isDark ? 0.22 : 0.14);
        textColor = p.sage;
        badgeColor = p.sage;
      } else if (index == selectedIndex) {
        borderColor = p.crimson;
        bgColor = p.crimson.withValues(alpha: p.isDark ? 0.22 : 0.14);
        textColor = p.crimson;
        badgeColor = p.crimson;
      }
    }

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: borderColor,
            width: isAnswered && (index == correctIndex || index == selectedIndex)
                ? 1.6
                : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: badgeColor.withValues(alpha: 0.14),
                border: Border.all(color: badgeColor.withValues(alpha: 0.55)),
              ),
              child: Center(
                child: Text(
                  letter,
                  style: AppTypography.ui(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: badgeColor,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                text,
                style: AppTypography.ui(
                  fontSize: 13.8,
                  fontWeight: FontWeight.w600,
                  color: textColor,
                  height: 1.4,
                ),
              ),
            ),
            if (isAnswered && index == correctIndex)
              Icon(Icons.check_circle_rounded, color: p.sage, size: 20),
            if (isAnswered && index == selectedIndex && index != correctIndex)
              Icon(Icons.cancel_rounded, color: p.crimson, size: 20),
          ],
        ),
      ),
    );
  }
}
