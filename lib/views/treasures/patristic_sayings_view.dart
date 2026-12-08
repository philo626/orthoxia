import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/theme/app_palette.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/coptic_cross.dart';
import '../../core/widgets/luxe_widgets.dart';
import '../../core/widgets/sapphire_home_widgets.dart';
import '../../providers/theme_provider.dart';
import '../home/widgets/share_verse_dialog.dart';

/// Sacred Illuminated Encyclopedia of Bustan Al-Rohban & Patristic Sayings
/// («بستان الرهبان وموسوعة أقوال الآباء والقديسين»):
/// - 280+ authentic sayings across Bustan Al-Rohban, Early Church Fathers,
///   Desert Mothers & Modern Coptic Saints (100% offline!).
/// - Interactive «أعطني كلمة منفعة يا أبي» Desert Father word drawer.
/// - Collection tabs, Fathers & Mothers directory sheet, 14 chapter topics,
///   Arabic-normalized search, persistent local favorites & Zen meditation view.
class PatristicSayingsView extends StatefulWidget {
  const PatristicSayingsView({super.key});

  @override
  State<PatristicSayingsView> createState() => _PatristicSayingsViewState();
}

class _PatristicSayingsViewState extends State<PatristicSayingsView> {
  static const String _favPrefKey = 'patristic_sayings_favorites_v1';

  static const List<({String id, String label, IconData icon})> _collections = [
    (id: 'الكل', label: 'الكل', icon: Icons.auto_awesome_rounded),
    (id: 'بستان الرهبان', label: 'بستان الرهبان', icon: Icons.park_rounded),
    (id: 'آباء الكنيسة الأولين', label: 'آباء الكنيسة', icon: Icons.account_balance_rounded),
    (id: 'الأمهات القديسات', label: 'الأمهات القديسات', icon: Icons.spa_rounded),
    (id: 'قديسو العصر الحديث', label: 'قديسو العصر', icon: Icons.church_rounded),
    (id: 'المفضلة', label: 'مفضلتي', icon: Icons.favorite_rounded),
  ];

  final Random _rng = Random();
  List<Map<String, dynamic>> _sayings = [];
  Set<String> _favoriteKeys = <String>{};
  bool _loading = true;
  String _selectedCollection = 'الكل';
  String _selectedTopic = 'الكل';
  String _selectedFather = 'الكل';
  String _query = '';
  final TextEditingController _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  static String _normalizeAr(String s) {
    return s
        .replaceAll(RegExp(r'[\u064B-\u065F\u0670]'), '')
        .replaceAll('أ', 'ا')
        .replaceAll('إ', 'ا')
        .replaceAll('آ', 'ا')
        .replaceAll('ة', 'ه')
        .replaceAll('ى', 'ي')
        .toLowerCase()
        .trim();
  }

  static String _sayingKey(Map<String, dynamic> s) =>
      '${s['father'] ?? ''}|${s['text'] ?? ''}';

