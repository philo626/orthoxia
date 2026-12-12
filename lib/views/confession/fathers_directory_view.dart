import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:share_plus/share_plus.dart';
import '../../core/services/confession_service.dart';
import '../../core/services/storage_service.dart';
import '../../core/theme/app_palette.dart';
import '../../core/widgets/coptic_cross.dart';
import '../../core/widgets/luxe_widgets.dart';
import '../../core/widgets/sacred_section_banner.dart';
import '../../models/confession_models.dart';
import 'confession_companion_guide_view.dart';
import '../conscience/conscience_exam_view.dart';
import 'my_father_schedule_view.dart';

/// Private Confession Father Linking Screen («الارتباط بأب اعترافي»):
/// Private-Code & QR-Only Model (ZERO public directory, ZERO admin bottleneck!):
/// - Congregation member links ONLY via Abouna's exact private code (`AB-XXXX`) or QR card.
/// - Complete privacy: no stranger can browse or scrape priests; no fake accounts in a public list.
class FathersDirectoryView extends StatefulWidget {
  final bool isFirstTimeFlow;
  final VoidCallback? onCompletedOrSkipped;

  const FathersDirectoryView({
    super.key,
    this.isFirstTimeFlow = false,
    this.onCompletedOrSkipped,
  });

  @override
  State<FathersDirectoryView> createState() => _FathersDirectoryViewState();
}

class _FathersDirectoryViewState extends State<FathersDirectoryView> {
  final ConfessionService _service = ConfessionService();
  final StorageService _storage = StorageService();
  final TextEditingController _codeCtrl = TextEditingController();

  bool _lookingUpCode = false;

  @override
  void dispose() {
    _codeCtrl.dispose();
    super.dispose();
  }

