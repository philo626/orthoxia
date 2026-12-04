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
import '../../models/hymn_model.dart';
import '../../providers/audio_provider.dart';
import '../hymns/widgets/full_audio_player_sheet.dart';

class SermonAudioItem {
  final String id;
  final String title;
  final String speaker;
  final String category;
  final String duration;
  final String audioUrl;

  const SermonAudioItem({
    required this.id,
    required this.title,
    required this.speaker,
    required this.category,
    required this.duration,
    required this.audioUrl,
  });

  factory SermonAudioItem.fromJson(Map<String, dynamic> j) => SermonAudioItem(
        id: '${j['id'] ?? ''}',
        title: '${j['title'] ?? ''}',
        speaker: '${j['speaker'] ?? ''}',
        category: '${j['category'] ?? 'حياة روحية'}',
        duration: '${j['duration'] ?? ''}',
        audioUrl: '${j['audio_url'] ?? ''}',
      );

  /// Wraps this sermon into a playable AudioProvider track so it automatically gets
  /// background playback, Lock Screen, Notification Shade & Dynamic Island controls!
  Hymn toPlayableTrack() => Hymn(
        id: id,
        title: title,
        categoryId: 'sermons',
        categoryName: category,
        cantor: speaker,
        audioUrl: audioUrl,
        exactYoutube: false,
        versesCount: 0,
        verses: const [],
      );
}

/// Coptic Fathers Audio Sermons Library («منبر آباء الكنيسة — مكتبة العظات الصوتية»):
/// - Daily Spotlight Sermon + Surprise Pick («عظة لقلبك»)
/// - Interactive Live Audio Studio Strip with Speed (0.75x..1.5x) & ±15s Seek
/// - Speaker cards with counts, topic filters, & status tabs (Favorites / Listened / With Notes)
/// - Local per-sermon spiritual notes («ملخصي من العظة») persisted on-device
/// - Full background, Lock Screen & Notification playback via AudioProvider!
class SermonsLibraryView extends StatefulWidget {
  const SermonsLibraryView({super.key});

  @override
  State<SermonsLibraryView> createState() => _SermonsLibraryViewState();
}

class _SermonsLibraryViewState extends State<SermonsLibraryView> {
  static const String _favPrefKey = 'sermons_favorites_v1';
  static const String _listenedPrefKey = 'sermons_listened_v1';
  static const String _notesPrefKey = 'sermons_notes_map_v1';

  final Random _rng = Random();
  final TextEditingController _searchCtrl = TextEditingController();

  List<SermonAudioItem> _allSermons = [];
  List<String> _speakers = ['الكل'];
  Map<String, int> _speakerCounts = {};
  Set<String> _favoriteIds = {};
  Set<String> _listenedIds = {};
  Map<String, String> _notesMap = {};

  String _selectedSpeaker = 'الكل';
  String _selectedCategory = 'الكل';
  String _selectedStatus = 'الكل'; // الكل | المفضلة | استمعت | ملاحظاتي
  String _query = '';
  bool _loading = true;

  static const List<String> _categories = [
    'الكل',
    'حياة روحية',
    'تفسير الكتاب والصلاة',
    'التوبة والاعتراف',
    'الأصوام والأعياد والقداس',
    'الشباب والأسرة',
    'التعزية والسلام',
  ];

