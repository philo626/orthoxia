import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/services/content_moderation_service.dart';
import '../../core/services/firebase_service.dart';
import '../../core/theme/app_palette.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/coptic_cross.dart';
import '../../core/widgets/sacred_section_banner.dart';
import '../../core/widgets/sapphire_home_widgets.dart';
import '../../providers/prayer_wall_provider.dart';
import '../onboarding/auth_view.dart';

/// Authentic 100% Real-User Shared Prayer Wall («حائط الصلاة المشترك»):
/// - Zero fake/seeded entries — displays ONLY genuine live requests from Firestore.
/// - Dignified welcoming empty state inviting the first real prayer request.
/// - Quick category templates when posting + anonymous privacy toggle + Pull-to-Refresh.
class PrayerWallView extends StatefulWidget {
  const PrayerWallView({super.key});

  @override
  State<PrayerWallView> createState() => _PrayerWallViewState();
}

class _PrayerWallViewState extends State<PrayerWallView> {
  final ContentModerationService _moderation = ContentModerationService();
  String _filter = 'all'; // all | mine | prayed

  static const List<({String label, String titleHint})> _quickTemplates = [
    (label: 'شفاء مريض', titleHint: 'صلاة من أجل شفاء مريض'),
    (label: 'سلام للبيت', titleHint: 'صلاة من أجل سلام وبركة بيتي'),
    (label: 'امتحانات / عمل', titleHint: 'صلاة من أجل التوفيق في الدراسة والعمل'),
    (label: 'سلام داخلي وتوبة', titleHint: 'صلاة من أجل السلام الداخلي والتوبة'),
  ];

  @override
  void initState() {
    super.initState();
    _moderation.ensureLoaded().then((_) {
      if (mounted) setState(() {});
    });
  }

  String _relativeArabicTime(DateTime createdAt) {
    final diff = DateTime.now().difference(createdAt);
    if (diff.inMinutes < 2) return 'الآن';
    if (diff.inMinutes < 60) {
      return 'منذ ${toArabicDigits('${diff.inMinutes}')} دقيقة';
    }
    if (diff.inHours < 24) {
      return diff.inHours == 1
          ? 'منذ ساعة'
          : 'منذ ${toArabicDigits('${diff.inHours}')} ساعات';
    }
    if (diff.inDays == 1) return 'منذ يوم';
    if (diff.inDays < 7) {
      return 'منذ ${toArabicDigits('${diff.inDays}')} أيام';
    }
    return toArabicDigits(
      '${createdAt.day}/${createdAt.month}/${createdAt.year}',
    );
  }

