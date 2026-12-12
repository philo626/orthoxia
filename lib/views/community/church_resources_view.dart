import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/services/church_resources_service.dart';
import '../../core/services/content_moderation_service.dart';
import '../../core/services/storage_service.dart';
import '../../core/theme/app_palette.dart';
import '../../core/widgets/coptic_cross.dart';
import '../../core/widgets/luxe_widgets.dart';
import '../../core/widgets/sacred_section_banner.dart';
import '../../models/church_resource_model.dart';
import '../../models/coptic_churches_catalog.dart';
import '../onboarding/auth_view.dart';

/// «محتاجين / عندنا» — Inter-Church Resource Sharing Network
/// - Connects Coptic church ministries so unused equipment, books, sound gear,
///   or sign-language servants at one church can bless an event at another.
/// - Strictly service-to-service: personal phone numbers are blocked automatically.
class ChurchResourcesView extends StatefulWidget {
  final Stream<List<ChurchResourcePost>>? overridePostsStream;
  final bool showAppBar;

  const ChurchResourcesView({
    super.key,
    this.overridePostsStream,
    this.showAppBar = true,
  });

  @override
  State<ChurchResourcesView> createState() => _ChurchResourcesViewState();
}

class _ChurchResourcesViewState extends State<ChurchResourcesView> {
  final ChurchResourcesService _service = ChurchResourcesService();
  final ContentModerationService _moderation = ContentModerationService();
  final StorageService _storage = StorageService();