  @override
  void initState() {
    super.initState();
    _loadCatalog();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  static String _norm(String s) => s
      .replaceAll('أ', 'ا')
      .replaceAll('إ', 'ا')
      .replaceAll('آ', 'ا')
      .replaceAll('ة', 'ه')
      .replaceAll('ى', 'ي')
      .toLowerCase()
      .trim();

  Future<void> _loadCatalog() async {
    try {
      final raw =
          await rootBundle.loadString('assets/data/sermons_library.json');
      final list = (jsonDecode(raw) as List)
          .map((e) => SermonAudioItem.fromJson(e as Map<String, dynamic>))
          .where((s) => s.audioUrl.startsWith('https://'))
          .toList();
      final counts = <String, int>{};
      for (final s in list) {
        if (s.speaker.isNotEmpty) {
          counts[s.speaker] = (counts[s.speaker] ?? 0) + 1;
        }
      }
      final sortedSpeakers = counts.keys.toList()
        ..sort((a, b) => (counts[b] ?? 0).compareTo(counts[a] ?? 0));

      final prefs = await SharedPreferences.getInstance();
      final favs = prefs.getStringList(_favPrefKey) ?? const <String>[];
      final listened =
          prefs.getStringList(_listenedPrefKey) ?? const <String>[];
      final notesRaw = prefs.getString(_notesPrefKey) ?? '{}';
      Map<String, String> notes = {};
      try {
        final decoded = jsonDecode(notesRaw) as Map<String, dynamic>;
        notes = decoded.map((k, v) => MapEntry(k, '$v'));
      } catch (_) {}

      if (mounted) {
        setState(() {
          _allSermons = list;
          _speakerCounts = counts;
          _speakers = ['الكل', ...sortedSpeakers];
          _favoriteIds = favs.toSet();
          _listenedIds = listened.toSet();
          _notesMap = notes;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  SermonAudioItem? get _dailySpotlight {
    if (_allSermons.isEmpty) return null;
    final now = DateTime.now();
    final daySeed = now.year * 1000 + now.month * 32 + now.day;
    return _allSermons[daySeed % _allSermons.length];
  }

  List<SermonAudioItem> get _filtered {
    final nq = _norm(_query);
    return _allSermons.where((s) {
      if (_selectedSpeaker != 'الكل' && s.speaker != _selectedSpeaker) {
        return false;
      }
      if (_selectedCategory != 'الكل' && s.category != _selectedCategory) {
        return false;
      }
      if (_selectedStatus == 'المفضلة' && !_favoriteIds.contains(s.id)) {
        return false;
      }
      if (_selectedStatus == 'استمعت' && !_listenedIds.contains(s.id)) {
        return false;
      }
      if (_selectedStatus == 'ملاحظاتي' &&
          (_notesMap[s.id]?.trim().isEmpty ?? true)) {
        return false;
      }
      if (nq.isNotEmpty &&
          !_norm(s.title).contains(nq) &&
          !_norm(s.speaker).contains(nq) &&
          !_norm(s.category).contains(nq)) {
        return false;
      }
      return true;
    }).toList();
  }

  Future<void> _toggleFavorite(String id) async {
    HapticFeedback.selectionClick();
    final next = Set<String>.from(_favoriteIds);
    if (next.contains(id)) {
      next.remove(id);
    } else {
      next.add(id);
    }
    setState(() => _favoriteIds = next);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_favPrefKey, next.toList());
    } catch (_) {}
  }

  Future<void> _toggleListened(String id) async {
    HapticFeedback.selectionClick();
    final next = Set<String>.from(_listenedIds);
    if (next.contains(id)) {
      next.remove(id);
    } else {
      next.add(id);
    }
    setState(() => _listenedIds = next);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_listenedPrefKey, next.toList());
    } catch (_) {}
  }

  Future<void> _saveSermonNote(String id, String text) async {
    final next = Map<String, String>.from(_notesMap);
    final trimmed = text.trim();
    if (trimmed.isEmpty) {
      next.remove(id);
    } else {
      next[id] = trimmed;
    }
    setState(() => _notesMap = next);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_notesPrefKey, jsonEncode(next));
    } catch (_) {}
  }