  void _showAddPrayerDialog(BuildContext context) {
    final p = context.palette;
    final firebase = FirebaseService();

    // Honest guard: Firestore Prayer Wall requires signed-in user
    if (firebase.isFirebaseReady && firebase.currentUser == null) {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: p.surfaceElevated,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
            side: BorderSide(color: p.goldBorder),
          ),
          title: Row(
            children: [
              CopticCross(size: 16, color: p.gold),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'تسجيل الدخول مطلوب للنشر',
                  style: AppTypography.sacred(
                    color: p.ink,
                    fontWeight: FontWeight.w700,
                    fontSize: 20,
                  ),
                ),
              ),
            ],
          ),
          content: Text(
            'علشان نحافظ على حائط الصلاة حقيقي ومصون من الإزعاج، سجّل دخولك بحسابك الأول (وتقدر تنشر بدون إظهار اسمك للسرية التامة).',
            style: AppTypography.ui(
              color: p.inkSecondary,
              fontSize: 13,
              height: 1.55,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text('إلغاء', style: AppTypography.ui(color: p.inkMuted)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: p.gold,
                foregroundColor: const Color(0xFF0A1224),
              ),
              onPressed: () {
                Navigator.pop(ctx);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const AuthView()),
                );
              },
              child: Text(
                'تسجيل الدخول',
                style: AppTypography.ui(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      );
      return;
    }

    final titleCtrl = TextEditingController();
    final contentCtrl = TextEditingController();
    final authorCtrl = TextEditingController();
    bool isAnonymous = true;
    bool submitting = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          return AlertDialog(
            backgroundColor: p.surfaceElevated,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(22),
              side: BorderSide(color: p.goldBorder),
            ),
            title: Row(
              children: [
                CopticCross(size: 16, color: p.gold),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'ارفع طلبة صلاة للكنيسة',
                    style: AppTypography.sacred(
                      color: p.ink,
                      fontWeight: FontWeight.w700,
                      fontSize: 21,
                    ),
                  ),
                ),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'اختيار سريع للعنوان (اختياري):',
                    style: AppTypography.ui(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: p.gold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: _quickTemplates
                        .map(
                          (tpl) => ActionChip(
                            visualDensity: VisualDensity.compact,
                            backgroundColor: p.surfaceSubtle,
                            side: BorderSide(color: p.border),
                            label: Text(
                              tpl.label,
                              style: AppTypography.ui(
                                fontSize: 10.8,
                                color: p.inkSecondary,
                              ),
                            ),
                            onPressed: () {
                              HapticFeedback.selectionClick();
                              titleCtrl.text = tpl.titleHint;
                            },
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: titleCtrl,
                    style: AppTypography.ui(color: p.ink, fontSize: 13.5),
                    decoration: InputDecoration(
                      hintText: 'عنوان الطلبة (مثلاً: من أجل شفاء مريض)',
                      hintStyle: AppTypography.ui(
                        color: p.inkSubtle,
                        fontSize: 12.2,
                      ),
                      filled: true,
                      fillColor: p.surfaceSubtle,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: p.border),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: contentCtrl,
                    maxLines: 4,
                    style: AppTypography.ui(color: p.ink, fontSize: 13.5),
                    decoration: InputDecoration(
                      hintText: 'اكتب تفاصيل الطلبة ليصلي معك إخوتك...',
                      hintStyle: AppTypography.ui(
                        color: p.inkSubtle,
                        fontSize: 12.2,
                      ),
                      filled: true,
                      fillColor: p.surfaceSubtle,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: p.border),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    activeThumbColor: p.gold,
                    title: Text(
                      'نشر بدون اسم (للسرية التامة)',
                      style: AppTypography.ui(color: p.ink, fontSize: 12.8),
                    ),
                    value: isAnonymous,
                    onChanged: (val) =>
                        setDialogState(() => isAnonymous = val),
                  ),
                  if (!isAnonymous) ...[
                    const SizedBox(height: 6),
                    TextField(
                      controller: authorCtrl,
                      style: AppTypography.ui(color: p.ink, fontSize: 13.5),
                      decoration: InputDecoration(
                        hintText: 'اسمك الظاهر',
                        hintStyle: AppTypography.ui(
                          color: p.inkSubtle,
                          fontSize: 12.2,
                        ),
                        filled: true,
                        fillColor: p.surfaceSubtle,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: p.border),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: submitting ? null : () => Navigator.pop(ctx),
                child:
                    Text('إلغاء', style: AppTypography.ui(color: p.inkMuted)),
              ),
              ElevatedButton(
                onPressed: submitting
                    ? null
                    : () async {
                        final t = titleCtrl.text.trim();
                        final c = contentCtrl.text.trim();
                        if (t.length < 3 || c.length < 5) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'يرجى كتابة عنوان وتفاصيل واضحة لطلبة الصلاة.',
                                style: AppTypography.ui(fontSize: 12.5),
                              ),
                              backgroundColor: p.crimson,
                            ),
                          );
                          return;
                        }
                        setDialogState(() => submitting = true);
                        final err = await Provider.of<PrayerWallProvider>(
                          context,
                          listen: false,
                        ).addRequest(
                          title: t,
                          content: c,
                          isAnonymous: isAnonymous,
                          authorName: authorCtrl.text.trim(),
                        );
                        if (!ctx.mounted) return;
                        Navigator.pop(ctx);
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              err ??
                                  'تم نشر طلبة صلاتك بنجاح على الحائط المباشر. بركة الصلاة معك ☦',
                              style: AppTypography.ui(fontSize: 12.5),
                            ),
                            backgroundColor: err != null ? p.crimson : p.sage,
                          ),
                        );
                      },
                style: ElevatedButton.styleFrom(
                  backgroundColor: p.gold,
                  foregroundColor: const Color(0xFF0A1224),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  submitting ? 'جارٍ النشر...' : 'نشر الطلبة',
                  style: AppTypography.ui(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    return Consumer<PrayerWallProvider>(
      builder: (context, prayerProv, _) {
        final visibleAll = prayerProv.requests
            .where((r) => !_moderation.isHidden('prayer_request', r.id))
            .toList();

        final requests = visibleAll.where((r) {
          if (_filter == 'mine') return prayerProv.isOwnRequest(r);
          if (_filter == 'prayed') return r.hasPrayed;
          return true;
        }).toList();

        return Scaffold(
          backgroundColor: p.canvas,
          appBar: AppBar(
            backgroundColor: p.canvas,
            foregroundColor: p.ink,
            elevation: 0,
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'حائط الصلاة المشترك',
                  style: AppTypography.sacred(
                    fontWeight: FontWeight.w700,
                    fontSize: 22,
                    color: p.ink,
                  ),
                ),
                Text(
                  prayerProv.isCloudSynced
                      ? 'متصل مباشرة • طلبات حقيقية ١٠٠٪ من إخوتك في الكنيسة'
                      : 'صلّوا بعضكم لأجل بعض لكي تُشفَوا (يع ٥: ١٦)',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.ui(fontSize: 10.8, color: p.inkMuted),
                ),
              ],
            ),
            actions: [
              IconButton(
                tooltip: 'تحديث الطلبات',
                icon: Icon(Icons.refresh_rounded, color: p.gold),
                onPressed: () {
                  HapticFeedback.selectionClick();
                  prayerProv.refresh();
                },
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _showAddPrayerDialog(context),
            backgroundColor: p.gold,
            foregroundColor: const Color(0xFF0A1224),
            icon: const Icon(Icons.add_rounded),
            label: Text(
              'اطلب صلاة',
              style: AppTypography.ui(fontWeight: FontWeight.w700),
            ),
          ),
          body: RefreshIndicator(
            color: p.gold,
            onRefresh: prayerProv.refresh,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 740),
                child: Column(
                  children: [
                    const SacredSectionBanner(
                      imageAsset: 'assets/images/home_service_fellowship.jpg',
                      title: 'حائط الصلاة والشركة الأخوية',
                      subtitle: 'صلّوا بعضكم لأجل بعض لكي تُشفَوا (يعقوب ٥: ١٦)',
                      badge: 'صلاة الكنيسة',
                      height: 96,
                      margin: EdgeInsets.fromLTRB(16, 4, 16, 8),
                    ),
                    // Live Filter Strip
                    if (visibleAll.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                        child: Row(
                          children: [
                            _filterPill(
                              p: p,
                              id: 'all',
                              label:
                                  'الكل (${toArabicDigits('${visibleAll.length}')})',
                            ),
                            const SizedBox(width: 7),
                            _filterPill(p: p, id: 'mine', label: 'طلباتي'),
                            const SizedBox(width: 7),
                            _filterPill(
                              p: p,
                              id: 'prayed',
                              label: 'صليت لأجلها ✓',
                            ),
                          ],
                        ),
                      ),

                    Expanded(
                      child: prayerProv.isLoading
                          ? Center(
                              child: CircularProgressIndicator(color: p.gold),
                            )
                          : prayerProv.cloudError != null && requests.isEmpty
                              ? _buildErrorState(p, prayerProv)
                              : requests.isEmpty
                                  ? _buildAuthenticEmptyState(
                                      context,
                                      p,
                                      hasAnyOnWall: visibleAll.isNotEmpty,
                                    )
                                  : ListView.separated(
                                      padding: const EdgeInsets.fromLTRB(
                                          16, 6, 16, 100),
                                      itemCount: requests.length,
                                      separatorBuilder: (_, _) =>
                                          const SizedBox(height: 12),
                                      itemBuilder: (context, index) =>
                                          _buildPrayerCard(
                                        context,
                                        p,
                                        prayerProv,
                                        requests[index],
                                      ),
                                    ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _filterPill({
    required AppPalette p,
    required String id,
    required String label,
  }) {
    final sel = _filter == id;
    return ChoiceChip(
      showCheckmark: false,
      visualDensity: VisualDensity.compact,
      selected: sel,
      selectedColor: p.gold,
      backgroundColor: p.surfaceElevated,
      side: BorderSide(color: sel ? p.gold : p.border),
      label: Text(
        label,
        style: AppTypography.ui(
          fontSize: 11.2,
          fontWeight: FontWeight.bold,
          color: sel ? const Color(0xFF0A1224) : p.inkSecondary,
        ),
      ),
      onSelected: (_) {
        HapticFeedback.selectionClick();
        setState(() => _filter = id);
      },
    );
  }

  Widget _buildErrorState(AppPalette p, PrayerWallProvider prov) {
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const SizedBox(height: 40),
        Icon(Icons.cloud_off_rounded, size: 46, color: p.inkMuted),
        const SizedBox(height: 12),
        Text(
          prov.cloudError!,
          textAlign: TextAlign.center,
          style: AppTypography.ui(color: p.inkSecondary, fontSize: 13.5),
        ),
        const SizedBox(height: 14),
        Center(
          child: OutlinedButton.icon(
            onPressed: prov.refresh,
            icon: Icon(Icons.refresh_rounded, color: p.gold, size: 18),
            label: Text(
              'إعادة المحاولة',
              style: AppTypography.ui(
                color: p.gold,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAuthenticEmptyState(
    BuildContext context,
    AppPalette p, {
    required bool hasAnyOnWall,
  }) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 26, 20, 100),
      children: [
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: p.surfaceElevated,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: p.goldBorder, width: 1.2),
          ),
          child: Column(
            children: [
              Container(
                width: 62,
                height: 62,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: p.goldSoft,
                  border: Border.all(color: p.goldBorder),
                ),
                child: Center(child: CopticCross(size: 28, color: p.gold)),
              ),
              const SizedBox(height: 16),
              Text(
                hasAnyOnWall
                    ? 'لا توجد طلبات في هذا القسم حالياً'
                    : 'حائط الصلاة مفتوح لأول طلبة حقيقية ☦',
                textAlign: TextAlign.center,
                style: AppTypography.sacred(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: p.ink,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                hasAnyOnWall
                    ? 'يمكنك الرجوع لقسم «الكل» لمشاهدة طلبات إخوتك والصلاة لأجلهم.'
                    : '«صَلُّوا بَعْضُكُمْ لأَجْلِ بَعْضٍ لِكَيْ تُشْفَوْا» (يع ٥: ١٦)\n\nكل الطلبات هنا حقيقية ١٠٠٪ من مستخدمي التطبيق (بدون أي طلبات وهمية أو تجريبية). كن أول من يرفع طلبة صلاة — باسمك أو بسرية تامة — ليشاركك إخوتك في الكنيسة الصلاة.',
                textAlign: TextAlign.center,
                style: AppTypography.ui(
                  fontSize: 13,
                  color: p.inkSecondary,
                  height: 1.65,
                ),
              ),
              const SizedBox(height: 18),
              if (hasAnyOnWall)
                OutlinedButton(
                  onPressed: () => setState(() => _filter = 'all'),
                  child: Text(
                    'عرض كل الطلبات',
                    style: AppTypography.ui(
                      fontWeight: FontWeight.bold,
                      color: p.gold,
                    ),
                  ),
                )
              else
                ElevatedButton.icon(
                  onPressed: () => _showAddPrayerDialog(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: p.gold,
                    foregroundColor: const Color(0xFF0A1224),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 22, vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(Icons.volunteer_activism_rounded, size: 19),
                  label: Text(
                    'ارفع أول طلبة صلاة الآن',
                    style: AppTypography.ui(
                      fontSize: 13.5,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPrayerCard(
    BuildContext context,
    AppPalette p,
    PrayerWallProvider prayerProv,
    dynamic req,
  ) {
    final isMine = prayerProv.isOwnRequest(req);
    final displayName = req.isAnonymous || req.authorName.isEmpty
        ? 'ابن للكنيسة'
        : req.authorName;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.surfaceElevated,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(
          color: req.hasPrayed ? p.gold : p.border,
          width: req.hasPrayed ? 1.3 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: p.goldSoft,
                ),
                child: Icon(
                  req.isAnonymous
                      ? Icons.shield_outlined
                      : Icons.person_outline_rounded,
                  size: 16,
                  color: p.gold,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.ui(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: p.gold,
                  ),
                ),
              ),
              Text(
                _relativeArabicTime(req.createdAt),
                style: AppTypography.ui(fontSize: 11, color: p.inkMuted),
              ),
              if (isMine) ...[
                const SizedBox(width: 4),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  icon: Icon(Icons.delete_outline_rounded,
                      size: 19, color: p.crimson),
                  tooltip: 'حذف طلبتي',
                  onPressed: () async {
                    HapticFeedback.mediumImpact();
                    await prayerProv.deleteRequest(req.id);
                  },
                ),
              ] else ...[
                const SizedBox(width: 2),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  icon:
                      Icon(Icons.flag_outlined, size: 18, color: p.inkMuted),
                  tooltip: 'إبلاغ أو إخفاء',
                  onPressed: () =>
                      ContentModerationService.showReportAndHideDialog(
                    context,
                    targetType: 'prayer_request',
                    targetId: req.id,
                    itemTitle: req.title,
                    onHidden: () {
                      if (mounted) setState(() {});
                    },
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 10),
          Text(
            req.title,
            style: AppTypography.sacred(
              fontSize: 19,
              fontWeight: FontWeight.w700,
              color: p.ink,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            req.content,
            style: AppTypography.ui(
              fontSize: 13.2,
              color: p.inkSecondary,
              height: 1.6,
            ),
          ),
          const SizedBox(height: 14),
          Divider(color: p.border, height: 1),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  '${toArabicDigits('${req.prayedCount}')} صلّوا لأجل هذا الأمر',
                  style: AppTypography.ui(fontSize: 11.5, color: p.inkMuted),
                ),
              ),
              InkWell(
                onTap: () {
                  HapticFeedback.lightImpact();
                  prayerProv.togglePrayed(req.id);
                },
                borderRadius: BorderRadius.circular(12),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
                  decoration: BoxDecoration(
                    color: req.hasPrayed ? p.gold : p.goldSoft,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: p.goldBorder),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        req.hasPrayed
                            ? Icons.volunteer_activism_rounded
                            : Icons.favorite_border_rounded,
                        size: 15,
                        color: req.hasPrayed ? const Color(0xFF0A1224) : p.gold,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        req.hasPrayed ? 'صلّيت بالفعل ✓' : 'صلّيت لأجل هذا الأمر',
                        style: AppTypography.ui(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color:
                              req.hasPrayed ? const Color(0xFF0A1224) : p.gold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