  Future<void> _load() async {
    try {
      final raw =
          await rootBundle.loadString('assets/data/patristic_sayings.json');
      final list = (jsonDecode(raw) as List)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
      final prefs = await SharedPreferences.getInstance();
      final favs = prefs.getStringList(_favPrefKey) ?? const <String>[];
      if (mounted) {
        setState(() {
          _sayings = list;
          _favoriteKeys = favs.toSet();
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _toggleFavorite(Map<String, dynamic> s) async {
    HapticFeedback.selectionClick();
    final key = _sayingKey(s);
    final updated = Set<String>.from(_favoriteKeys);
    if (updated.contains(key)) {
      updated.remove(key);
    } else {
      updated.add(key);
    }
    setState(() => _favoriteKeys = updated);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_favPrefKey, updated.toList());
    } catch (_) {}
  }

  List<Map<String, dynamic>> get _filteredSayings {
    final nq = _normalizeAr(_query);
    return _sayings.where((s) {
      if (_selectedCollection == 'المفضلة') {
        if (!_favoriteKeys.contains(_sayingKey(s))) return false;
      } else if (_selectedCollection != 'الكل') {
        if ('${s['collection'] ?? ''}' != _selectedCollection) return false;
      }
      if (_selectedTopic != 'الكل' && '${s['topic'] ?? ''}' != _selectedTopic) {
        return false;
      }
      if (_selectedFather != 'الكل' &&
          '${s['father'] ?? ''}' != _selectedFather) {
        return false;
      }
      if (nq.isEmpty) return true;
      return _normalizeAr('${s['text']}').contains(nq) ||
          _normalizeAr('${s['father']}').contains(nq) ||
          _normalizeAr('${s['topic']}').contains(nq) ||
          _normalizeAr('${s['source'] ?? ''}').contains(nq);
    }).toList();
  }

  Map<String, int> get _fatherCounts {
    final counts = <String, int>{};
    for (final s in _sayings) {
      final f = '${s['father'] ?? ''}'.trim();
      if (f.isNotEmpty) counts[f] = (counts[f] ?? 0) + 1;
    }
    return counts;
  }

  List<MapEntry<String, int>> get _sortedFathers {
    final entries = _fatherCounts.entries.toList()
      ..sort((a, b) {
        final cmp = b.value.compareTo(a.value);
        return cmp != 0 ? cmp : a.key.compareTo(b.key);
      });
    return entries;
  }

  void _openWordOfBenefitSheet({Map<String, dynamic>? initialSaying}) {
    if (_sayings.isEmpty) return;
    HapticFeedback.mediumImpact();
    final p = context.palette;
    final pool = _selectedCollection == 'بستان الرهبان'
        ? _sayings.where((s) => s['collection'] == 'بستان الرهبان').toList()
        : _sayings;
    final effectivePool = pool.isEmpty ? _sayings : pool;
    Map<String, dynamic> current =
        initialSaying ?? effectivePool[_rng.nextInt(effectivePool.length)];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          final isFav = _favoriteKeys.contains(_sayingKey(current));
          return Container(
            margin: const EdgeInsets.only(top: 56),
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 26),
            decoration: BoxDecoration(
              color: p.surface,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(28)),
              border: Border(top: BorderSide(color: p.goldBorder, width: 1.4)),
            ),
            child: SafeArea(
              top: false,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 44,
                        height: 4,
                        decoration: BoxDecoration(
                          color: p.border,
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        CopticCross(size: 16, color: p.gold),
                        const SizedBox(width: 8),
                        Text(
                          initialSaying != null
                              ? 'تأمل هادئ في قول الآباء'
                              : 'كلمة منفعة لحياتك اليوم',
                          style: AppTypography.sacred(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: p.gold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 280),
                      child: Container(
                        key: ValueKey(_sayingKey(current)),
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: p.surfaceElevated,
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(color: p.goldBorder, width: 1.3),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: [
                                _metaTag(
                                  p: p,
                                  label: '${current['collection'] ?? 'بستان الرهبان'}',
                                  highlighted: true,
                                ),
                                _metaTag(
                                  p: p,
                                  label: '${current['topic'] ?? ''}',
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            Container(
                              padding: const EdgeInsets.only(right: 14),
                              decoration: BoxDecoration(
                                border: Border(
                                  right: BorderSide(color: p.gold, width: 3.5),
                                ),
                              ),
                              child: SelectableText(
                                '«${current['text']}»',
                                style: AppTypography.sacred(
                                  fontSize: 22.5,
                                  height: 1.85,
                                  color: p.ink,
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              '— ${current['father']}',
                              style: AppTypography.ui(
                                fontSize: 13.5,
                                fontWeight: FontWeight.bold,
                                color: p.gold,
                              ),
                            ),
                            if ('${current['source'] ?? ''}'.isNotEmpty) ...[
                              const SizedBox(height: 2),
                              Text(
                                '${current['source']}',
                                style: AppTypography.ui(
                                  fontSize: 11.5,
                                  color: p.inkMuted,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () {
                              HapticFeedback.lightImpact();
                              setSheet(() {
                                current = effectivePool[
                                    _rng.nextInt(effectivePool.length)];
                              });
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: p.gold,
                              foregroundColor: const Color(0xFF0A1224),
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            icon: const Icon(Icons.auto_awesome_rounded,
                                size: 18),
                            label: Text(
                              'اسحب كلمة منفعة أخرى',
                              style: AppTypography.ui(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton.filledTonal(
                          tooltip: isFav ? 'إزالة من المفضلة' : 'حفظ في المفضلة',
                          style: IconButton.styleFrom(
                            backgroundColor:
                                isFav ? p.crimson.withValues(alpha: 0.16) : p.surfaceElevated,
                            foregroundColor: isFav ? p.crimson : p.inkSecondary,
                          ),
                          onPressed: () async {
                            await _toggleFavorite(current);
                            setSheet(() {});
                          },
                          icon: Icon(
                            isFav
                                ? Icons.favorite_rounded
                                : Icons.favorite_border_rounded,
                          ),
                        ),
                        const SizedBox(width: 4),
                        IconButton.filledTonal(
                          tooltip: 'بطاقة بركة للمشاركة',
                          style: IconButton.styleFrom(
                            backgroundColor: p.goldSoft,
                            foregroundColor: p.gold,
                          ),
                          onPressed: () {
                            Navigator.pop(ctx);
                            ShareVerseDialog.show(
                              context,
                              headerBadge: 'بستان الرهبان • ${current['topic']}',
                              verseText: '${current['text']}',
                              reference: '${current['father']}',
                            );
                          },
                          icon: const Icon(Icons.ios_share_rounded),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  void _openFathersDirectorySheet() {
    HapticFeedback.selectionClick();
    final p = context.palette;
    final fathers = _sortedFathers;
    String sheetQuery = '';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          final nq = _normalizeAr(sheetQuery);
          final list = fathers
              .where((e) => nq.isEmpty || _normalizeAr(e.key).contains(nq))
              .toList();
          return Container(
            height: MediaQuery.of(ctx).size.height * 0.78,
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 16),
            decoration: BoxDecoration(
              color: p.surface,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(26)),
              border: Border(top: BorderSide(color: p.goldBorder)),
            ),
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
                    CopticCross(size: 16, color: p.gold),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'دليل الآباء والرهبان والقديسات (${toArabicDigits('${fathers.length}')})',
                        style: AppTypography.sacred(
                          fontSize: 21,
                          fontWeight: FontWeight.bold,
                          color: p.ink,
                        ),
                      ),
                    ),
                    if (_selectedFather != 'الكل')
                      TextButton(
                        onPressed: () {
                          setState(() => _selectedFather = 'الكل');
                          Navigator.pop(ctx);
                        },
                        child: Text(
                          'عرض الجميع',
                          style: AppTypography.ui(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: p.gold,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                TextField(
                  onChanged: (v) => setSheet(() => sheetQuery = v),
                  style: AppTypography.ui(fontSize: 13, color: p.ink),
                  decoration: InputDecoration(
                    hintText: 'ابحث باسم الأب أو الأم القديسة...',
                    prefixIcon:
                        Icon(Icons.search_rounded, size: 19, color: p.gold),
                    filled: true,
                    fillColor: p.surfaceSubtle,
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: p.border),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: ListView.separated(
                    itemCount: list.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 6),
                    itemBuilder: (_, idx) {
                      final entry = list[idx];
                      final isSel = _selectedFather == entry.key;
                      return ListTile(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                          side: BorderSide(
                              color: isSel ? p.gold : p.border),
                        ),
                        tileColor: isSel ? p.goldSoft : p.surfaceElevated,
                        leading: CircleAvatar(
                          radius: 17,
                          backgroundColor: p.goldSoft,
                          child: CopticCross(size: 14, color: p.gold),
                        ),
                        title: Text(
                          entry.key,
                          style: AppTypography.ui(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: p.ink,
                          ),
                        ),
                        trailing: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 9, vertical: 3),
                          decoration: BoxDecoration(
                            color: p.surfaceSubtle,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            '${toArabicDigits('${entry.value}')} ${entry.value == 1 ? 'قول' : 'أقوال'}',
                            style: AppTypography.ui(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: p.gold,
                            ),
                          ),
                        ),
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(() {
                            _selectedFather = entry.key;
                            _selectedCollection = 'الكل';
                            _selectedTopic = 'الكل';
                          });
                          Navigator.pop(ctx);
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final fontScale = context.watch<ThemeProvider>().fontScale;

    final topics = <String>['الكل'];
    for (final s in _sayings) {
      final t = '${s['topic'] ?? ''}'.trim();
      if (t.isNotEmpty && !topics.contains(t)) topics.add(t);
    }

    final filtered = _filteredSayings;
    final topFathers = _sortedFathers.take(16).toList();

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
              'بستان الرهبان وأقوال الآباء',
              style: AppTypography.sacred(
                fontWeight: FontWeight.bold,
                fontSize: 23,
                color: p.ink,
                height: 1.15,
              ),
            ),
            Text(
              '${toArabicDigits('${_sayings.length}')} قولاً موثّقاً عن ${toArabicDigits('${_fatherCounts.length}')} قديساً • بدون إنترنت',
              style: AppTypography.ui(fontSize: 11, color: p.inkMuted),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'اسحب كلمة منفعة',
            icon: Icon(Icons.auto_awesome_rounded, color: p.gold),
            onPressed: () => _openWordOfBenefitSheet(),
          ),
          IconButton(
            tooltip: 'دليل الآباء والرهبان',
            icon: Icon(Icons.groups_rounded, color: p.gold),
            onPressed: _openFathersDirectorySheet,
          ),
        ],
      ),
      body: _loading
          ? Center(
              child: CircularProgressIndicator(color: p.gold, strokeWidth: 2))
          : Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 740),
                child: CustomScrollView(
                  slivers: [
                    // 1. Illustrated Bustan Al-Rohban Hero Card
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
                        child: _buildBustanHeroCard(p),
                      ),
                    ),

                    // 2. Search Bar + Active Father Filter Pill
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            TextField(
                              controller: _searchCtrl,
                              onChanged: (v) => setState(() => _query = v),
                              style: AppTypography.ui(
                                  color: p.ink, fontSize: 13.5),
                              decoration: InputDecoration(
                                hintText:
                                    'ابحث في بستان الرهبان أو باسم قديس (أنطونيوس، بيمن، البابا كيرلس، صمت...)',
                                hintStyle: AppTypography.ui(
                                    color: p.inkMuted, fontSize: 12),
                                prefixIcon: Icon(Icons.search_rounded,
                                    size: 20, color: p.gold),
                                suffixIcon: _query.isNotEmpty
                                    ? IconButton(
                                        icon: Icon(Icons.close_rounded,
                                            size: 18, color: p.inkMuted),
                                        onPressed: () {
                                          _searchCtrl.clear();
                                          setState(() => _query = '');
                                        },
                                      )
                                    : null,
                                filled: true,
                                fillColor: p.surfaceElevated,
                                contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 11),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(15),
                                  borderSide: BorderSide(color: p.border),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(15),
                                  borderSide: BorderSide(color: p.border),
                                ),
                              ),
                            ),
                            if (_selectedFather != 'الكل') ...[
                              const SizedBox(height: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 7),
                                decoration: BoxDecoration(
                                  color: p.goldSoft,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: p.goldBorder),
                                ),
                                child: Row(
                                  children: [
                                    CopticCross(size: 13, color: p.gold),
                                    const SizedBox(width: 7),
                                    Expanded(
                                      child: Text(
                                        'أقوال: $_selectedFather (${toArabicDigits('${filtered.length}')})',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: AppTypography.ui(
                                          fontSize: 12,
                                          fontWeight: FontWeight.bold,
                                          color: p.ink,
                                        ),
                                      ),
                                    ),
                                    GestureDetector(
                                      onTap: () => setState(
                                          () => _selectedFather = 'الكل'),
                                      child: Icon(Icons.close_rounded,
                                          size: 18, color: p.gold),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),

                    // 3. Collection Tabs (بستان الرهبان / آباء الكنيسة / الأمهات / العصر الحديث / مفضلتي)
                    SliverToBoxAdapter(
                      child: SizedBox(
                        height: 40,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          itemCount: _collections.length,
                          separatorBuilder: (_, _) => const SizedBox(width: 7),
                          itemBuilder: (_, i) {
                            final col = _collections[i];
                            final sel = _selectedCollection == col.id;
                            final count = col.id == 'الكل'
                                ? _sayings.length
                                : (col.id == 'المفضلة'
                                    ? _favoriteKeys.length
                                    : _sayings
                                        .where((s) => s['collection'] == col.id)
                                        .length);
                            return ChoiceChip(
                              showCheckmark: false,
                              selected: sel,
                              selectedColor: p.gold,
                              backgroundColor: p.surfaceElevated,
                              side: BorderSide(
                                  color: sel ? p.gold : p.border),
                              avatar: Icon(
                                col.icon,
                                size: 15,
                                color: sel
                                    ? const Color(0xFF0A1224)
                                    : p.gold,
                              ),
                              label: Text(
                                '${col.label} (${toArabicDigits('$count')})',
                                style: AppTypography.ui(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.bold,
                                  color: sel
                                      ? const Color(0xFF0A1224)
                                      : p.ink,
                                ),
                              ),
                              onSelected: (_) {
                                HapticFeedback.selectionClick();
                                setState(() => _selectedCollection = col.id);
                              },
                            );
                          },
                        ),
                      ),
                    ),

                    const SliverToBoxAdapter(child: SizedBox(height: 8)),

                    // 4. Quick Fathers & Mothers Strip
                    if (topFathers.isNotEmpty)
                      SliverToBoxAdapter(
                        child: SizedBox(
                          height: 36,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            itemCount: topFathers.length + 1,
                            separatorBuilder: (_, _) =>
                                const SizedBox(width: 6),
                            itemBuilder: (_, idx) {
                              if (idx == topFathers.length) {
                                return ActionChip(
                                  visualDensity: VisualDensity.compact,
                                  backgroundColor: p.goldSoft,
                                  side: BorderSide(color: p.goldBorder),
                                  label: Text(
                                    'كل الآباء (${toArabicDigits('${_fatherCounts.length}')}) ←',
                                    style: AppTypography.ui(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: p.gold,
                                    ),
                                  ),
                                  onPressed: _openFathersDirectorySheet,
                                );
                              }
                              final f = topFathers[idx];
                              final sel = _selectedFather == f.key;
                              final shortName = f.key
                                  .replaceFirst('القديس ', '')
                                  .replaceFirst('قداسة ', '');
                              return ChoiceChip(
                                showCheckmark: false,
                                visualDensity: VisualDensity.compact,
                                selected: sel,
                                selectedColor: p.accent,
                                backgroundColor: p.surfaceSubtle,
                                side: BorderSide(
                                    color: sel ? p.accent : p.border),
                                label: Text(
                                  shortName,
                                  style: AppTypography.ui(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: sel ? p.onAccent : p.inkSecondary,
                                  ),
                                ),
                                onSelected: (_) {
                                  HapticFeedback.selectionClick();
                                  setState(() {
                                    _selectedFather = sel ? 'الكل' : f.key;
                                  });
                                },
                              );
                            },
                          ),
                        ),
                      ),

                    const SliverToBoxAdapter(child: SizedBox(height: 8)),

                    // 5. Topic Chapters Strip (14 Bustan Chapters)
                    SliverToBoxAdapter(
                      child: SizedBox(
                        height: 34,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          itemCount: topics.length,
                          separatorBuilder: (_, _) => const SizedBox(width: 6),
                          itemBuilder: (_, i) {
                            final t = topics[i];
                            final sel = t == _selectedTopic;
                            return ChoiceChip(
                              showCheckmark: false,
                              visualDensity: VisualDensity.compact,
                              selected: sel,
                              selectedColor: p.goldSoft,
                              backgroundColor: p.surface,
                              side: BorderSide(
                                  color: sel ? p.gold : p.border),
                              label: Text(
                                t,
                                style: AppTypography.ui(
                                  fontSize: 10.8,
                                  fontWeight: FontWeight.w700,
                                  color: sel ? p.gold : p.inkMuted,
                                ),
                              ),
                              onSelected: (_) {
                                HapticFeedback.selectionClick();
                                setState(() => _selectedTopic = t);
                              },
                            );
                          },
                        ),
                      ),
                    ),

                    const SliverToBoxAdapter(child: SizedBox(height: 12)),

                    // 6. Sayings SliverList
                    if (filtered.isEmpty)
                      SliverFillRemaining(
                        hasScrollBody: false,
                        child: Center(
                          child: Padding(
                            padding: const EdgeInsets.all(28),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.menu_book_outlined,
                                    size: 40, color: p.inkSubtle),
                                const SizedBox(height: 8),
                                Text(
                                  _selectedCollection == 'المفضلة'
                                      ? 'مفضلتك لسه فاضية — اضغط علامة القلب ♥ على أي قول لتحفظه هنا.'
                                      : 'لا توجد أقوال مطابقة للبحث الحالي.',
                                  textAlign: TextAlign.center,
                                  style: AppTypography.ui(
                                      color: p.inkMuted, fontSize: 13),
                                ),
                                const SizedBox(height: 10),
                                OutlinedButton(
                                  onPressed: () {
                                    _searchCtrl.clear();
                                    setState(() {
                                      _query = '';
                                      _selectedCollection = 'الكل';
                                      _selectedTopic = 'الكل';
                                      _selectedFather = 'الكل';
                                    });
                                  },
                                  child: Text('إظهار كل الأقوال',
                                      style: AppTypography.ui(
                                          fontWeight: FontWeight.bold,
                                          color: p.gold)),
                                ),
                              ],
                            ),
                          ),
                        ),
                      )
                    else
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 40),
                        sliver: SliverList.separated(
                          itemCount: filtered.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 12),
                          itemBuilder: (_, idx) => _buildSayingCard(
                            p: p,
                            s: filtered[idx],
                            fontScale: fontScale,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildBustanHeroCard(AppPalette p) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: const Color(0xFFEAC774).withValues(alpha: 0.52),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF050A18)
                .withValues(alpha: p.isDark ? 0.45 : 0.16),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(21),
        child: Stack(
          children: [
            const Positioned.fill(
              child: SafeAssetImage(
                'assets/images/home_bustan_rohban.jpg',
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
                      const Color(0xFF0A1328).withValues(alpha: 0.90),
                      const Color(0xFF0E1B3A).withValues(alpha: 0.78),
                      const Color(0xFF091124).withValues(alpha: 0.90),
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
                        padding: const EdgeInsets.symmetric(
                            horizontal: 9, vertical: 3),
                        decoration: BoxDecoration(
                          color:
                              const Color(0xFFEAC774).withValues(alpha: 0.20),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: const Color(0xFFEAC774)
                                .withValues(alpha: 0.55),
                          ),
                        ),
                        child: Text(
                          'بستان الرهبان • تراث البرية',
                          style: AppTypography.ui(
                            fontSize: 10.5,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFFF6DF9E),
                          ),
                        ),
                      ),
                      const Spacer(),
                      const CopticCross(size: 16, color: Color(0xFFEAC774)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '«أعطني كلمة منفعة يا أبي»',
                    style: AppTypography.sacred(
                      fontSize: 23,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFFFAF6EE),
                      height: 1.25,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'كنوز بستان الرهبان، آباء البرية والإسقيط، الأمهات القديسات، وآباء الكنيسة المعاصرين — مصنّفة بالكامل وتعمل بدون نت.',
                    style: AppTypography.ui(
                      fontSize: 11.8,
                      color: const Color(0xFFD5E0F5),
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ElevatedButton.icon(
                        onPressed: () => _openWordOfBenefitSheet(),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFEAC774),
                          foregroundColor: const Color(0xFF0A1224),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 9),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: const Icon(Icons.auto_awesome_rounded, size: 17),
                        label: Text(
                          'اسحب كلمة منفعة اليوم',
                          style: AppTypography.ui(
                            fontSize: 12.2,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      OutlinedButton.icon(
                        onPressed: _openFathersDirectorySheet,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFFFAF6EE),
                          side: BorderSide(
                            color: const Color(0xFFEAC774)
                                .withValues(alpha: 0.60),
                          ),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 9),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: const Icon(Icons.groups_rounded,
                            size: 16, color: Color(0xFFEAC774)),
                        label: Text(
                          'دليل القديسين (${toArabicDigits('${_fatherCounts.length}')})',
                          style: AppTypography.ui(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSayingCard({
    required AppPalette p,
    required Map<String, dynamic> s,
    required double fontScale,
  }) {
    final isFav = _favoriteKeys.contains(_sayingKey(s));
    final collection = '${s['collection'] ?? 'بستان الرهبان'}';
    final source = '${s['source'] ?? ''}';

    return Container(
      decoration: BoxDecoration(
        color: p.surfaceElevated,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(
          color: isFav ? p.gold : p.border,
          width: isFav ? 1.3 : 1,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Container(
          decoration: BoxDecoration(
            border: Border(
              right: BorderSide(color: p.gold, width: 4),
            ),
          ),
          padding: const EdgeInsets.fromLTRB(15, 14, 15, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: CopticCross(size: 13, color: p.gold),
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${s['father']}',
                          style: AppTypography.ui(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: p.gold,
                          ),
                        ),
                        if (source.isNotEmpty)
                          Text(
                            source,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.ui(
                              fontSize: 10.5,
                              color: p.inkMuted,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  _metaTag(p: p, label: '${s['topic']}', highlighted: true),
                ],
              ),
              const SizedBox(height: 11),
              SelectableText(
                '«${s['text']}»',
                style: AppTypography.sacred(
                  fontSize: 20 * fontScale,
                  height: 1.78,
                  color: p.ink,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  _metaTag(p: p, label: collection),
                  const Spacer(),
                  IconButton(
                    tooltip: isFav ? 'إزالة من المفضلة' : 'حفظ في مفضلتي',
                    visualDensity: VisualDensity.compact,
                    icon: Icon(
                      isFav
                          ? Icons.favorite_rounded
                          : Icons.favorite_border_rounded,
                      size: 19,
                      color: isFav ? p.crimson : p.inkMuted,
                    ),
                    onPressed: () => _toggleFavorite(s),
                  ),
                  IconButton(
                    tooltip: 'وضع التأمل المكبّر',
                    visualDensity: VisualDensity.compact,
                    icon: Icon(Icons.open_in_full_rounded,
                        size: 17, color: p.inkMuted),
                    onPressed: () => _openWordOfBenefitSheet(initialSaying: s),
                  ),
                  IconButton(
                    tooltip: 'نسخ القول',
                    visualDensity: VisualDensity.compact,
                    icon: Icon(Icons.copy_rounded, size: 18, color: p.inkMuted),
                    onPressed: () {
                      Clipboard.setData(ClipboardData(
                        text: '«${s['text']}»\n— ${s['father']}',
                      ));
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('تم نسخ القول ✓',
                              style: AppTypography.ui()),
                        ),
                      );
                    },
                  ),
                  IconButton(
                    tooltip: 'مشاركة كبطاقة بركة',
                    visualDensity: VisualDensity.compact,
                    icon: Icon(Icons.ios_share_rounded,
                        size: 18, color: p.gold),
                    onPressed: () {
                      ShareVerseDialog.show(
                        context,
                        headerBadge: 'بستان الرهبان • ${s['topic']}',
                        verseText: '${s['text']}',
                        reference: '${s['father']}',
                      );
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _metaTag({
    required AppPalette p,
    required String label,
    bool highlighted = false,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: highlighted ? p.goldSoft : p.surfaceSubtle,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: highlighted ? p.goldBorder : p.border),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppTypography.ui(
          fontSize: 10,
          fontWeight: FontWeight.bold,
          color: highlighted ? p.gold : p.inkSecondary,
        ),
      ),
    );
  }
}
