import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/services/coptic_calendar_service.dart';
import '../../core/services/offline_audio_cache_service.dart';
import '../../core/theme/app_palette.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/coptic_cross.dart';
import '../../core/widgets/luxe_widgets.dart';
import '../../core/widgets/sapphire_home_widgets.dart';
import '../../models/hymn_model.dart';
import '../../providers/audio_provider.dart';
import '../liturgies/learn_response_view.dart';
import '../search/global_search_view.dart';
import 'hymn_detail_view.dart';
import 'widgets/full_audio_player_sheet.dart';

/// Sacred Coptic Hymns Treasury («خزانة الألحان القبطية»):
/// - Illuminated Seasonal Hero matching today's Coptic liturgical season & color
/// - 1-tap «شغّل ألحان موسم اليوم» & direct gateway to «اتعلّم المرد معايا»
/// - Filter by liturgical season, Favorites ♥, Offline cached ⬇, or Cantor (المرتل)
/// - Direct «تدرّب» button on trilingual hymns to jump right into sentence training!
class HymnsLibraryView extends StatefulWidget {
  const HymnsLibraryView({super.key});

  @override
  State<HymnsLibraryView> createState() => _HymnsLibraryViewState();
}

class _HymnsLibraryViewState extends State<HymnsLibraryView> {
  final OfflineAudioCacheService _audioCache = OfflineAudioCacheService();
  final TextEditingController _searchCtrl = TextEditingController();
  List<Hymn> _allHymns = [];
  String _selectedCategory = 'all';
  String _selectedCantor = 'الكل';
  String _searchQuery = '';
  bool _isLoading = true;

  static const List<({String id, String name, IconData icon})> _categories = [
    (id: 'all', name: 'جميع الألحان', icon: Icons.auto_awesome_rounded),
    (id: 'favorites', name: 'مفضلتي الصوتية', icon: Icons.favorite_rounded),
    (id: 'offline', name: 'بدون نت', icon: Icons.offline_pin_rounded),
    (id: 'liturgical', name: 'القداس ورفع البخور', icon: Icons.church_rounded),
    (id: 'resurrection', name: 'القيامة والخماسين', icon: Icons.wb_sunny_rounded),
    (id: 'holy_week', name: 'أسبوع الآلام', icon: Icons.nights_stay_rounded),
    (id: 'kiahk_nativity', name: 'كيهك والميلاد والغطاس', icon: Icons.star_rounded),
    (id: 'great_lent', name: 'الصوم الكبير ويونان', icon: Icons.spa_rounded),
    (id: 'praise', name: 'التسبحة والأبصلمودية', icon: Icons.music_note_rounded),
    (id: 'feasts', name: 'الأعياد والمناسبات', icon: Icons.celebration_rounded),
  ];

  @override
  void initState() {
    super.initState();
    _audioCache.ensureInitialized().then((_) {
      if (mounted) setState(() {});
    });
    _audioCache.favoritesNotifier.addListener(_onAudioCacheChanged);
    _audioCache.cachedIdsNotifier.addListener(_onAudioCacheChanged);
    _loadHymns();
  }