  void _openNoteSheet(SermonAudioItem sermon) {
    final p = context.palette;
    final ctrl = TextEditingController(text: _notesMap[sermon.id] ?? '');
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: p.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          14,
          20,
          MediaQuery.of(ctx).viewInsets.bottom + 24,
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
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
              const SizedBox(height: 14),
              Row(
                children: [
                  Icon(Icons.edit_note_rounded, color: p.gold, size: 22),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'ملخصي وتأملي من العظة',
                      style: AppTypography.sacred(
                        fontSize: 21,
                        fontWeight: FontWeight.bold,
                        color: p.ink,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                '${sermon.title} — ${sermon.speaker}',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.ui(fontSize: 12, color: p.gold),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: ctrl,
                maxLines: 4,
                style: AppTypography.sacred(
                    fontSize: 17, color: p.ink, height: 1.6),
                decoration: InputDecoration(
                  hintText:
                      'اكتب جملة لمست قلبك أو تطبيق عملي تحب تعيشه من العظة...',
                  hintStyle: AppTypography.ui(fontSize: 12, color: p.inkMuted),
                  filled: true,
                  fillColor: p.surfaceSubtle,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: p.border),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: p.gold,
                  foregroundColor: const Color(0xFF0A1224),
                  minimumSize: const Size(double.infinity, 46),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: () async {
                  HapticFeedback.lightImpact();
                  await _saveSermonNote(sermon.id, ctrl.text);
                  if (ctx.mounted) Navigator.pop(ctx);
                },
                icon: const Icon(Icons.save_outlined, size: 18),
                label: Text(
                  'حفظ الملاحظة على جهازي ✓',
                  style: AppTypography.ui(
                      fontSize: 13.5, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _playSermon(
    SermonAudioItem item,
    List<SermonAudioItem> currentList,
  ) async {
    HapticFeedback.lightImpact();
    final audio = context.read<AudioProvider>();
    final tracks = currentList.map((e) => e.toPlayableTrack()).toList();
    await audio.play(item.toPlayableTrack(), playlist: tracks);
  }

  String _fmtClock(Duration d) {
    final m = d.inMinutes.toString().padLeft(2, '0');
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final audio = context.watch<AudioProvider>();
    final list = _filtered;
    final spotlight = _dailySpotlight;
    final isSermonPlaying =
        audio.currentHymn != null && audio.currentHymn!.isSermon;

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
              'منبر آباء الكنيسة — العظات',
              style: AppTypography.sacred(
                fontWeight: FontWeight.bold,
                fontSize: 22,
                color: p.ink,
                height: 1.15,
              ),
            ),
            Text(
              '${toArabicDigits('${_allSermons.length}')} عظة صوتية • تعمل في الخلفية وشاشة القفل',
              style: AppTypography.ui(fontSize: 10.5, color: p.inkMuted),
            ),
          ],
        ),
        actions: [
          if (audio.currentHymn != null)
            IconButton(
              tooltip: 'فتح المشغل الكامل',
              icon: Icon(Icons.graphic_eq_rounded, color: p.gold),
              onPressed: () {
                showModalBottomSheet(
                  context: context,
                  isScrollControlled: true,
                  backgroundColor: Colors.transparent,
                  builder: (_) => FullAudioPlayerSheet(hymn: audio.currentHymn!),
                );
              },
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
                    // 1. Illustrated Daily Spotlight Hero Card
                    if (spotlight != null)
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                          child: _buildSpotlightHero(p, spotlight, audio),
                        ),
                      ),

                    // 2. Live Studio Now-Playing Card (with Speed & ±15s Seek!)
                    if (isSermonPlaying)
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                          child: _buildLiveStudioPlayer(p, audio),
                        ),
                      ),

                    // 3. Search Bar
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                        child: TextField(
                          controller: _searchCtrl,
                          onChanged: (v) => setState(() => _query = v),
                          style: AppTypography.ui(color: p.ink, fontSize: 13.5),
                          decoration: InputDecoration(
                            hintText: 'ابحث بعنوان العظة أو باسم الأب...',
                            hintStyle: AppTypography.ui(
                                color: p.inkMuted, fontSize: 12.5),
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
                                horizontal: 14, vertical: 10),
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
                      ),
                    ),

                    // 4. Personal Status Tabs (الكل / مفضلتي / استمعت / ملاحظاتي)
                    SliverToBoxAdapter(
                      child: SizedBox(
                        height: 36,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          children: [
                            _statusChip(p, 'الكل', 'الكل (${toArabicDigits('${_allSermons.length}')})'),
                            const SizedBox(width: 6),
                            _statusChip(p, 'المفضلة', '♥ مفضلتي (${toArabicDigits('${_favoriteIds.length}')})'),
                            const SizedBox(width: 6),
                            _statusChip(p, 'استمعت', '✓ استمعت (${toArabicDigits('${_listenedIds.length}')})'),
                            const SizedBox(width: 6),
                            _statusChip(p, 'ملاحظاتي', '✎ ملاحظاتي (${toArabicDigits('${_notesMap.length}')})'),
                          ],
                        ),
                      ),
                    ),