  Future<void> _lookupByPrivateCode() async {
    final raw = _codeCtrl.text.trim();
    if (raw.isEmpty) return;
    HapticFeedback.lightImpact();
    FocusScope.of(context).unfocus();
    setState(() => _lookingUpCode = true);
    final (priest, msg) = await _service.findPriestByPrivateCode(raw);
    if (!mounted) return;
    setState(() => _lookingUpCode = false);
    if (priest == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg, style: GoogleFonts.cairo())),
      );
      return;
    }
    _codeCtrl.clear();
    _openPriestCard(priest);
  }

  void _sharePriestInvite() {
    HapticFeedback.lightImpact();
    SharePlus.instance.share(
      ShareParams(text: ConfessionService.priestInviteShareText),
    );
  }

  void _openPriestCard(PriestProfile priest) {
    final p = context.palette;
    final alreadySelected = _storage.getConfessionFatherUid() == priest.priestUid;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 26),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          border: Border(top: BorderSide(color: p.border)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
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
            const SizedBox(height: 16),
            Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: p.goldSoft,
                    border: Border.all(color: p.goldBorder),
                  ),
                  child: Center(child: CopticCross(size: 24, color: p.accent)),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        priest.fullDisplayName,
                        style: GoogleFonts.amiri(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: p.ink,
                        ),
                      ),
                      Text(
                        priest.church,
                        style: GoogleFonts.cairo(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: p.accent,
                        ),
                      ),
                      Text(
                        'إيبارشية: ${priest.diocese}',
                        style: GoogleFonts.cairo(fontSize: 12, color: p.inkSecondary),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: p.surfaceSubtle,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: p.border),
              ),
              child: Text(
                'باختيار قدسه، هيظهرلك اختصار «مواعيد أبونا» مباشرة على صفحتك الرئيسية. هذا الاختيار خاص بك تماماً ولا يظهر لأي شخص آخر، ومذكرة اعترافك بتفضل مشفّرة على موبايلك بس.',
                style: GoogleFonts.cairo(fontSize: 12, color: p.inkSecondary, height: 1.55),
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () async {
                HapticFeedback.mediumImpact();
                await _service.selectConfessionFather(priest);
                if (!ctx.mounted) return;
                Navigator.pop(ctx);
                if (widget.onCompletedOrSkipped != null) {
                  widget.onCompletedOrSkipped!();
                } else if (mounted) {
                  Navigator.pushReplacement(
                    context,
                    luxeRoute(const MyFatherScheduleView()),
                  );
                }
              },
              icon: Icon(
                alreadySelected ? Icons.check_circle_rounded : Icons.how_to_reg_rounded,
                size: 19,
              ),
              label: Text(
                alreadySelected ? 'مُختار حالياً — فتح مواعيد أبونا' : 'تأكيد الارتباط بأب اعترافي',
                style: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 14),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final currentFatherUid = _storage.getConfessionFatherUid();
    final currentFatherName = _storage.getConfessionFatherName();
    final currentFatherChurch = _storage.getConfessionFatherChurch();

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
              'الارتباط بأب اعترافي',
              style: GoogleFonts.amiri(
                fontWeight: FontWeight.bold,
                fontSize: 22,
                color: p.ink,
                height: 1.15,
              ),
            ),
            Text(
              'ربط مباشر بالكود الخاص من قدس أبونا أو كارت الـ QR',
              style: GoogleFonts.cairo(fontSize: 11, color: p.inkMuted),
            ),
          ],
        ),
        actions: [
          if (widget.isFirstTimeFlow)
            TextButton(
              onPressed: () {
                if (widget.onCompletedOrSkipped != null) {
                  widget.onCompletedOrSkipped!();
                } else {
                  Navigator.pop(context);
                }
              },
              child: Text(
                'أختار بعدين',
                style: GoogleFonts.cairo(
                  fontSize: 12.5,
                  fontWeight: FontWeight.bold,
                  color: p.accent,
                ),
              ),
            ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 36),
            children: [
              const SacredSectionBanner(
                imageAsset: 'assets/images/banner_laity_confession.jpg',
                title: 'مواعيد أب اعترافك بخصوصية تامة',
                subtitle: 'الربط يتم فقط بالكود الخاص من قدس أبونا — بدون أي قوائم عامة',
                badge: 'سر التوبة والاعتراف',
                height: 146,
                margin: EdgeInsets.only(bottom: 14),
              ),

              // Offline Spiritual Sanctuary Quick Access (works even before linking!)
              Row(
                children: [
                  Expanded(
                    child: PressScale(
                      scale: 0.97,
                      onTap: () => Navigator.push(context, luxeRoute(const ConscienceExamView())),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: p.surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: p.goldBorder),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: p.goldSoft,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(Icons.lock_outline_rounded, size: 18, color: p.gold),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'فحص الضمير',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.cairo(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: p.ink,
                                    ),
                                  ),
                                  Text(
                                    'مشفّر على جهازك',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.cairo(fontSize: 10, color: p.inkMuted),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: PressScale(
                      scale: 0.97,
                      onTap: () => Navigator.push(
                        context,
                        luxeRoute(const ConfessionCompanionGuideView(initialTab: 0)),
                      ),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: p.surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: p.goldBorder),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: p.goldSoft,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(Icons.auto_stories_rounded, size: 18, color: p.gold),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'رفيق التوبة',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.cairo(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: p.ink,
                                    ),
                                  ),
                                  Text(
                                    'صلوات قبل وبعد',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.cairo(fontSize: 10, color: p.inkMuted),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // 1. Currently Linked Confession Father (if any)
              if (currentFatherUid.isNotEmpty && currentFatherName.isNotEmpty) ...[
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: p.goldSoft,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: p.goldBorder),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: p.surface,
                          border: Border.all(color: p.goldBorder),
                        ),
                        child: Center(child: CopticCross(size: 20, color: p.accent)),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'أب اعترافك الحالي',
                              style: GoogleFonts.cairo(
                                fontSize: 10.5,
                                fontWeight: FontWeight.bold,
                                color: p.accent,
                              ),
                            ),
                            Text(
                              currentFatherName,
                              style: GoogleFonts.amiri(
                                fontSize: 19,
                                fontWeight: FontWeight.bold,
                                color: p.ink,
                              ),
                            ),
                            if (currentFatherChurch.isNotEmpty)
                              Text(
                                currentFatherChurch,
                                style: GoogleFonts.cairo(fontSize: 11.5, color: p.inkSecondary),
                              ),
                          ],
                        ),
                      ),
                      ElevatedButton(
                        onPressed: () => Navigator.pushReplacement(
                          context,
                          luxeRoute(const MyFatherScheduleView()),
                        ),
                        style: ElevatedButton.styleFrom(
                          minimumSize: const Size(0, 38),
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                        ),
                        child: Text(
                          'المواعيد',
                          style: GoogleFonts.cairo(fontSize: 12, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
              ],

              // 2. Primary Private Code Card (`AB-XXXX`)
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: p.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: p.goldBorder, width: 1.3),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: p.goldSoft,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: p.goldBorder),
                          ),
                          child: Icon(Icons.vpn_key_rounded, color: p.gold, size: 22),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'أدخل كود أب اعترافك الخاص',
                                style: GoogleFonts.amiri(
                                  fontSize: 21,
                                  fontWeight: FontWeight.bold,
                                  color: p.ink,
                                ),
                              ),
                              Text(
                                'الكود اللي بعتهولك أبونا على جروب الكنيسة أو المكتوب على كارت الـ QR',
                                style: GoogleFonts.cairo(
                                  fontSize: 11.5,
                                  color: p.inkSecondary,
                                  height: 1.4,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: _codeCtrl,
                      textCapitalization: TextCapitalization.characters,
                      onSubmitted: (_) => _lookupByPrivateCode(),
                      style: GoogleFonts.cairo(
                        color: p.ink,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.4,
                      ),
                      decoration: const InputDecoration(
                        hintText: 'مثال: AB-4829',
                        prefixIcon: Icon(Icons.qr_code_rounded, size: 22),
                      ),
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton.icon(
                      onPressed: _lookingUpCode ? null : _lookupByPrivateCode,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: p.gold,
                        foregroundColor: const Color(0xFF19130A),
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: _lookingUpCode
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Color(0xFF19130A),
                              ),
                            )
                          : const Icon(Icons.link_rounded, size: 20),
                      label: Text(
                        'ربط بأب اعترافي',
                        style: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 14.5),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // 3. Privacy & Anti-Impersonation Guarantee Box
              Container(
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  color: p.surfaceSubtle,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: p.border),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.shield_outlined, color: p.sage, size: 22),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'ليه الارتباط بالكود الخاص فقط؟',
                            style: GoogleFonts.cairo(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: p.ink,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '• حماية كاملة لخصوصية الآباء الكهنة — مفيش أي قائمة عامة ولا أي غريب يقدر يبحث عن أبونا.\n'
                            '• أمان كامل للشعب — بترتبط بس بالأب الكاهن اللي تعرفه شخصياً وأخدت منه الكود أو صوّرت كارت الـ QR في الكنيسة.\n'
                            '• كل فرد يشوف تسجيل حضوره هو بس، ومذكرة الاعتراف بتفضل محلية ومشفّرة على موبايلك ١٠٠٪.',
                            style: GoogleFonts.cairo(
                              fontSize: 11.8,
                              color: p.inkSecondary,
                              height: 1.6,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // 4. Invite Your Confession Father Card
              Container(
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  color: p.goldSoft,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: p.goldBorder),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: p.surface,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: p.goldBorder),
                          ),
                          child: Icon(Icons.mail_outline_rounded, color: p.accent, size: 20),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'أب اعترافك لسه مش على التطبيق؟',
                                style: GoogleFonts.cairo(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: p.ink,
                                ),
                              ),
                              Text(
                                'ابعت لقدسه دعوة — أول ما يسجّل بيطلعله كود خاص + كارت QR في دقيقة واحدة بدون أي انتظار.',
                                style: GoogleFonts.cairo(
                                  fontSize: 11.5,
                                  color: p.inkSecondary,
                                  height: 1.45,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton.icon(
                      onPressed: _sharePriestInvite,
                      icon: const Icon(Icons.share_rounded, size: 17),
                      label: Text(
                        'مشاركة دعوة لأب اعترافي',
                        style: GoogleFonts.cairo(fontSize: 13, fontWeight: FontWeight.bold),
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