  void _onAudioCacheChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _audioCache.favoritesNotifier.removeListener(_onAudioCacheChanged);
    _audioCache.cachedIdsNotifier.removeListener(_onAudioCacheChanged);
    super.dispose();
  }

  Future<void> _loadHymns() async {
    try {
      final raw = await rootBundle.loadString('assets/data/hymns.json');
      final list = jsonDecode(raw) as List;
      _allHymns = list.map((item) => Hymn.fromJson(item)).toList();
    } catch (_) {
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  String _seasonalCategoryId(String seasonName) {
    if (seasonName.contains('كيهك') ||
        seasonName.contains('الميلاد') ||
        seasonName.contains('الغطاس')) {
      return 'kiahk_nativity';
    }
    if (seasonName.contains('الآلام') || seasonName.contains('البصخة')) {
      return 'holy_week';
    }
    if (seasonName.contains('القيامة') ||
        seasonName.contains('الخماسين') ||
        seasonName.contains('العنصرة')) {
      return 'resurrection';
    }
    if (seasonName.contains('الكبير') || seasonName.contains('نينوى')) {
      return 'great_lent';
    }
    if (seasonName.contains('الرسل') ||
        seasonName.contains('النيروز') ||
        seasonName.contains('الصليب') ||
        seasonName.contains('عيد')) {
      return 'feasts';
    }
    return 'liturgical';
  }

  ({String tone, Color color}) _seasonToneInfo(String categoryId) {
    switch (categoryId) {
      case 'resurrection':
      case 'feasts':
        return (tone: 'نغمة فرايحي', color: const Color(0xFFEAC774));
      case 'holy_week':
        return (tone: 'نغمة حزايني', color: const Color(0xFFD65A5A));
      case 'great_lent':
        return (tone: 'نغمة صيامي', color: const Color(0xFFA78BFA));
      case 'kiahk_nativity':
        return (tone: 'نغمة كيهكي / فرايحي', color: const Color(0xFF60A5FA));
      default:
        return (tone: 'نغمة سنوي', color: const Color(0xFFEAC774));
    }
  }

  bool _isTrainableTrilingual(Hymn h) {
    if (h.verses.isEmpty || !h.audioUrl.trim().startsWith('http')) return false;
    for (final v in h.verses) {
      if (v.coptic.trim().length <= 2 ||
          v.arabized.trim().length <= 2 ||
          v.arabic.trim().length <= 2) {
        return false;
      }
    }
    return true;
  }

  Map<String, int> get _cantorCounts {
    final map = <String, int>{};
    for (final h in _allHymns) {
      final c = h.cantor.trim();
      if (c.isNotEmpty) map[c] = (map[c] ?? 0) + 1;
    }
    return map;
  }

  int _countForCategory(String catId) {
    if (catId == 'all') return _allHymns.length;
    if (catId == 'favorites') {
      return _allHymns.where((h) => _audioCache.isFavorite(h.id)).length;
    }
    if (catId == 'offline') {
      return _allHymns.where((h) => _audioCache.isCached(h.id)).length;
    }
    return _allHymns.where((h) => h.categoryId == catId).length;
  }

  List<Hymn> get _filteredHymns {
    final q = _searchQuery.toLowerCase();
    return _allHymns.where((h) {
      final bool matchCat;
      if (_selectedCategory == 'all') {
        matchCat = true;
      } else if (_selectedCategory == 'favorites') {
        matchCat = _audioCache.isFavorite(h.id);
      } else if (_selectedCategory == 'offline') {
        matchCat = _audioCache.isCached(h.id);
      } else {
        matchCat = h.categoryId == _selectedCategory;
      }
      final matchCantor =
          _selectedCantor == 'الكل' || h.cantor.trim() == _selectedCantor;
      final matchSearch = q.isEmpty ||
          h.title.toLowerCase().contains(q) ||
          h.cantor.toLowerCase().contains(q) ||
          h.categoryName.toLowerCase().contains(q);
      return matchCat && matchCantor && matchSearch;
    }).toList();
  }

  void _openCantorFilterSheet() {
    HapticFeedback.selectionClick();
    final p = context.palette;
    final entries = _cantorCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        height: MediaQuery.of(ctx).size.height * 0.65,
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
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
                Icon(Icons.mic_rounded, color: p.gold, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'تصفية حسب المرتل أو الخورس',
                    style: AppTypography.sacred(
                      fontSize: 21,
                      fontWeight: FontWeight.bold,
                      color: p.ink,
                    ),
                  ),
                ),
                if (_selectedCantor != 'الكل')
                  TextButton(
                    onPressed: () {
                      setState(() => _selectedCantor = 'الكل');
                      Navigator.pop(ctx);
                    },
                    child: Text('الكل',
                        style: AppTypography.ui(
                            fontWeight: FontWeight.bold, color: p.gold)),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Expanded(
              child: ListView.separated(
                itemCount: entries.length,
                separatorBuilder: (_, _) => const SizedBox(height: 6),
                itemBuilder: (_, idx) {
                  final e = entries[idx];
                  final sel = _selectedCantor == e.key;
                  return ListTile(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: BorderSide(color: sel ? p.gold : p.border),
                    ),
                    tileColor: sel ? p.goldSoft : p.surfaceElevated,
                    leading: Icon(Icons.record_voice_over_rounded,
                        color: p.gold, size: 20),
                    title: Text(
                      e.key,
                      style: AppTypography.ui(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: p.ink,
                      ),
                    ),
                    trailing: Text(
                      '${toArabicDigits('${e.value}')} لحن',
                      style: AppTypography.ui(
                        fontSize: 11.5,
                        fontWeight: FontWeight.bold,
                        color: p.gold,
                      ),
                    ),
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() => _selectedCantor = sel ? 'الكل' : e.key);
                      Navigator.pop(ctx);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openCategoryFilterSheet(AppPalette p) {
    HapticFeedback.selectionClick();
    showModalBottomSheet(
      context: context,
      backgroundColor: p.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 26),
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
            const SizedBox(height: 14),
            Row(
              children: [
                Icon(Icons.music_note_rounded, color: p.gold, size: 20),
                const SizedBox(width: 8),
                Text(
                  'اختار موسم أو تصنيف الألحان',
                  style: AppTypography.sacred(
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                    color: p.ink,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _categories.map((cat) {
                final sel = _selectedCategory == cat.id;
                final cnt = _countForCategory(cat.id);
                return ChoiceChip(
                  showCheckmark: false,
                  selected: sel,
                  selectedColor: p.gold,
                  backgroundColor: p.surfaceElevated,
                  side: BorderSide(color: sel ? p.gold : p.border),
                  avatar: Icon(
                    cat.icon,
                    size: 15,
                    color: sel ? const Color(0xFF0A1224) : p.gold,
                  ),
                  label: Text(
                    '${cat.name} (${toArabicDigits('$cnt')})',
                    style: AppTypography.ui(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: sel ? const Color(0xFF0A1224) : p.ink,
                    ),
                  ),
                  onSelected: (_) {
                    HapticFeedback.selectionClick();
                    setState(() => _selectedCategory = cat.id);
                    Navigator.pop(ctx);
                  },
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    if (_isLoading) {
      return Scaffold(
        backgroundColor: p.canvas,
        body: Center(child: CircularProgressIndicator(color: p.gold)),
      );
    }

    final todayLiturgical = CopticCalendarService.todayLiturgical();
    final seasonCatId = _seasonalCategoryId(todayLiturgical.seasonName);
    final seasonTone = _seasonToneInfo(seasonCatId);
    final seasonalHymns = _allHymns
        .where((h) => h.categoryId == seasonCatId)
        .take(10)
        .toList();

    final audioProv = context.watch<AudioProvider>();
    final nowPlaying = audioProv.currentHymn;
    final filtered = _filteredHymns;

    return Scaffold(
      backgroundColor: p.canvas,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            // 1. Top Editorial Header
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 10, 18, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'خزانة الألحان القبطية',
                            style: AppTypography.sacred(
                              fontSize: 26,
                              fontWeight: FontWeight.w700,
                              color: p.ink,
                              height: 1.15,
                            ),
                          ),
                          Text(
                            '${toArabicDigits('${_allHymns.length}')} لحناً بالنص الثلاثي (قبطي • معرّب • عربي) والتسجيل الصوتي',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.ui(
                              fontSize: 11.2,
                              color: p.inkMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    LuxeCircleButton(
                      icon: Icons.mic_rounded,
                      onTap: _openCantorFilterSheet,
                    ),
                    const SizedBox(width: 6),
                    LuxeCircleButton(
                      icon: Icons.search_rounded,
                      onTap: () => Navigator.push(
                        context,
                        luxeRoute(const GlobalSearchView()),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // 2. Illuminated Seasonal Sanctuary Hero Card
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                child: _buildHymnsHeroCard(
                  p: p,
                  seasonName: todayLiturgical.seasonName,
                  seasonTone: seasonTone,
                  seasonalHymns: seasonalHymns,
                  audioProv: audioProv,
                ),
              ),
            ),

            // 3. Active Now Playing Strip
            if (nowPlaying != null)
              SliverToBoxAdapter(
                child: _buildNowPlayingStrip(p, nowPlaying, audioProv, filtered),
              ),

            // 4. Search Bar + Active Cantor Chip
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 2, 16, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextField(
                      controller: _searchCtrl,
                      onChanged: (val) =>
                          setState(() => _searchQuery = val.trim()),
                      style: AppTypography.ui(color: p.ink, fontSize: 13.5),
                      decoration: InputDecoration(
                        prefixIcon:
                            Icon(Icons.search_rounded, color: p.gold),
                        suffixIcon: _searchQuery.isNotEmpty
                            ? IconButton(
                                icon: Icon(Icons.close_rounded,
                                    size: 18, color: p.inkMuted),
                                onPressed: () {
                                  _searchCtrl.clear();
                                  setState(() => _searchQuery = '');
                                },
                              )
                            : null,
                        hintText:
                            'ابحث في ${toArabicDigits('${_allHymns.length}')} لحناً باسم اللحن أو المرتل...',
                        hintStyle: AppTypography.ui(
                            color: p.inkSubtle, fontSize: 12.2),
                        filled: true,
                        fillColor: p.surfaceElevated,
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 10),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide(color: p.border),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide(color: p.border),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide(color: p.gold, width: 1.2),
                        ),
                      ),
                    ),
                    if (_selectedCantor != 'الكل') ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: p.goldSoft,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: p.goldBorder),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.mic_rounded, size: 15, color: p.gold),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                'المرتل: $_selectedCantor (${toArabicDigits('${filtered.length}')})',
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
                              onTap: () =>
                                  setState(() => _selectedCantor = 'الكل'),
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

            // 5. Clean Compact Filter Row (Single Season Picker Sheet + Favorites + Offline — ZERO 10-chip ribbon!)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    Expanded(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(13),
                        onTap: () => _openCategoryFilterSheet(p),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                          decoration: BoxDecoration(
                            color: p.surfaceElevated,
                            borderRadius: BorderRadius.circular(13),
                            border: Border.all(
                              color: _selectedCategory != 'all' &&
                                      _selectedCategory != 'favorites' &&
                                      _selectedCategory != 'offline'
                                  ? p.gold
                                  : p.border,
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.filter_list_rounded, size: 17, color: p.gold),
                              const SizedBox(width: 7),
                              Expanded(
                                child: Text(
                                  'الموسم: ${_categories.firstWhere((c) => c.id == _selectedCategory, orElse: () => _categories.first).name}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTypography.ui(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: p.ink,
                                  ),
                                ),
                              ),
                              Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: p.gold),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 7),
                    ChoiceChip(
                      showCheckmark: false,
                      selected: _selectedCategory == 'favorites',
                      selectedColor: p.gold,
                      backgroundColor: p.surfaceElevated,
                      side: BorderSide(
                          color: _selectedCategory == 'favorites' ? p.gold : p.border),
                      label: Text(
                        '♥',
                        style: AppTypography.ui(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: _selectedCategory == 'favorites'
                              ? const Color(0xFF0A1224)
                              : p.crimson,
                        ),
                      ),
                      onSelected: (_) {
                        HapticFeedback.selectionClick();
                        setState(() => _selectedCategory =
                            _selectedCategory == 'favorites' ? 'all' : 'favorites');
                      },
                    ),
                    const SizedBox(width: 6),
                    ChoiceChip(
                      showCheckmark: false,
                      selected: _selectedCategory == 'offline',
                      selectedColor: p.gold,
                      backgroundColor: p.surfaceElevated,
                      side: BorderSide(
                          color: _selectedCategory == 'offline' ? p.gold : p.border),
                      label: Text(
                        'بدون نت',
                        style: AppTypography.ui(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: _selectedCategory == 'offline'
                              ? const Color(0xFF0A1224)
                              : p.ink,
                        ),
                      ),
                      onSelected: (_) {
                        HapticFeedback.selectionClick();
                        setState(() => _selectedCategory =
                            _selectedCategory == 'offline' ? 'all' : 'offline');
                      },
                    ),
                  ],
                ),
              ),
            ),

            const SliverToBoxAdapter(child: SizedBox(height: 10)),

            // 6. Seasonal Ribbon (when viewing All with no search)
            if (_selectedCategory == 'all' &&
                _searchQuery.isEmpty &&
                _selectedCantor == 'الكل' &&
                seasonalHymns.isNotEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  child: _buildSeasonalRibbon(
                    p,
                    todayLiturgical.seasonName,
                    seasonCatId,
                    seasonalHymns,
                  ),
                ),
              ),

            // 7. Sequential "Play All" Bar for Favorites / Offline
            if ((_selectedCategory == 'favorites' ||
                    _selectedCategory == 'offline') &&
                filtered.isNotEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                  child: Row(
                    children: [
                      Icon(
                        _selectedCategory == 'favorites'
                            ? Icons.favorite_rounded
                            : Icons.offline_pin_rounded,
                        size: 16,
                        color: p.gold,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          _selectedCategory == 'favorites'
                              ? 'قائمة مفضلتي (${toArabicDigits('${filtered.length}')} لحن)'
                              : 'المحفوظة بدون نت (${toArabicDigits('${filtered.length}')} لحن)',
                          style: AppTypography.ui(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: p.ink,
                          ),
                        ),
                      ),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: p.gold,
                          foregroundColor: const Color(0xFF0A1224),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 6),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(11),
                          ),
                        ),
                        onPressed: () {
                          HapticFeedback.mediumImpact();
                          audioProv.play(filtered.first, playlist: filtered);
                        },
                        icon: const Icon(Icons.playlist_play_rounded, size: 18),
                        label: Text(
                          'تشغيل الكل',
                          style: AppTypography.ui(
                              fontSize: 11.5, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

            // 8. Filtered Hymns List
            if (filtered.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 28),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          _selectedCategory == 'favorites'
                              ? Icons.favorite_border_rounded
                              : (_selectedCategory == 'offline'
                                  ? Icons.download_for_offline_outlined
                                  : Icons.music_off_rounded),
                          size: 40,
                          color: p.inkSubtle,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _selectedCategory == 'favorites'
                              ? 'مفضلتي الصوتية لسه فاضية — اضغط علامة القلب ♥ على أي لحن لإضافته هنا.'
                              : (_selectedCategory == 'offline'
                                  ? 'مفيش ألحان محفوظة بدون نت بعد — افتح مشغل الصوت واضغط «حفظ بدون نت».'
                                  : 'لا توجد ألحان مطابقة للبحث'),
                          textAlign: TextAlign.center,
                          style: AppTypography.ui(
                              color: p.inkMuted, fontSize: 12.5),
                        ),
                      ],
                    ),
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 118),
                sliver: SliverList.builder(
                  itemCount: filtered.length,
                  itemBuilder: (_, index) =>
                      _buildHymnRow(p, filtered[index], audioProv, filtered),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildHymnsHeroCard({
    required AppPalette p,
    required String seasonName,
    required ({String tone, Color color}) seasonTone,
    required List<Hymn> seasonalHymns,
    required AudioProvider audioProv,
  }) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: seasonTone.color.withValues(alpha: 0.55),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF050A18)
                .withValues(alpha: p.isDark ? 0.45 : 0.16),
            blurRadius: 18,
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
                'assets/images/hymns_cover.jpg',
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
                      const Color(0xFF101D3D).withValues(alpha: 0.80),
                      const Color(0xFF091124).withValues(alpha: 0.92),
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
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 9, vertical: 3),
                        decoration: BoxDecoration(
                          color: seasonTone.color.withValues(alpha: 0.22),
                          borderRadius: BorderRadius.circular(9),
                          border: Border.all(
                              color: seasonTone.color.withValues(alpha: 0.60)),
                        ),
                        child: Text(
                          '$seasonName • ${seasonTone.tone}',
                          style: AppTypography.ui(
                            fontSize: 10.5,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFFFAF6EE),
                          ),
                        ),
                      ),
                      const Spacer(),
                      CopticCross(size: 15, color: seasonTone.color),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '«سبّحوه بصنوج التصويت — سبّحوه بصنوج التهليل»',
                    style: AppTypography.sacred(
                      fontSize: 19.5,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFFFAF6EE),
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 11),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      if (seasonalHymns.isNotEmpty)
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFEAC774),
                            foregroundColor: const Color(0xFF0A1224),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 13, vertical: 9),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed: () {
                            HapticFeedback.mediumImpact();
                            audioProv.play(seasonalHymns.first,
                                playlist: seasonalHymns);
                          },
                          icon: const Icon(Icons.play_arrow_rounded, size: 19),
                          label: Text(
                            'شغّل ألحان الموسم',
                            style: AppTypography.ui(
                                fontSize: 12, fontWeight: FontWeight.bold),
                          ),
                        ),
                      OutlinedButton.icon(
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
                        onPressed: () => Navigator.push(
                          context,
                          luxeRoute(const LearnResponseView()),
                        ),
                        icon: const Icon(Icons.school_rounded,
                            size: 16, color: Color(0xFFEAC774)),
                        label: Text(
                          'اتعلّم المرد معايا',
                          style: AppTypography.ui(
                              fontSize: 12, fontWeight: FontWeight.bold),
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

  Widget _buildNowPlayingStrip(
    AppPalette p,
    Hymn nowPlaying,
    AudioProvider audioProv,
    List<Hymn> filtered,
  ) {
    return PressScale(
      scale: 0.985,
      onTap: () {
        if (nowPlaying.isSermon) {
          showModalBottomSheet(
            context: context,
            isScrollControlled: true,
            backgroundColor: Colors.transparent,
            builder: (_) => FullAudioPlayerSheet(hymn: nowPlaying),
          );
          return;
        }
        Navigator.push(
          context,
          luxeRoute(HymnDetailView(hymn: nowPlaying, playlist: filtered)),
        );
      },
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
        padding: const EdgeInsets.all(11),
        decoration: BoxDecoration(
          color: p.goldSoft,
          borderRadius: BorderRadius.circular(17),
          border: Border.all(color: p.gold, width: 1.2),
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(11),
              child: const SizedBox(
                width: 48,
                height: 48,
                child: SafeAssetImage('assets/images/hymn_album_art.jpg'),
              ),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    audioProv.isLoading
                        ? 'جارٍ تحميل الصوت...'
                        : (audioProv.isPlaying
                            ? 'قيد التشغيل الآن ♫'
                            : 'متوقف مؤقتاً'),
                    style: AppTypography.ui(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: p.gold,
                    ),
                  ),
                  Text(
                    nowPlaying.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.ui(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: p.ink,
                    ),
                  ),
                  Text(
                    audioProv.activeCantor,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.ui(fontSize: 11, color: p.inkMuted),
                  ),
                ],
              ),
            ),
            GestureDetector(
              onTap: () {
                HapticFeedback.mediumImpact();
                if (audioProv.isPlaying) {
                  audioProv.pause();
                } else {
                  audioProv.resume();
                }
              },
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: p.gold,
                ),
                child: audioProv.isLoading
                    ? const Padding(
                        padding: EdgeInsets.all(10),
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Color(0xFF0A1224),
                        ),
                      )
                    : Icon(
                        audioProv.isPlaying
                            ? Icons.pause_rounded
                            : Icons.play_arrow_rounded,
                        color: const Color(0xFF0A1224),
                        size: 23,
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSeasonalRibbon(
    AppPalette p,
    String seasonName,
    String seasonCatId,
    List<Hymn> seasonalHymns,
  ) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: p.surfaceElevated,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: p.goldBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.auto_awesome_rounded, color: p.gold, size: 17),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'مختارات موسم اليوم — $seasonName',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.ui(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: p.ink,
                  ),
                ),
              ),
              GestureDetector(
                onTap: () => setState(() => _selectedCategory = seasonCatId),
                child: Text(
                  'عرض الكل ←',
                  style: AppTypography.ui(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: p.gold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 82,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: seasonalHymns.length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (context, idx) {
                final h = seasonalHymns[idx];
                return GestureDetector(
                  onTap: () => Navigator.push(
                    context,
                    luxeRoute(HymnDetailView(hymn: h, playlist: seasonalHymns)),
                  ),
                  child: Container(
                    width: 178,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: p.surfaceSubtle,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: p.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          h.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.ui(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: p.ink,
                            height: 1.25,
                          ),
                        ),
                        Row(
                          children: [
                            Icon(
                              h.exactYoutube
                                  ? Icons.play_circle_filled_rounded
                                  : Icons.audiotrack_rounded,
                              size: 13,
                              color: h.exactYoutube ? p.crimson : p.gold,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                h.cantor,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.ui(
                                  fontSize: 10,
                                  color: p.inkMuted,
                                ),
                              ),
                            ),
                          ],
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
    );
  }

  Widget _buildHymnRow(
    AppPalette p,
    Hymn hymn,
    AudioProvider audioProv,
    List<Hymn> playlist,
  ) {
    final isCurrent = audioProv.currentHymn?.id == hymn.id;
    final isCurrentPlaying = isCurrent && audioProv.isPlaying;
    final isCurrentLoading = isCurrent && audioProv.isLoading;
    final isFav = _audioCache.isFavorite(hymn.id);
    final isOffline = _audioCache.isCached(hymn.id);
    final trainable = _isTrainableTrilingual(hymn);

    return Container(
      margin: const EdgeInsets.only(bottom: 9),
      decoration: BoxDecoration(
        color: isCurrent ? p.goldSoft : p.surfaceElevated,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isCurrent ? p.gold : p.border,
          width: isCurrent ? 1.4 : 1,
        ),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: ListTile(
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          leading: GestureDetector(
            onTap: () async {
              HapticFeedback.lightImpact();
              if (isCurrentPlaying) {
                audioProv.pause();
              } else {
                final ok = await audioProv.play(hymn, playlist: playlist);
                if (!ok && mounted) {
                  Navigator.push(
                    context,
                    luxeRoute(HymnDetailView(hymn: hymn, playlist: playlist)),
                  );
                }
              }
            },
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: isCurrent ? p.gold : p.goldSoft,
                borderRadius: BorderRadius.circular(13),
                border: Border.all(color: p.goldBorder),
              ),
              child: isCurrentLoading
                  ? const Padding(
                      padding: EdgeInsets.all(11),
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Color(0xFF0A1224),
                      ),
                    )
                  : Icon(
                      isCurrentPlaying
                          ? Icons.pause_rounded
                          : Icons.play_arrow_rounded,
                      color: isCurrent ? const Color(0xFF0A1224) : p.gold,
                      size: 24,
                    ),
            ),
          ),
          title: Text(
            hymn.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.ui(
              fontSize: 13.8,
              fontWeight: FontWeight.w700,
              color: p.ink,
            ),
          ),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 3),
            child: Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                  decoration: BoxDecoration(
                    color: hymn.exactYoutube ? p.crimsonSoft : p.goldSoft,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    hymn.exactYoutube ? 'فيديو + صوت' : 'ثلاثي + صوت',
                    style: AppTypography.ui(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w700,
                      color: hymn.exactYoutube ? p.crimson : p.gold,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    '${hymn.cantor} • ${hymn.categoryName}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.ui(
                      fontSize: 11,
                      color: p.inkMuted,
                    ),
                  ),
                ),
              ],
            ),
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (trainable)
                Padding(
                  padding: const EdgeInsets.only(left: 4),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () {
                      HapticFeedback.selectionClick();
                      Navigator.push(
                        context,
                        luxeRoute(LearnResponseView(initialHymnId: hymn.id)),
                      );
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 7, vertical: 4),
                      decoration: BoxDecoration(
                        color: p.goldSoft,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: p.goldBorder),
                      ),
                      child: Text(
                        'تدرّب',
                        style: AppTypography.ui(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: p.gold,
                        ),
                      ),
                    ),
                  ),
                ),
              if (isOffline)
                Padding(
                  padding: const EdgeInsets.only(left: 4),
                  child: Icon(
                    Icons.offline_pin_rounded,
                    size: 17,
                    color: p.sage,
                  ),
                ),
              IconButton(
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                padding: EdgeInsets.zero,
                tooltip: isFav ? 'إزالة من مفضلتي' : 'إضافة لمفضلتي',
                icon: Icon(
                  isFav
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                  size: 19,
                  color: isFav ? p.crimson : p.inkSubtle,
                ),
                onPressed: () {
                  HapticFeedback.selectionClick();
                  _audioCache.toggleFavorite(hymn.id);
                },
              ),
            ],
          ),
          onTap: () {
            Navigator.push(
              context,
              luxeRoute(HymnDetailView(hymn: hymn, playlist: playlist)),
            );
          },
        ),
      ),
    );
  }
}