                    const SliverToBoxAdapter(child: SizedBox(height: 8)),

                    // 5. Speaker Cards Ribbon
                    SliverToBoxAdapter(
                      child: SizedBox(
                        height: 40,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          itemCount: _speakers.length,
                          separatorBuilder: (_, _) => const SizedBox(width: 7),
                          itemBuilder: (_, i) {
                            final sp = _speakers[i];
                            final sel = _selectedSpeaker == sp;
                            final cnt = sp == 'الكل'
                                ? _allSermons.length
                                : (_speakerCounts[sp] ?? 0);
                            return ChoiceChip(
                              showCheckmark: false,
                              selected: sel,
                              selectedColor: p.gold,
                              backgroundColor: p.surfaceElevated,
                              side: BorderSide(color: sel ? p.gold : p.border),
                              label: Text(
                                sp == 'الكل'
                                    ? 'كل الآباء'
                                    : '$sp (${toArabicDigits('$cnt')})',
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
                                setState(() => _selectedSpeaker = sp);
                              },
                            );
                          },
                        ),
                      ),
                    ),

                    const SliverToBoxAdapter(child: SizedBox(height: 6)),

                    // 6. Topic Category Strip + Play All Bar
                    SliverToBoxAdapter(
                      child: Column(
                        children: [
                          SizedBox(
                            height: 34,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 16),
                              itemCount: _categories.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(width: 6),
                              itemBuilder: (_, i) {
                                final cat = _categories[i];
                                final sel = _selectedCategory == cat;
                                return ChoiceChip(
                                  showCheckmark: false,
                                  visualDensity: VisualDensity.compact,
                                  selected: sel,
                                  selectedColor: p.accent,
                                  backgroundColor: p.surfaceSubtle,
                                  side: BorderSide(
                                      color: sel ? p.accent : p.border),
                                  label: Text(
                                    cat,
                                    style: AppTypography.ui(
                                      fontSize: 10.8,
                                      fontWeight: FontWeight.bold,
                                      color: sel ? p.onAccent : p.inkSecondary,
                                    ),
                                  ),
                                  onSelected: (_) {
                                    HapticFeedback.selectionClick();
                                    setState(() => _selectedCategory = cat);
                                  },
                                );
                              },
                            ),
                          ),
                          if (list.isNotEmpty)
                            Padding(
                              padding:
                                  const EdgeInsets.fromLTRB(16, 10, 16, 6),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      'النتائج: ${toArabicDigits('${list.length}')} عظة صوتية',
                                      style: AppTypography.ui(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                        color: p.inkSecondary,
                                      ),
                                    ),
                                  ),
                                  TextButton.icon(
                                    style: TextButton.styleFrom(
                                      visualDensity: VisualDensity.compact,
                                      foregroundColor: p.gold,
                                    ),
                                    onPressed: () =>
                                        _playSermon(list.first, list),
                                    icon: const Icon(
                                        Icons.playlist_play_rounded,
                                        size: 19),
                                    label: Text(
                                      'تشغيل القائمة بالتتابع',
                                      style: AppTypography.ui(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),

                    // 7. Sermons List
                    if (list.isEmpty)
                      SliverFillRemaining(
                        hasScrollBody: false,
                        child: Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Text(
                              'مفيش عظات مطابقة للاختيار ده دلوقتي.',
                              style: AppTypography.ui(color: p.inkMuted),
                            ),
                          ),
                        ),
                      )
                    else
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(16, 2, 16, 92),
                        sliver: SliverList.separated(
                          itemCount: list.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 9),
                          itemBuilder: (_, idx) =>
                              _buildSermonCard(p, list[idx], list, audio),
                        ),
                      ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _statusChip(AppPalette p, String id, String label) {
    final sel = _selectedStatus == id;
    return ChoiceChip(
      showCheckmark: false,
      visualDensity: VisualDensity.compact,
      selected: sel,
      selectedColor: p.goldSoft,
      backgroundColor: p.surface,
      side: BorderSide(color: sel ? p.gold : p.border),
      label: Text(
        label,
        style: AppTypography.ui(
          fontSize: 11,
          fontWeight: FontWeight.bold,
          color: sel ? p.gold : p.inkSecondary,
        ),
      ),
      onSelected: (_) {
        HapticFeedback.selectionClick();
        setState(() => _selectedStatus = id);
      },
    );
  }

  Widget _buildSpotlightHero(
    AppPalette p,
    SermonAudioItem spotlight,
    AudioProvider audio,
  ) {
    final isPlayingSpot =
        audio.currentHymn?.id == spotlight.id && audio.isPlaying;
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: const Color(0xFFEAC774).withValues(alpha: 0.52),
          width: 1.2,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(21),
        child: Stack(
          children: [
            const Positioned.fill(
              child: SafeAssetImage(
                'assets/images/banner_sermons.jpg',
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
                          color:
                              const Color(0xFFEAC774).withValues(alpha: 0.20),
                          borderRadius: BorderRadius.circular(9),
                          border: Border.all(
                            color: const Color(0xFFEAC774)
                                .withValues(alpha: 0.55),
                          ),
                        ),
                        child: Text(
                          'عظة مختارة لليوم ✦',
                          style: AppTypography.ui(
                            fontSize: 10.5,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFFF6DF9E),
                          ),
                        ),
                      ),
                      const Spacer(),
                      if (spotlight.duration.isNotEmpty)
                        Text(
                          spotlight.duration,
                          style: AppTypography.ui(
                            fontSize: 11,
                            color: const Color(0xFFC5D3EC),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    spotlight.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.sacred(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFFFAF6EE),
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${spotlight.speaker} • ${spotlight.category}',
                    style: AppTypography.ui(
                      fontSize: 11.5,
                      color: const Color(0xFFEAC774),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFEAC774),
                          foregroundColor: const Color(0xFF0A1224),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 9),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: () {
                          if (isPlayingSpot) {
                            audio.pause();
                          } else {
                            _playSermon(spotlight, _allSermons);
                          }
                        },
                        icon: Icon(
                          isPlayingSpot
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded,
                          size: 19,
                        ),
                        label: Text(
                          isPlayingSpot ? 'إيقاف مؤقت' : 'استمع الآن',
                          style: AppTypography.ui(
                              fontSize: 12.2, fontWeight: FontWeight.bold),
                        ),
                      ),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFFFAF6EE),
                          side: BorderSide(
                            color: const Color(0xFFEAC774)
                                .withValues(alpha: 0.55),
                          ),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 9),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: () {
                          if (_allSermons.isEmpty) return;
                          final pick =
                              _allSermons[_rng.nextInt(_allSermons.length)];
                          _playSermon(pick, _allSermons);
                        },
                        icon: const Icon(Icons.shuffle_rounded,
                            size: 16, color: Color(0xFFEAC774)),
                        label: Text(
                          'عظة عشوائية لقلبك',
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

  Widget _buildLiveStudioPlayer(AppPalette p, AudioProvider audio) {
    final cur = audio.currentHymn!;
    final dur = audio.duration;
    final pos = audio.position;
    final progress = dur.inMilliseconds > 0
        ? (pos.inMilliseconds / dur.inMilliseconds).clamp(0.0, 1.0)
        : 0.0;

    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: p.goldSoft,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: p.gold, width: 1.3),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.graphic_eq_rounded, color: p.gold, size: 18),
              const SizedBox(width: 7),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      cur.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.ui(
                        fontSize: 12.8,
                        fontWeight: FontWeight.bold,
                        color: p.ink,
                      ),
                    ),
                    Text(
                      '${cur.cantor} • ${_fmtClock(pos)} / ${dur > Duration.zero ? _fmtClock(dur) : '--:--'}',
                      style:
                          AppTypography.ui(fontSize: 11, color: p.inkSecondary),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'المشغل الكامل',
                icon: Icon(Icons.open_in_full_rounded,
                    size: 18, color: p.gold),
                onPressed: () {
                  showModalBottomSheet(
                    context: context,
                    isScrollControlled: true,
                    backgroundColor: Colors.transparent,
                    builder: (_) => FullAudioPlayerSheet(hymn: cur),
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 4,
              backgroundColor: p.border,
              valueColor: AlwaysStoppedAnimation<Color>(p.gold),
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _miniAudioControl(
                    p: p,
                    icon: Icons.replay_10_rounded,
                    label: '-١٥ث',
                    onTap: () {
                      final target = pos - const Duration(seconds: 15);
                      audio.seek(target.isNegative ? Duration.zero : target);
                    },
                  ),
                  const SizedBox(width: 6),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: p.gold,
                      foregroundColor: const Color(0xFF0A1224),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      minimumSize: Size.zero,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(11),
                      ),
                    ),
                    onPressed: () {
                      if (audio.isPlaying) {
                        audio.pause();
                      } else {
                        audio.resume();
                      }
                    },
                    icon: Icon(
                      audio.isPlaying
                          ? Icons.pause_rounded
                          : Icons.play_arrow_rounded,
                      size: 18,
                    ),
                    label: Text(
                      audio.isPlaying ? 'إيقاف' : 'استكمال',
                      style: AppTypography.ui(
                          fontSize: 11.5, fontWeight: FontWeight.bold),
                    ),
                  ),
                  const SizedBox(width: 6),
                  _miniAudioControl(
                    p: p,
                    icon: Icons.forward_10_rounded,
                    label: '+١٥ث',
                    onTap: () {
                      final target = pos + const Duration(seconds: 15);
                      audio.seek(
                        dur > Duration.zero && target > dur ? dur : target,
                      );
                    },
                  ),
                ],
              ),
              InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: () {
                  HapticFeedback.selectionClick();
                  const speeds = [0.75, 1.0, 1.25, 1.5];
                  final idx = speeds.indexOf(audio.playbackSpeed);
                  audio.setSpeed(speeds[(idx + 1) % speeds.length]);
                },
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                  decoration: BoxDecoration(
                    color: p.surfaceElevated,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: p.goldBorder),
                  ),
                  child: Text(
                    'السرعة ${audio.playbackSpeed}x',
                    style: AppTypography.ui(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: p.gold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _miniAudioControl({
    required AppPalette p,
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: BoxDecoration(
          color: p.surfaceElevated,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: p.border),
        ),
        child: Text(
          label,
          style: AppTypography.ui(
            fontSize: 11,
            fontWeight: FontWeight.bold,
            color: p.ink,
          ),
        ),
      ),
    );
  }

  Widget _buildSermonCard(
    AppPalette p,
    SermonAudioItem s,
    List<SermonAudioItem> list,
    AudioProvider audio,
  ) {
    final isCurrent = audio.currentHymn?.id == s.id;
    final isPlayingThis = isCurrent && audio.isPlaying;
    final isFav = _favoriteIds.contains(s.id);
    final isListened = _listenedIds.contains(s.id);
    final note = _notesMap[s.id] ?? '';

    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: isCurrent ? p.goldSoft : p.surfaceElevated,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isCurrent ? p.gold : (isListened ? p.sage.withValues(alpha: 0.45) : p.border),
          width: isCurrent ? 1.5 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () {
              if (isCurrent) {
                if (audio.isPlaying) {
                  audio.pause();
                } else {
                  audio.resume();
                }
              } else {
                _playSermon(s, list);
              }
            },
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isCurrent ? p.gold : p.goldSoft,
                    border: Border.all(color: p.goldBorder),
                  ),
                  child: isCurrent && audio.isLoading
                      ? const Padding(
                          padding: EdgeInsets.all(12),
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Color(0xFF0A1224),
                          ),
                        )
                      : Icon(
                          isPlayingThis
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded,
                          size: 24,
                          color: isCurrent ? const Color(0xFF0A1224) : p.gold,
                        ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.ui(
                          fontSize: 13.5,
                          fontWeight: FontWeight.bold,
                          color: p.ink,
                          height: 1.35,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          CopticCross(size: 11, color: p.gold),
                          const SizedBox(width: 5),
                          Expanded(
                            child: Text(
                              '${s.speaker} • ${s.category}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.ui(
                                fontSize: 11.2,
                                fontWeight: FontWeight.w600,
                                color: p.gold,
                              ),
                            ),
                          ),
                          if (s.duration.isNotEmpty)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 7, vertical: 1),
                              decoration: BoxDecoration(
                                color: p.surfaceSubtle,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                s.duration,
                                style: AppTypography.ui(
                                  fontSize: 10.5,
                                  color: p.inkMuted,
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
          if (note.isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: p.surfaceSubtle,
                borderRadius: BorderRadius.circular(11),
                border: Border(right: BorderSide(color: p.gold, width: 3)),
              ),
              child: Text(
                'ملاحظتي: $note',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.sacred(
                  fontSize: 15,
                  color: p.inkSecondary,
                  height: 1.4,
                ),
              ),
            ),
          ],
          const SizedBox(height: 8),
          Row(
            children: [
              _cardMiniAction(
                p: p,
                icon: isFav
                    ? Icons.favorite_rounded
                    : Icons.favorite_border_rounded,
                label: isFav ? 'بالمفضلة' : 'مفضلة',
                active: isFav,
                activeColor: p.crimson,
                onTap: () => _toggleFavorite(s.id),
              ),
              const SizedBox(width: 7),
              _cardMiniAction(
                p: p,
                icon: isListened
                    ? Icons.check_circle_rounded
                    : Icons.check_circle_outline_rounded,
                label: isListened ? 'استمعت ✓' : 'تم الاستماع',
                active: isListened,
                activeColor: p.sage,
                onTap: () => _toggleListened(s.id),
              ),
              const SizedBox(width: 7),
              _cardMiniAction(
                p: p,
                icon: Icons.edit_note_rounded,
                label: note.isNotEmpty ? 'تعديل ملاحظتي' : 'ملاحظتي',
                active: note.isNotEmpty,
                activeColor: p.gold,
                onTap: () => _openNoteSheet(s),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _cardMiniAction({
    required AppPalette p,
    required IconData icon,
    required String label,
    required bool active,
    required Color activeColor,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(9),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: active
              ? activeColor.withValues(alpha: 0.14)
              : p.surfaceSubtle,
          borderRadius: BorderRadius.circular(9),
          border: Border.all(
            color: active ? activeColor.withValues(alpha: 0.55) : p.border,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 13.5, color: active ? activeColor : p.inkMuted),
            const SizedBox(width: 4),
            Text(
              label,
              style: AppTypography.ui(
                fontSize: 10.5,
                fontWeight: FontWeight.bold,
                color: active ? activeColor : p.inkSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