  String _selectedTab = 'all'; // 'all' | 'need' | 'available'
  String _selectedCategory = 'all';
  String _selectedDiocese = 'الكل';
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _moderation.ensureLoaded().then((_) {
      if (mounted) setState(() {});
    });
  }

  List<ChurchResourcePost> _filterPosts(List<ChurchResourcePost> posts) {
    final q = _searchQuery.trim().toLowerCase();
    return posts.where((post) {
      if (_moderation.isHidden('church_resource', post.id)) return false;
      if (_selectedTab != 'all' && post.postType != _selectedTab) return false;
      if (_selectedCategory != 'all' && post.category != _selectedCategory) {
        return false;
      }
      if (_selectedDiocese != 'الكل' && post.diocese != _selectedDiocese) {
        return false;
      }
      if (q.isNotEmpty) {
        final hay =
            '${post.title} ${post.description} ${post.serviceName} ${post.churchName} ${post.diocese}'
                .toLowerCase();
        if (!hay.contains(q)) return false;
      }
      return true;
    }).toList();
  }

  void _requireSignInDialog() {
    final p = context.palette;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: p.surface,
        title: Text(
          'سجّل دخولك للتنسيق باسم الخدمة',
          style: GoogleFonts.amiri(
              fontSize: 21, fontWeight: FontWeight.bold, color: p.ink),
        ),
        content: Text(
          'يمكنك تصفح كل الاحتياجات والموارد بحرية، وللنشر أو الضغط على «نقدر نساعد» سجّل دخولك بحسابك أولاً.',
          style: GoogleFonts.cairo(
              fontSize: 13, color: p.inkSecondary, height: 1.55),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('لاحقاً', style: GoogleFonts.cairo(color: p.inkMuted)),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.push(context, luxeRoute(const AuthView()));
            },
            child: Text('تسجيل الدخول',
                style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  Future<void> _openCreatePostSheet() async {
    if (_service.currentUid == null) {
      _requireSignInDialog();
      return;
    }
    HapticFeedback.selectionClick();
    final p = context.palette;

    String postType = _selectedTab == 'available' ? 'available' : 'need';
    String category = ChurchResourceCategory.all.first.id;
    String diocese = CopticDiocesesCatalog.dioceses.first;
    final savedDiocese = _storage.isPriestRole()
        ? _storage.getPriestDiocese()
        : _storage.getConfessionFatherDiocese();
    if (CopticDiocesesCatalog.dioceses.contains(savedDiocese)) {
      diocese = savedDiocese;
    }

    final savedChurch = _storage.isPriestRole()
        ? _storage.getPriestChurch()
        : _storage.getConfessionFatherChurch();

    final titleCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    final serviceCtrl = TextEditingController();
    final churchCtrl = TextEditingController(text: savedChurch);
    final dateCtrl = TextEditingController();
    String? errorMsg;
    bool submitting = false;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          return Padding(
            padding:
                EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
            child: Container(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(ctx).size.height * 0.90,
              ),
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 22),
              decoration: BoxDecoration(
                color: p.surface,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(24)),
                border: Border(top: BorderSide(color: p.goldBorder)),
              ),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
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
                    Row(
                      children: [
                        CopticCross(size: 18, color: p.gold),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'انشر احتياج أو مورد باسم الخدمة',
                            style: GoogleFonts.amiri(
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
                    // Need vs Available segmented choice
                    Row(
                      children: [
                        Expanded(
                          child: ChoiceChip(
                            showCheckmark: false,
                            selected: postType == 'need',
                            selectedColor: p.crimson,
                            backgroundColor: p.surfaceSubtle,
                            label: Center(
                              child: Text(
                                '🙏 محتاجين للخدمة',
                                style: GoogleFonts.cairo(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.bold,
                                  color: postType == 'need'
                                      ? Colors.white
                                      : p.ink,
                                ),
                              ),
                            ),
                            onSelected: (_) =>
                                setSheet(() => postType = 'need'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ChoiceChip(
                            showCheckmark: false,
                            selected: postType == 'available',
                            selectedColor: p.sage,
                            backgroundColor: p.surfaceSubtle,
                            label: Center(
                              child: Text(
                                '🎁 عندنا متاح نساعد به',
                                style: GoogleFonts.cairo(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.bold,
                                  color: postType == 'available'
                                      ? Colors.white
                                      : p.ink,
                                ),
                              ),
                            ),
                            onSelected: (_) =>
                                setSheet(() => postType = 'available'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    // Category Picker
                    DropdownButtonFormField<String>(
                      initialValue: category,
                      dropdownColor: p.surfaceElevated,
                      decoration: InputDecoration(
                        labelText: 'نوع المورد / الخدمة',
                        labelStyle: GoogleFonts.cairo(fontSize: 12, color: p.inkMuted),
                        filled: true,
                        fillColor: p.surfaceSubtle,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      items: ChurchResourceCategory.all
                          .map((c) => DropdownMenuItem(
                                value: c.id,
                                child: Text(
                                  '${c.emoji} ${c.label}',
                                  style: GoogleFonts.cairo(
                                      fontSize: 13, color: p.ink),
                                ),
                              ))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setSheet(() => category = v);
                      },
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: titleCtrl,
                      style: GoogleFonts.cairo(fontSize: 13.5, color: p.ink),
                      decoration: InputDecoration(
                        labelText: postType == 'need'
                            ? 'محتاجين إيه؟ (مثال: بروجيكتور ليوم الجمعة)'
                            : 'عندنا إيه متاح؟ (مثال: بروجيكتور وسماعة متاحين)',
                        labelStyle: GoogleFonts.cairo(fontSize: 12, color: p.inkMuted),
                        filled: true,
                        fillColor: p.surfaceSubtle,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: serviceCtrl,
                      style: GoogleFonts.cairo(fontSize: 13.5, color: p.ink),
                      decoration: InputDecoration(
                        labelText: 'اسم الخدمة (مثال: خدمة ابتدائي / مدارس الأحد)',
                        labelStyle: GoogleFonts.cairo(fontSize: 12, color: p.inkMuted),
                        filled: true,
                        fillColor: p.surfaceSubtle,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: churchCtrl,
                            style: GoogleFonts.cairo(fontSize: 13, color: p.ink),
                            decoration: InputDecoration(
                              labelText: 'اسم الكنيسة',
                              labelStyle: GoogleFonts.cairo(
                                  fontSize: 11.5, color: p.inkMuted),
                              filled: true,
                              fillColor: p.surfaceSubtle,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            initialValue: diocese,
                            isExpanded: true,
                            dropdownColor: p.surfaceElevated,
                            decoration: InputDecoration(
                              labelText: 'الإيبارشية / المنطقة',
                              labelStyle: GoogleFonts.cairo(
                                  fontSize: 11.5, color: p.inkMuted),
                              filled: true,
                              fillColor: p.surfaceSubtle,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            items: CopticDiocesesCatalog.dioceses
                                .map((d) => DropdownMenuItem(
                                      value: d,
                                      child: Text(
                                        d,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: GoogleFonts.cairo(
                                            fontSize: 12, color: p.ink),
                                      ),
                                    ))
                                .toList(),
                            onChanged: (v) {
                              if (v != null) setSheet(() => diocese = v);
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: dateCtrl,
                      style: GoogleFonts.cairo(fontSize: 13, color: p.ink),
                      decoration: InputDecoration(
                        labelText: 'التوقيت المطلوب / المتاح (مثال: الجمعة القادمة)',
                        labelStyle: GoogleFonts.cairo(fontSize: 12, color: p.inkMuted),
                        filled: true,
                        fillColor: p.surfaceSubtle,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: descCtrl,
                      maxLines: 3,
                      style: GoogleFonts.cairo(fontSize: 13, color: p.ink),
                      decoration: InputDecoration(
                        labelText:
                            'التفاصيل (عدد الأطفال، مدة الاستعارة... بدون أرقام تليفون)',
                        labelStyle: GoogleFonts.cairo(fontSize: 12, color: p.inkMuted),
                        filled: true,
                        fillColor: p.surfaceSubtle,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    if (errorMsg != null) ...[
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: p.crimsonSoft,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: p.crimson),
                        ),
                        child: Text(
                          errorMsg!,
                          style: GoogleFonts.cairo(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: p.crimson,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: p.accent,
                        foregroundColor: p.onAccent,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: submitting
                          ? null
                          : () async {
                              setSheet(() {
                                submitting = true;
                                errorMsg = null;
                              });
                              final res = await _service.createPost(
                                postType: postType,
                                category: category,
                                title: titleCtrl.text,
                                description: descCtrl.text,
                                serviceName: serviceCtrl.text,
                                churchName: churchCtrl.text,
                                diocese: diocese,
                                neededDateText: dateCtrl.text,
                              );
                              if (!ctx.mounted) return;
                              if (res.ok) {
                                Navigator.pop(ctx);
                                if (mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      behavior: SnackBarBehavior.floating,
                                      content: Text(res.message,
                                          style: GoogleFonts.cairo(fontSize: 12.5)),
                                    ),
                                  );
                                }
                              } else {
                                setSheet(() {
                                  submitting = false;
                                  errorMsg = res.message;
                                });
                              }
                            },
                      icon: submitting
                          ? SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: p.onAccent,
                              ),
                            )
                          : const Icon(Icons.send_rounded, size: 18),
                      label: Text(
                        submitting ? 'جارٍ النشر...' : 'نشر باسم الخدمة ☦',
                        style: GoogleFonts.cairo(
                            fontSize: 14, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
    titleCtrl.dispose();
    descCtrl.dispose();
    serviceCtrl.dispose();
    churchCtrl.dispose();
    dateCtrl.dispose();
  }

  Future<void> _openCoordinationSheet(ChurchResourcePost post) async {
    if (_service.currentUid == null) {
      _requireSignInDialog();
      return;
    }
    HapticFeedback.selectionClick();
    final p = context.palette;

    final defaultChurch = _storage.isPriestRole()
        ? _storage.getPriestChurch()
        : _storage.getConfessionFatherChurch();
    final serviceCtrl = TextEditingController();
    final churchCtrl = TextEditingController(text: defaultChurch);
    final msgCtrl = TextEditingController();
    String? errorMsg;
    bool sending = false;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          return Padding(
            padding:
                EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
            child: Container(
              height: MediaQuery.of(ctx).size.height * 0.80,
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              decoration: BoxDecoration(
                color: p.surface,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(24)),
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
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Icon(Icons.handshake_rounded, color: p.gold, size: 22),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              post.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.amiri(
                                fontSize: 19,
                                fontWeight: FontWeight.bold,
                                color: p.ink,
                              ),
                            ),
                            Text(
                              '${post.serviceName} • ${post.churchName}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.cairo(
                                  fontSize: 11.5, color: p.inkSecondary),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: Icon(Icons.close_rounded, color: p.inkMuted),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                  const Divider(),
                  Expanded(
                    child: StreamBuilder<List<ResourceOfferMessage>>(
                      stream: _service.watchOffers(post.id),
                      builder: (context, snap) {
                        final offers = snap.data ?? const [];
                        if (offers.isEmpty) {
                          return Center(
                            child: Padding(
                              padding: const EdgeInsets.all(20),
                              child: Text(
                                'كن أول خدمة تمد يد المحبة 🤝\nاكتب اسم خدمتك وكنيستك ورسالة التنسيق هنا بدون نشر أرقام شخصية.',
                                textAlign: TextAlign.center,
                                style: GoogleFonts.cairo(
                                    fontSize: 12.5,
                                    color: p.inkMuted,
                                    height: 1.6),
                              ),
                            ),
                          );
                        }
                        return ListView.separated(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          itemCount: offers.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 8),
                          itemBuilder: (_, i) {
                            final o = offers[i];
                            final isMine = o.senderUid == _service.currentUid;
                            return Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: isMine ? p.goldSoft : p.surfaceSubtle,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: isMine ? p.goldBorder : p.border,
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          '${o.senderServiceName} — ${o.senderChurchName}',
                                          style: GoogleFonts.cairo(
                                            fontSize: 12,
                                            fontWeight: FontWeight.bold,
                                            color: p.accent,
                                          ),
                                        ),
                                      ),
                                      if (o.isVerifiedChurch)
                                        Icon(Icons.verified_rounded,
                                            size: 16, color: p.gold),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    o.message,
                                    style: GoogleFonts.cairo(
                                      fontSize: 13,
                                      color: p.ink,
                                      height: 1.5,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        );
                      },
                    ),
                  ),
                  const Divider(),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: serviceCtrl,
                          style: GoogleFonts.cairo(fontSize: 12.5, color: p.ink),
                          decoration: InputDecoration(
                            isDense: true,
                            hintText: 'اسم خدمتك',
                            hintStyle: GoogleFonts.cairo(
                                fontSize: 11.5, color: p.inkMuted),
                            filled: true,
                            fillColor: p.surfaceSubtle,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: churchCtrl,
                          style: GoogleFonts.cairo(fontSize: 12.5, color: p.ink),
                          decoration: InputDecoration(
                            isDense: true,
                            hintText: 'اسم كنيستك',
                            hintStyle: GoogleFonts.cairo(
                                fontSize: 11.5, color: p.inkMuted),
                            filled: true,
                            fillColor: p.surfaceSubtle,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: msgCtrl,
                          style: GoogleFonts.cairo(fontSize: 13, color: p.ink),
                          decoration: InputDecoration(
                            isDense: true,
                            hintText:
                                'مثال: عندنا بروجيكتور فاضي يوم الجمعة ومستعدين نسلمه في الكنيسة...',
                            hintStyle: GoogleFonts.cairo(
                                fontSize: 11.5, color: p.inkMuted),
                            filled: true,
                            fillColor: p.surfaceSubtle,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: p.accent,
                          foregroundColor: p.onAccent,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: sending
                            ? null
                            : () async {
                                setSheet(() {
                                  sending = true;
                                  errorMsg = null;
                                });
                                final res = await _service.sendHelpOffer(
                                  post: post,
                                  senderServiceName: serviceCtrl.text,
                                  senderChurchName: churchCtrl.text,
                                  message: msgCtrl.text,
                                );
                                if (!ctx.mounted) return;
                                setSheet(() {
                                  sending = false;
                                  if (res.ok) {
                                    msgCtrl.clear();
                                  } else {
                                    errorMsg = res.message;
                                  }
                                });
                              },
                        child: Text(
                          'إرسال',
                          style: GoogleFonts.cairo(
                              fontSize: 12.5, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                  if (errorMsg != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      errorMsg!,
                      style: GoogleFonts.cairo(
                          fontSize: 11.5,
                          color: p.crimson,
                          fontWeight: FontWeight.bold),
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
    serviceCtrl.dispose();
    churchCtrl.dispose();
    msgCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    return Scaffold(
      backgroundColor: p.canvas,
      appBar: widget.showAppBar
          ? AppBar(
              backgroundColor: p.canvas,
              foregroundColor: p.ink,
              elevation: 0,
              title: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'محتاجين / عندنا',
                    style: GoogleFonts.amiri(
                      fontSize: 23,
                      fontWeight: FontWeight.bold,
                      color: p.ink,
                    ),
                  ),
                  Text(
                    'شبكة تبادل موارد الخدمات بين الكنائس',
                    style: GoogleFonts.cairo(fontSize: 11, color: p.inkMuted),
                  ),
                ],
              ),
            )
          : null,
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: p.accent,
        foregroundColor: p.onAccent,
        onPressed: _openCreatePostSheet,
        icon: const Icon(Icons.add_rounded),
        label: Text(
          'انشر باسم الخدمة',
          style: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 13),
        ),
      ),
      body: Column(
        children: [
          const SacredSectionBanner(
            imageAsset: 'assets/images/banner_community_fellowship.jpg',
            title: 'محتاجين / عندنا بين الكنائس',
            subtitle: 'شبكة محبة وتبادل موارد الخدمة بين الكنائس بأمان وخصوصية',
            badge: 'خدمة الكنيسة',
            height: 86,
            margin: EdgeInsets.fromLTRB(16, 6, 16, 6),
          ),
          // Privacy Pledge Banner
          Container(
            margin: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: p.goldSoft,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: p.goldBorder),
            ),
            child: Row(
              children: [
                Icon(Icons.shield_outlined, size: 18, color: p.gold),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'حاجة مركونة في كنيسة ممكن تنجّح يوم كامل في كنيسة تانية — الطلبات باسم الخدمة فقط بدون أرقام شخصية.',
                    style: GoogleFonts.cairo(
                        fontSize: 11.5, color: p.ink, height: 1.45),
                  ),
                ),
              ],
            ),
          ),

          // Main Tabs: All / Needs / Available
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                _tabPill(p, 'all', 'الكل'),
                const SizedBox(width: 6),
                _tabPill(p, 'need', '🙏 محتاجين'),
                const SizedBox(width: 6),
                _tabPill(p, 'available', '🎁 عندنا متاح'),
              ],
            ),
          ),

          const SizedBox(height: 8),

          // Search + Diocese Filter Row
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(
                  flex: 3,
                  child: TextField(
                    onChanged: (v) => setState(() => _searchQuery = v),
                    style: GoogleFonts.cairo(fontSize: 12.5, color: p.ink),
                    decoration: InputDecoration(
                      isDense: true,
                      prefixIcon:
                          Icon(Icons.search_rounded, size: 19, color: p.gold),
                      hintText: 'ابحث: بروجيكتور، لغة إشارة، كتب...',
                      hintStyle:
                          GoogleFonts.cairo(fontSize: 11.5, color: p.inkMuted),
                      filled: true,
                      fillColor: p.surface,
                      contentPadding: const EdgeInsets.symmetric(vertical: 8),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: p.border),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 2,
                  child: DropdownButtonFormField<String>(
                    initialValue: _selectedDiocese,
                    isExpanded: true,
                    dropdownColor: p.surfaceElevated,
                    decoration: InputDecoration(
                      isDense: true,
                      filled: true,
                      fillColor: p.surface,
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 8),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: p.border),
                      ),
                    ),
                    items: ['الكل', ...CopticDiocesesCatalog.dioceses]
                        .map((d) => DropdownMenuItem(
                              value: d,
                              child: Text(
                                d,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.cairo(
                                    fontSize: 11.5, color: p.ink),
                              ),
                            ))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _selectedDiocese = v);
                    },
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 8),

          // Category Chips
          SizedBox(
            height: 36,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                _catChip(p, 'all', 'كل الموارد'),
                for (final c in ChurchResourceCategory.all)
                  _catChip(p, c.id, '${c.emoji} ${c.label}'),
              ],
            ),
          ),

          const SizedBox(height: 8),

          // Live Feed
          Expanded(
            child: StreamBuilder<List<ChurchResourcePost>>(
              stream: widget.overridePostsStream ?? _service.watchPosts(),
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting &&
                    !snap.hasData) {
                  return Center(
                    child: CircularProgressIndicator(color: p.accent),
                  );
                }
                final filtered = _filterPosts(snap.data ?? const []);
                if (filtered.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(28),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.volunteer_activism_rounded,
                              size: 46, color: p.gold),
                          const SizedBox(height: 10),
                          Text(
                            'مفيش طلبات أو موارد منشورة في التصنيف ده حالياً',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.cairo(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: p.ink,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'ابدأ أنت وانشر احتياج خدمتك أو حاجة متاحة في كنيستك تساعد بيها كنيسة تانية ☦',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.cairo(
                                fontSize: 12, color: p.inkMuted, height: 1.5),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                  itemCount: filtered.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (_, idx) => _buildPostCard(p, filtered[idx]),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _tabPill(AppPalette p, String id, String label) {
    final sel = _selectedTab == id;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          setState(() => _selectedTab = id);
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: sel ? p.accent : p.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: sel ? p.accent : p.border),
          ),
          child: Text(
            label,
            style: GoogleFonts.cairo(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: sel ? p.onAccent : p.ink,
            ),
          ),
        ),
      ),
    );
  }

  Widget _catChip(AppPalette p, String id, String label) {
    final sel = _selectedCategory == id;
    return Padding(
      padding: const EdgeInsets.only(left: 6),
      child: ChoiceChip(
        showCheckmark: false,
        selected: sel,
        selectedColor: p.accent,
        backgroundColor: p.surface,
        side: BorderSide(color: sel ? p.accent : p.border),
        label: Text(
          label,
          style: GoogleFonts.cairo(
            fontSize: 11,
            fontWeight: FontWeight.bold,
            color: sel ? p.onAccent : p.ink,
          ),
        ),
        onSelected: (_) {
          HapticFeedback.selectionClick();
          setState(() => _selectedCategory = id);
        },
      ),
    );
  }

  Widget _buildPostCard(AppPalette p, ChurchResourcePost post) {
    final cat = ChurchResourceCategory.byId(post.category);
    final isMine =
        _service.currentUid != null && post.authorUid == _service.currentUid;
    final typeColor = post.isNeed ? p.crimson : p.sage;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: p.surfaceElevated,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: post.isFulfilled
              ? p.sage.withValues(alpha: 0.45)
              : p.goldBorder,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 6,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                  color: typeColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  post.isNeed ? 'محتاجين' : 'عندنا متاح',
                  style: GoogleFonts.cairo(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: typeColor,
                  ),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: p.surfaceSubtle,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '${cat.emoji} ${cat.label}',
                  style: GoogleFonts.cairo(
                      fontSize: 10.5, color: p.inkSecondary),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: post.isFulfilled
                      ? p.sage.withValues(alpha: 0.16)
                      : p.goldSoft,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  post.statusLabelAr,
                  style: GoogleFonts.cairo(
                    fontSize: 10.5,
                    fontWeight: FontWeight.bold,
                    color: post.isFulfilled ? p.sage : p.accent,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            post.title,
            style: GoogleFonts.amiri(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: p.ink,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            post.description,
            style: GoogleFonts.cairo(
                fontSize: 12.5, color: p.inkSecondary, height: 1.55),
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Icon(Icons.church_rounded, size: 14, color: p.gold),
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  '${post.serviceName} • ${post.churchName} (${post.diocese})',
                  style: GoogleFonts.cairo(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: p.ink,
                    height: 1.4,
                  ),
                ),
              ),
              if (post.isVerifiedChurch) ...[
                const SizedBox(width: 4),
                Padding(
                  padding: const EdgeInsets.only(top: 1),
                  child: Icon(Icons.verified_rounded, size: 15, color: p.gold),
                ),
              ],
            ],
          ),
          if (post.neededDateText.isNotEmpty) ...[
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(Icons.event_rounded, size: 14, color: p.accent),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    post.neededDateText,
                    style: GoogleFonts.cairo(
                      fontSize: 11.5,
                      fontWeight: FontWeight.bold,
                      color: p.accent,
                    ),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor:
                        post.isFulfilled ? p.surfaceSubtle : p.accent,
                    foregroundColor:
                        post.isFulfilled ? p.inkMuted : p.onAccent,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () => _openCoordinationSheet(post),
                  icon: const Icon(Icons.handshake_rounded, size: 18),
                  label: Text(
                    post.offersCount > 0
                        ? (post.isNeed
                            ? 'نقدر نساعد (${post.offersCount} عروض)'
                            : 'تواصل للاستعارة (${post.offersCount})')
                        : (post.isNeed ? 'نقدر نساعد 🤝' : 'خدمتنا محتاجاه 🤝'),
                    style: GoogleFonts.cairo(
                        fontSize: 12.5, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              if (isMine) ...[
                const SizedBox(width: 8),
                PopupMenuButton<String>(
                  icon: Icon(Icons.more_vert_rounded, color: p.inkMuted),
                  onSelected: (action) async {
                    if (action == 'delete') {
                      await _service.deletePost(post.id);
                    } else {
                      await _service.updatePostStatus(post.id, action);
                    }
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(
                        value: 'fulfilled', child: Text('تحديد كـ «تمّت المساعدة ✓»')),
                    PopupMenuItem(value: 'open', child: Text('إعادة الفتح')),
                    PopupMenuItem(value: 'delete', child: Text('حذف الطلب')),
                  ],
                ),
              ] else ...[
                const SizedBox(width: 4),
                IconButton(
                  tooltip: 'إبلاغ أو إخفاء',
                  visualDensity: VisualDensity.compact,
                  icon: Icon(Icons.flag_outlined, size: 19, color: p.inkMuted),
                  onPressed: () => ContentModerationService.showReportAndHideDialog(
                    context,
                    targetType: 'church_resource',
                    targetId: post.id,
                    itemTitle: post.title,
                    onHidden: () {
                      if (mounted) setState(() {});
                    },
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
