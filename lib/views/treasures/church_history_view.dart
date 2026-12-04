import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/theme/app_palette.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/blessing_poster_studio_sheet.dart';
import '../../core/widgets/coptic_cross.dart';
import '../../core/widgets/luxe_widgets.dart';
import '../../core/widgets/sapphire_home_widgets.dart';
import '../../providers/theme_provider.dart';
import 'church_time_travel_view.dart';

/// Comprehensive Organized Coptic Orthodox Church History Encyclopedia
/// («موسوعة تاريخ الكنيسة القبطية الأرثوذكسية — ٢٠ قرناً من الإيمان»):
/// - 4 Organized Sections:
///   1. Interactive Timeline across 6 Historical Eras & 38 Deep Stations
///   2. Ecumenical & Historic Councils Comparative Reference (Nicaea, Constantinople, Ephesus, Chalcedon)
///   3. 16 Landmark Popes of the See of St. Mark (#1 St. Mark -> #118 Pope Tawadros II)
///   4. 10 Historic Coptic Monasteries Directory
/// - Instant Arabic-normalized search, Deep Reader Modal with Key Figures/Facts/Quotes,
///   Persistent local reading progress («قرأت X من ٣٨ محطة»), & direct link to Church Time Travel!
class ChurchHistoryView extends StatefulWidget {
  const ChurchHistoryView({super.key});

  @override
  State<ChurchHistoryView> createState() => _ChurchHistoryViewState();
}

class _ChurchHistoryViewState extends State<ChurchHistoryView> {
  static const String _readPrefKey = 'church_history_read_stations_v1';

  final TextEditingController _searchCtrl = TextEditingController();
  bool _loading = true;
  int _activeTab = 0; // 0: Timeline, 1: Councils, 2: Popes, 3: Monasteries
  String _selectedEraId = 'all';
  String _query = '';

  List<Map<String, dynamic>> _eras = [];
  List<Map<String, dynamic>> _stations = [];
  List<Map<String, dynamic>> _councils = [];
  List<Map<String, dynamic>> _popes = [];
  List<Map<String, dynamic>> _monasteries = [];
  Set<String> _readStationIds = {};

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  static String _norm(String s) => s
      .replaceAll(RegExp(r'[\u064B-\u065F\u0670]'), '')
      .replaceAll('أ', 'ا')
      .replaceAll('إ', 'ا')
      .replaceAll('آ', 'ا')
      .replaceAll('ة', 'ه')
      .replaceAll('ى', 'ي')
      .toLowerCase()
      .trim();

  Future<void> _loadData() async {
    try {
      final raw = await rootBundle
          .loadString('assets/data/church_history_encyclopedia.json');
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final prefs = await SharedPreferences.getInstance();
      final readList = prefs.getStringList(_readPrefKey) ?? const <String>[];

      if (mounted) {
        setState(() {
          _eras = (decoded['eras'] as List)
              .map((e) => Map<String, dynamic>.from(e as Map))
              .toList();
          _stations = (decoded['stations'] as List)
              .map((e) => Map<String, dynamic>.from(e as Map))
              .toList();
          _councils = (decoded['councils'] as List)
              .map((e) => Map<String, dynamic>.from(e as Map))
              .toList();
          _popes = (decoded['landmarkPopes'] as List)
              .map((e) => Map<String, dynamic>.from(e as Map))
              .toList();
          _monasteries = (decoded['monasteries'] as List)
              .map((e) => Map<String, dynamic>.from(e as Map))
              .toList();
          _readStationIds = readList.toSet();
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _toggleStationRead(String id) async {
    HapticFeedback.selectionClick();
    final updated = Set<String>.from(_readStationIds);
    if (updated.contains(id)) {
      updated.remove(id);
    } else {
      updated.add(id);
    }
    setState(() => _readStationIds = updated);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_readPrefKey, updated.toList());
    } catch (_) {}
  }

  List<Map<String, dynamic>> get _filteredStations {
    final nq = _norm(_query);
    return _stations.where((s) {
      if (_selectedEraId != 'all' && '${s['eraId']}' != _selectedEraId) {
        return false;
      }
      if (nq.isEmpty) return true;
      final figs = ((s['keyFigures'] as List?) ?? []).join(' ');
      final facts = ((s['keyFacts'] as List?) ?? []).join(' ');
      return _norm('${s['title']}').contains(nq) ||
          _norm('${s['subtitle']}').contains(nq) ||
          _norm('${s['summary']}').contains(nq) ||
          _norm('${s['yearLabel']}').contains(nq) ||
          _norm(figs).contains(nq) ||
          _norm(facts).contains(nq);
    }).toList();
  }

  String _eraTitleForId(String eraId) {
    for (final e in _eras) {
      if (e['id'] == eraId) return '${e['title']}';
    }
    return '';
  }

  void _openStationReaderSheet(
    List<Map<String, dynamic>> visibleList,
    int initialIndex,
  ) {
    HapticFeedback.selectionClick();
    final p = context.palette;
    final fontScale = context.read<ThemeProvider>().fontScale;
    int idx = initialIndex.clamp(0, visibleList.length - 1);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          final st = visibleList[idx];
          final id = '${st['id']}';
          final isRead = _readStationIds.contains(id);
          final figures =
              ((st['keyFigures'] as List?) ?? []).map((e) => '$e').toList();
          final facts =
              ((st['keyFacts'] as List?) ?? []).map((e) => '$e').toList();
          final quote = '${st['legacyQuote'] ?? ''}'.trim();

          return Container(
            height: MediaQuery.of(ctx).size.height * 0.88,
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
            decoration: BoxDecoration(
              color: p.surface,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(28)),
              border: Border(top: BorderSide(color: p.goldBorder, width: 1.4)),
            ),
            child: SafeArea(
              top: false,
              child: Column(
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
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 3),
                        decoration: BoxDecoration(
                          color: p.goldSoft,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: p.goldBorder),
                        ),
                        child: Text(
                          '${st['yearLabel']}',
                          style: AppTypography.ui(
                            fontSize: 11.5,
                            fontWeight: FontWeight.bold,
                            color: p.gold,
                          ),
                        ),
                      ),
                      const SizedBox(width: 7),
                      Expanded(
                        child: Text(
                          '${st['categoryTag'] ?? ''} • ${_eraTitleForId('${st['eraId']}')}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.ui(
                            fontSize: 11,
                            color: p.inkMuted,
                          ),
                        ),
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        icon: Icon(Icons.close_rounded, color: p.inkMuted),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            '${st['title']}',
                            style: AppTypography.sacred(
                              fontSize: 23 * fontScale.clamp(0.9, 1.25),
                              fontWeight: FontWeight.bold,
                              color: p.ink,
                              height: 1.35,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${st['subtitle']}',
                            style: AppTypography.ui(
                              fontSize: 12.8,
                              fontWeight: FontWeight.w600,
                              color: p.gold,
                              height: 1.45,
                            ),
                          ),
                          const SizedBox(height: 14),
                          SelectableText(
                            '${st['summary']}',
                            style: AppTypography.ui(
                              fontSize: 14 * fontScale.clamp(0.9, 1.3),
                              color: p.ink,
                              height: 1.85,
                            ),
                          ),
                          if (figures.isNotEmpty) ...[
                            const SizedBox(height: 16),
                            Text(
                              'أبرز الشخصيات والآباء:',
                              style: AppTypography.ui(
                                fontSize: 12.5,
                                fontWeight: FontWeight.bold,
                                color: p.gold,
                              ),
                            ),
                            const SizedBox(height: 7),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: figures
                                  .map(
                                    (f) => Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 10, vertical: 5),
                                      decoration: BoxDecoration(
                                        color: p.surfaceElevated,
                                        borderRadius: BorderRadius.circular(11),
                                        border: Border.all(color: p.border),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          CopticCross(size: 11, color: p.gold),
                                          const SizedBox(width: 5),
                                          Flexible(
                                            child: Text(
                                              f,
                                              style: AppTypography.ui(
                                                fontSize: 11.5,
                                                fontWeight: FontWeight.w600,
                                                color: p.ink,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  )
                                  .toList(),
                            ),
                          ],
                          if (facts.isNotEmpty) ...[
                            const SizedBox(height: 16),
                            Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: p.surfaceElevated,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: p.goldBorder),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Row(
                                    children: [
                                      Icon(Icons.auto_awesome_rounded,
                                          size: 16, color: p.gold),
                                      const SizedBox(width: 6),
                                      Text(
                                        'حقائق تاريخية هامة',
                                        style: AppTypography.ui(
                                          fontSize: 13,
                                          fontWeight: FontWeight.bold,
                                          color: p.gold,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  for (final fact in facts)
                                    Padding(
                                      padding:
                                          const EdgeInsets.only(bottom: 6),
                                      child: Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Padding(
                                            padding:
                                                const EdgeInsets.only(top: 6),
                                            child: Container(
                                              width: 6,
                                              height: 6,
                                              decoration: BoxDecoration(
                                                shape: BoxShape.circle,
                                                color: p.gold,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Text(
                                              fact,
                                              style: AppTypography.ui(
                                                fontSize: 12.5,
                                                color: p.inkSecondary,
                                                height: 1.55,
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
                          if (quote.isNotEmpty) ...[
                            const SizedBox(height: 14),
                            Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: p.goldSoft,
                                borderRadius: BorderRadius.circular(16),
                                border: Border(
                                  right: BorderSide(color: p.gold, width: 3.5),
                                ),
                              ),
                              child: Text(
                                quote,
                                style: AppTypography.sacred(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: p.ink,
                                  height: 1.6,
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(height: 16),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () async {
                            await _toggleStationRead(id);
                            setSheet(() {});
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: isRead ? p.sage : p.gold,
                            foregroundColor: isRead
                                ? Colors.white
                                : const Color(0xFF0A1224),
                            padding: const EdgeInsets.symmetric(vertical: 11),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(13),
                            ),
                          ),
                          icon: Icon(
                            isRead
                                ? Icons.check_circle_rounded
                                : Icons.check_circle_outline_rounded,
                            size: 18,
                          ),
                          label: Text(
                            isRead ? 'تمت القراءة ✓' : 'علّم «تمت القراءة»',
                            style: AppTypography.ui(
                              fontSize: 12.5,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 7),
                      IconButton.filledTonal(
                        tooltip: 'مشاركة كبطاقة بركة',
                        style: IconButton.styleFrom(
                          backgroundColor: p.goldSoft,
                          foregroundColor: p.gold,
                        ),
                        onPressed: () {
                          Navigator.pop(ctx);
                          BlessingPosterStudioSheet.show(
                            context,
                            title: '${st['title']}',
                            bodyText: quote.isNotEmpty
                                ? quote
                                : '${st['subtitle']}',
                            reference:
                                'تاريخ الكنيسة القبطية — ${st['yearLabel']}',
                          );
                        },
                        icon: const Icon(Icons.ios_share_rounded, size: 19),
                      ),
                      if (idx < visibleList.length - 1) ...[
                        const SizedBox(width: 5),
                        OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: p.ink,
                            side: BorderSide(color: p.goldBorder),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 11),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(13),
                            ),
                          ),
                          onPressed: () {
                            HapticFeedback.selectionClick();
                            setSheet(() => idx++);
                          },
                          child: Text(
                            'التالية ←',
                            style: AppTypography.ui(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final filteredStations = _filteredStations;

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
              'موسوعة تاريخ الكنيسة القبطية',
              style: AppTypography.sacred(
                fontWeight: FontWeight.bold,
                fontSize: 22,
                color: p.ink,
                height: 1.15,
              ),
            ),
            Text(
              '٢٠ قرناً من الإيمان والرهبنة والمجامع • يعمل بدون إنترنت',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.ui(fontSize: 10.8, color: p.inkMuted),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'كنائسنا عبر الزمن (قبل وبعد)',
            icon: Icon(Icons.auto_stories_rounded, color: p.gold),
            onPressed: () => Navigator.push(
              context,
              luxeRoute(const ChurchTimeTravelView()),
            ),
          ),
        ],
      ),
      body: _loading
          ? Center(child: CircularProgressIndicator(color: p.gold))
          : Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 760),
                child: CustomScrollView(
                  slivers: [
                    // 1. Illustrated Heritage Hero Card + Progress Bar
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
                        child: _buildHeroCard(p),
                      ),
                    ),

                    // 2. 4 Clear Organized Encyclopedia Tabs
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                        child: _buildSectionTabs(p),
                      ),
                    ),

                    // 3. Active Section Body
                    if (_activeTab == 0) ...[
                      // Search + 6 Eras Filter Strip
                      SliverToBoxAdapter(
                        child: _buildTimelineControls(p),
                      ),
                      if (filteredStations.isEmpty)
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: Center(
                            child: Text(
                              'لا توجد محطات تاريخية مطابقة للبحث.',
                              style: AppTypography.ui(color: p.inkMuted),
                            ),
                          ),
                        )
                      else
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 40),
                          sliver: SliverList.builder(
                            itemCount: filteredStations.length,
                            itemBuilder: (_, idx) => _buildTimelineStationCard(
                              p: p,
                              station: filteredStations[idx],
                              index: idx,
                              total: filteredStations.length,
                              visibleList: filteredStations,
                            ),
                          ),
                        ),
                    ] else if (_activeTab == 1) ...[
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 40),
                        sliver: SliverList.separated(
                          itemCount: _councils.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 12),
                          itemBuilder: (_, idx) =>
                              _buildCouncilCard(p, _councils[idx]),
                        ),
                      ),
                    ] else if (_activeTab == 2) ...[
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 40),
                        sliver: SliverList.separated(
                          itemCount: _popes.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 10),
                          itemBuilder: (_, idx) =>
                              _buildPopeCard(p, _popes[idx]),
                        ),
                      ),
                    ] else ...[
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 40),
                        sliver: SliverList.separated(
                          itemCount: _monasteries.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 10),
                          itemBuilder: (_, idx) =>
                              _buildMonasteryCard(p, _monasteries[idx]),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildHeroCard(AppPalette p) {
    final total = _stations.length;
    final readCount =
        _readStationIds.where((id) => _stations.any((s) => s['id'] == id)).length;
    final ratio = total > 0 ? (readCount / total).clamp(0.0, 1.0) : 0.0;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: const Color(0xFFEAC774).withValues(alpha: 0.55),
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
                'assets/images/home_church_history.jpg',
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
                      const Color(0xFF101D3D).withValues(alpha: 0.82),
                      const Color(0xFF091124).withValues(alpha: 0.92),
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
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      _heroPill('${toArabicDigits('${_eras.length}')} عصور'),
                      _heroPill('${toArabicDigits('$total')} محطة'),
                      _heroPill('${toArabicDigits('${_councils.length}')} مجامع'),
                      _heroPill('${toArabicDigits('${_popes.length}')} بطريرك'),
                      _heroPill('${toArabicDigits('${_monasteries.length}')} أديرة'),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'من مارمرقس الرسول حتى الكرازة في القارات الخمس',
                    style: AppTypography.sacred(
                      fontSize: 21,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFFFAF6EE),
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'تقدّم قراءتك: ${toArabicDigits('$readCount')} من ${toArabicDigits('$total')} محطة',
                          style: AppTypography.ui(
                            fontSize: 11.2,
                            color: const Color(0xFFF6DF9E),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      Text(
                        '${toArabicDigits('${(ratio * 100).round()}')}٪',
                        style: AppTypography.ui(
                          fontSize: 11,
                          color: const Color(0xFFC5D3EC),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: ratio,
                      minHeight: 6,
                      backgroundColor: Colors.white.withValues(alpha: 0.16),
                      valueColor: const AlwaysStoppedAnimation<Color>(
                        Color(0xFFEAC774),
                      ),
                    ),
                  ),
                  const SizedBox(height: 11),
                  Align(
                    alignment: Alignment.centerRight,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFFFAF6EE),
                        side: BorderSide(
                          color: const Color(0xFFEAC774).withValues(alpha: 0.6),
                        ),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 7),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(11),
                        ),
                      ),
                      onPressed: () => Navigator.push(
                        context,
                        luxeRoute(const ChurchTimeTravelView()),
                      ),
                      icon: const Icon(Icons.history_toggle_off_rounded,
                          size: 16, color: Color(0xFFEAC774)),
                      label: Text(
                        'شاهد كنائسنا الأثرية عبر الزمن (قبل وبعد)',
                        style: AppTypography.ui(
                            fontSize: 11.5, fontWeight: FontWeight.bold),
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

  Widget _heroPill(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: const Color(0xFFEAC774).withValues(alpha: 0.20),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(
          color: const Color(0xFFEAC774).withValues(alpha: 0.50),
        ),
      ),
      child: Text(
        text,
        style: AppTypography.ui(
          fontSize: 10.2,
          fontWeight: FontWeight.bold,
          color: const Color(0xFFF6DF9E),
        ),
      ),
    );
  }

  Widget _buildSectionTabs(AppPalette p) {
    final tabs = [
      (
        idx: 0,
        icon: Icons.timeline_rounded,
        label: 'الخط الزمني',
        count: '${toArabicDigits('${_stations.length}')} محطة',
      ),
      (
        idx: 1,
        icon: Icons.gavel_rounded,
        label: 'المجامع',
        count: '${toArabicDigits('${_councils.length}')} مجامع',
      ),
      (
        idx: 2,
        icon: Icons.workspace_premium_rounded,
        label: 'بطاركة خالدون',
        count: '${toArabicDigits('${_popes.length}')} بطريرك',
      ),
      (
        idx: 3,
        icon: Icons.fort_rounded,
        label: 'الأديرة',
        count: '${toArabicDigits('${_monasteries.length}')} أديرة',
      ),
    ];

    Widget buildTabBtn(
      ({int idx, IconData icon, String label, String count}) t,
    ) {
      final sel = _activeTab == t.idx;
      return Expanded(
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () {
            HapticFeedback.selectionClick();
            setState(() => _activeTab = t.idx);
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
            decoration: BoxDecoration(
              color: sel ? p.gold : p.surfaceElevated,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: sel ? p.gold : p.border,
                width: sel ? 1.4 : 1,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  t.icon,
                  size: 17,
                  color: sel ? const Color(0xFF0A1224) : p.gold,
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        t.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.ui(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: sel ? const Color(0xFF0A1224) : p.ink,
                        ),
                      ),
                      Text(
                        t.count,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.ui(
                          fontSize: 10,
                          color: sel
                              ? const Color(0xFF0A1224).withValues(alpha: 0.78)
                              : p.inkMuted,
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

    return Column(
      children: [
        Row(
          children: [
            buildTabBtn(tabs[0]),
            const SizedBox(width: 8),
            buildTabBtn(tabs[1]),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            buildTabBtn(tabs[2]),
            const SizedBox(width: 8),
            buildTabBtn(tabs[3]),
          ],
        ),
      ],
    );
  }

  Widget _buildTimelineControls(AppPalette p) {
    Map<String, dynamic>? selectedEra;
    for (final e in _eras) {
      if (e['id'] == _selectedEraId) {
        selectedEra = e;
        break;
      }
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _searchCtrl,
            onChanged: (v) => setState(() => _query = v),
            style: AppTypography.ui(fontSize: 13.5, color: p.ink),
            decoration: InputDecoration(
              hintText:
                  'ابحث في ٢٠ قرناً (أثناسيوس، نيقية، المقطم، حبيب جرجس، الزيتون...)',
              hintStyle: AppTypography.ui(fontSize: 12, color: p.inkMuted),
              prefixIcon: Icon(Icons.search_rounded, size: 20, color: p.gold),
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
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: p.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: p.border),
              ),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 36,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _eras.length + 1,
              separatorBuilder: (_, _) => const SizedBox(width: 6),
              itemBuilder: (_, idx) {
                if (idx == 0) {
                  final sel = _selectedEraId == 'all';
                  return ChoiceChip(
                    showCheckmark: false,
                    visualDensity: VisualDensity.compact,
                    selected: sel,
                    selectedColor: p.accent,
                    backgroundColor: p.surfaceSubtle,
                    side: BorderSide(color: sel ? p.accent : p.border),
                    label: Text(
                      'كل العصور (${toArabicDigits('${_stations.length}')})',
                      style: AppTypography.ui(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: sel ? p.onAccent : p.inkSecondary,
                      ),
                    ),
                    onSelected: (_) {
                      HapticFeedback.selectionClick();
                      setState(() => _selectedEraId = 'all');
                    },
                  );
                }
                final era = _eras[idx - 1];
                final eid = '${era['id']}';
                final sel = _selectedEraId == eid;
                final cnt = _stations.where((s) => s['eraId'] == eid).length;
                return ChoiceChip(
                  showCheckmark: false,
                  visualDensity: VisualDensity.compact,
                  selected: sel,
                  selectedColor: p.accent,
                  backgroundColor: p.surfaceSubtle,
                  side: BorderSide(color: sel ? p.accent : p.border),
                  label: Text(
                    '${era['shortTitle']} (${toArabicDigits('$cnt')})',
                    style: AppTypography.ui(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: sel ? p.onAccent : p.inkSecondary,
                    ),
                  ),
                  onSelected: (_) {
                    HapticFeedback.selectionClick();
                    setState(() => _selectedEraId = eid);
                  },
                );
              },
            ),
          ),
          if (selectedEra != null) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: p.goldSoft,
                borderRadius: BorderRadius.circular(15),
                border: Border.all(color: p.goldBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${selectedEra['title']} (${selectedEra['span']})',
                    style: AppTypography.sacred(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: p.ink,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${selectedEra['summary']}',
                    style: AppTypography.ui(
                      fontSize: 12,
                      color: p.inkSecondary,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTimelineStationCard({
    required AppPalette p,
    required Map<String, dynamic> station,
    required int index,
    required int total,
    required List<Map<String, dynamic>> visibleList,
  }) {
    final id = '${station['id']}';
    final isRead = _readStationIds.contains(id);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => _openStationReaderSheet(visibleList, index),
        child: Container(
          decoration: BoxDecoration(
            color: p.surfaceElevated,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: isRead ? p.sage.withValues(alpha: 0.65) : p.border,
              width: isRead ? 1.3 : 1,
            ),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(17),
            child: Container(
              decoration: BoxDecoration(
                border: Border(
                  right: BorderSide(
                    color: isRead ? p.sage : p.gold,
                    width: 4,
                  ),
                ),
              ),
              padding: const EdgeInsets.all(15),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 9, vertical: 3),
                        decoration: BoxDecoration(
                          color: p.goldSoft,
                          borderRadius: BorderRadius.circular(9),
                          border: Border.all(color: p.goldBorder),
                        ),
                        child: Text(
                          '${station['yearLabel']}',
                          style: AppTypography.ui(
                            fontSize: 10.8,
                            fontWeight: FontWeight.bold,
                            color: p.gold,
                          ),
                        ),
                      ),
                      const SizedBox(width: 7),
                      Expanded(
                        child: Text(
                          '${station['categoryTag'] ?? ''}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.ui(
                            fontSize: 10.8,
                            fontWeight: FontWeight.w600,
                            color: p.inkMuted,
                          ),
                        ),
                      ),
                      if (isRead)
                        Icon(Icons.check_circle_rounded,
                            size: 18, color: p.sage)
                      else
                        Text(
                          '#${toArabicDigits('${index + 1}')}',
                          style: AppTypography.ui(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: p.inkSubtle,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 5),
                        child: CopticCross(size: 13, color: p.gold),
                      ),
                      const SizedBox(width: 7),
                      Expanded(
                        child: Text(
                          '${station['title']}',
                          style: AppTypography.sacred(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: p.ink,
                            height: 1.3,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Text(
                    '${station['subtitle']}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.ui(
                      fontSize: 12.5,
                      color: p.inkSecondary,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Text(
                        'اضغط لقراءة القصة والحقائق الكاملة',
                        style: AppTypography.ui(
                          fontSize: 11.2,
                          fontWeight: FontWeight.bold,
                          color: p.gold,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(Icons.chevron_left_rounded, size: 17, color: p.gold),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCouncilCard(AppPalette p, Map<String, dynamic> c) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.surfaceElevated,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: p.goldBorder, width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: p.gold,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '${c['year']}',
                  style: AppTypography.ui(
                    fontSize: 11.5,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF0A1224),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${c['location']} • ${c['bishops']}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.ui(fontSize: 11.5, color: p.inkMuted),
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          Text(
            '${c['name']}',
            style: AppTypography.sacred(
              fontSize: 21,
              fontWeight: FontWeight.bold,
              color: p.ink,
            ),
          ),
          const SizedBox(height: 10),
          _councilRow(p, 'البدعة / القضية:', '${c['heresy']}'),
          const SizedBox(height: 6),
          _councilRow(p, 'البطل القبطي:', '${c['champion']}'),
          const SizedBox(height: 6),
          _councilRow(p, 'القرار العقائدي:', '${c['decision']}'),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: p.goldSoft,
              borderRadius: BorderRadius.circular(13),
              border: Border(right: BorderSide(color: p.gold, width: 3)),
            ),
            child: Text(
              '${c['creed']}',
              style: AppTypography.sacred(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: p.ink,
                height: 1.55,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _councilRow(AppPalette p, String label, String value) {
    return RichText(
      text: TextSpan(
        children: [
          TextSpan(
            text: '$label ',
            style: AppTypography.ui(
              fontSize: 12.2,
              fontWeight: FontWeight.bold,
              color: p.gold,
            ),
          ),
          TextSpan(
            text: value,
            style: AppTypography.ui(
              fontSize: 12.5,
              color: p.inkSecondary,
              height: 1.55,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPopeCard(AppPalette p, Map<String, dynamic> pope) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: p.surfaceElevated,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: p.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: p.goldSoft,
              border: Border.all(color: p.gold, width: 1.3),
            ),
            alignment: Alignment.center,
            child: Text(
              '#${pope['number']}',
              style: AppTypography.ui(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: p.gold,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      '${pope['name']}',
                      style: AppTypography.sacred(
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                        color: p.ink,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: p.goldSoft,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '${pope['badge']}',
                        style: AppTypography.ui(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: p.gold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  '${pope['reign']}',
                  style: AppTypography.ui(fontSize: 11, color: p.inkMuted),
                ),
                const SizedBox(height: 5),
                Text(
                  '${pope['legacy']}',
                  style: AppTypography.ui(
                    fontSize: 12.5,
                    color: p.inkSecondary,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMonasteryCard(AppPalette p, Map<String, dynamic> m) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: p.surfaceElevated,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: p.goldBorder.withValues(alpha: 0.7)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CopticCross(size: 14, color: p.gold),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  '${m['name']}',
                  style: AppTypography.sacred(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: p.ink,
                  ),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: p.goldSoft,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '${m['century']}',
                  style: AppTypography.ui(
                    fontSize: 10.5,
                    fontWeight: FontWeight.bold,
                    color: p.gold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${m['location']} • ${m['founder']}',
            style: AppTypography.ui(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: p.gold,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '${m['significance']}',
            style: AppTypography.ui(
              fontSize: 12.8,
              color: p.inkSecondary,
              height: 1.55,
            ),
          ),
        ],
      ),
    );
  }
}
