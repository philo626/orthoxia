import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/services/offline_audio_cache_service.dart';
import '../../../models/hymn_model.dart';
import '../../../providers/audio_provider.dart';

class FullAudioPlayerSheet extends StatefulWidget {
  final Hymn hymn;

  const FullAudioPlayerSheet({super.key, required this.hymn});

  @override
  State<FullAudioPlayerSheet> createState() => _FullAudioPlayerSheetState();
}

class _FullAudioPlayerSheetState extends State<FullAudioPlayerSheet> {
  final OfflineAudioCacheService _cache = OfflineAudioCacheService();

  @override
  void initState() {
    super.initState();
    _cache.ensureInitialized();
  }

  String _formatDuration(Duration d) {
    final hours = d.inHours;
    final minutes = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    if (hours > 0) return '$hours:$minutes:$seconds';
    return '$minutes:$seconds';
  }

  Future<void> _handleOfflineDownload(Hymn track) async {
    HapticFeedback.selectionClick();
    if (_cache.isCached(track.id)) {
      await _cache.deleteCachedTrack(track.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            content: Text(
              'تم حذف الملف الصوتي المحفوظ من الجهاز',
              style: GoogleFonts.cairo(fontSize: 12),
            ),
          ),
        );
      }
      return;
    }

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
          content: Text(
            'جارٍ حفظ «${track.title}» للاستماع بدون إنترنت...',
            style: GoogleFonts.cairo(fontSize: 12),
          ),
        ),
      );
    }

    final savedPath = await _cache.downloadTrack(track);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        content: Text(
          savedPath != null
              ? 'تم الحفظ بنجاح — يمكنك تشغيله الآن بدون إنترنت ✓'
              : 'تعذر تحميل الصوت حالياً — تأكد من اتصال الإنترنت.',
          style: GoogleFonts.cairo(fontSize: 12),
        ),
      ),
    );
  }

  void _showSleepTimerPicker(BuildContext context, AudioProvider audioProv) {
    HapticFeedback.selectionClick();
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.cardNavy,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) {
        const options = <(String, Duration?)>[
          ('إيقاف مؤقت النوم', null),
          ('١٥ دقيقة', Duration(minutes: 15)),
          ('٣٠ دقيقة', Duration(minutes: 30)),
          ('٤٥ دقيقة', Duration(minutes: 45)),
          ('٦٠ دقيقة', Duration(minutes: 60)),
        ];
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'مؤقت النوم الصوتي',
                  style: GoogleFonts.amiri(
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primaryGold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'يوقف الصوت تلقائياً بهدوء بعد المدة المختارة',
                  style: GoogleFonts.cairo(fontSize: 12, color: AppColors.textMuted),
                ),
                const SizedBox(height: 12),
                for (final opt in options)
                  ListTile(
                    dense: true,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    leading: Icon(
                      opt.$2 == null ? Icons.timer_off_rounded : Icons.bedtime_rounded,
                      color: opt.$2 == null ? Colors.redAccent : AppColors.primaryGold,
                    ),
                    title: Text(
                      opt.$1,
                      style: GoogleFonts.cairo(
                        fontSize: 13.5,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textLight,
                      ),
                    ),
                    onTap: () {
                      audioProv.setSleepTimer(opt.$2);
                      Navigator.pop(ctx);
                    },
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AudioProvider>(
      builder: (context, audioProv, _) {
        final activeHymn = audioProv.currentHymn ?? widget.hymn;
        final currentPos = audioProv.position;
        final totalDur = audioProv.duration;
        final maxSeconds = totalDur.inSeconds > 0 ? totalDur.inSeconds.toDouble() : 1.0;
        final currentSeconds = currentPos.inSeconds.toDouble().clamp(0.0, maxSeconds);
        final verses = activeHymn.verses;
        final activeIdx = audioProv.activeVerseIndex.clamp(
          0,
          (verses.length - 1).clamp(0, 999),
        );
        final curVerse = verses.isNotEmpty ? verses[activeIdx] : null;
        final sleepRem = audioProv.sleepTimerRemaining;
        final loopA = audioProv.loopPointA;
        final loopB = audioProv.loopPointB;

        return Container(
          height: MediaQuery.of(context).size.height * 0.86,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          decoration: const BoxDecoration(
            color: AppColors.deepNavy,
            borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
          ),
          child: Column(
            children: [
              // Drag Handle + Close & Stop Pill
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    tooltip: 'تصغير',
                    icon: const Icon(Icons.keyboard_arrow_down_rounded,
                        color: AppColors.textMuted, size: 28),
                    onPressed: () => Navigator.pop(context),
                  ),
                  Container(
                    width: 44,
                    height: 5,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.22),
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () {
                      audioProv.stop();
                      Navigator.pop(context);
                    },
                    icon: const Icon(Icons.stop_circle_outlined,
                        size: 18, color: Colors.redAccent),
                    label: Text(
                      'إيقاف',
                      style: GoogleFonts.cairo(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Colors.redAccent,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),

              // Hymn Title & Cantor
              Text(
                activeHymn.title,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.amiri(
                  fontSize: 21,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primaryGold,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                audioProv.activeCantor.isNotEmpty
                    ? audioProv.activeCantor
                    : activeHymn.cantor,
                textAlign: TextAlign.center,
                style: GoogleFonts.cairo(
                  fontSize: 12,
                  color: AppColors.textMuted,
                ),
              ),

              const SizedBox(height: 10),

              // Utility Actions Row: Favorite + Offline Download + Sleep Timer
              Wrap(
                spacing: 8,
                runSpacing: 6,
                alignment: WrapAlignment.center,
                children: [
                  ValueListenableBuilder<Set<String>>(
                    valueListenable: _cache.favoritesNotifier,
                    builder: (_, favs, _) {
                      final isFav = favs.contains(activeHymn.id);
                      return _utilityPill(
                        icon: isFav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                        label: isFav ? 'في مفضلتي' : 'مفضلتي',
                        active: isFav,
                        activeColor: Colors.redAccent,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          _cache.toggleFavorite(activeHymn.id);
                        },
                      );
                    },
                  ),
                  ValueListenableBuilder<Set<String>>(
                    valueListenable: _cache.cachedIdsNotifier,
                    builder: (_, cachedIds, _) {
                      return ValueListenableBuilder<Set<String>>(
                        valueListenable: _cache.downloadingIdsNotifier,
                        builder: (_, downloadingIds, _) {
                          final isSaved = cachedIds.contains(activeHymn.id);
                          final isBusy = downloadingIds.contains(activeHymn.id);
                          return _utilityPill(
                            icon: isBusy
                                ? Icons.hourglass_top_rounded
                                : (isSaved
                                    ? Icons.offline_pin_rounded
                                    : Icons.download_for_offline_outlined),
                            label: isBusy
                                ? 'جارٍ الحفظ...'
                                : (isSaved ? 'محفوظ بدون نت ✓' : 'حفظ بدون نت'),
                            active: isSaved,
                            activeColor: Colors.greenAccent.shade400,
                            onTap: isBusy ? null : () => _handleOfflineDownload(activeHymn),
                          );
                        },
                      );
                    },
                  ),
                  _utilityPill(
                    icon: Icons.bedtime_rounded,
                    label: sleepRem != null
                        ? 'نوم ${_formatDuration(sleepRem)}'
                        : 'مؤقت النوم',
                    active: sleepRem != null,
                    activeColor: AppColors.primaryGold,
                    onTap: () => _showSleepTimerPicker(context, audioProv),
                  ),
                ],
              ),

              const SizedBox(height: 10),

              // LIVE SYNCED LYRICS SPOTLIGHT («اللي بيتقال دلوقتي»)
              Expanded(
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.cardNavy,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: AppColors.primaryGold.withValues(alpha: 0.45),
                      width: 1.2,
                    ),
                  ),
                  child: curVerse == null
                      ? Center(
                          child: Icon(
                            Icons.music_note_rounded,
                            size: 56,
                            color: AppColors.primaryGold.withValues(alpha: 0.6),
                          ),
                        )
                      : SingleChildScrollView(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 3),
                                decoration: BoxDecoration(
                                  color: AppColors.primaryGold.withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Text(
                                  'اللي بيتقال دلوقتي • فقرة ${activeIdx + 1} من ${verses.length}',
                                  style: GoogleFonts.cairo(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.primaryGold,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 12),
                              if (curVerse.coptic.isNotEmpty) ...[
                                Text(
                                  curVerse.coptic,
                                  textAlign: TextAlign.center,
                                  textDirection: TextDirection.ltr,
                                  style: const TextStyle(
                                    fontFamily: 'Coptic',
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.primaryGold,
                                    height: 1.5,
                                  ),
                                ),
                                const SizedBox(height: 8),
                              ],
                              if (curVerse.arabized.isNotEmpty) ...[
                                Text(
                                  curVerse.arabized,
                                  textAlign: TextAlign.center,
                                  style: GoogleFonts.cairo(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: const Color(0xFFF3B4A7),
                                    height: 1.5,
                                  ),
                                ),
                                const SizedBox(height: 8),
                              ],
                              if (curVerse.arabic.isNotEmpty)
                                Text(
                                  curVerse.arabic,
                                  textAlign: TextAlign.center,
                                  style: GoogleFonts.amiri(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.textLight,
                                    height: 1.6,
                                  ),
                                ),
                            ],
                          ),
                        ),
                ),
              ),

              const SizedBox(height: 8),

              // Slider
              Slider(
                value: currentSeconds,
                min: 0.0,
                max: maxSeconds,
                activeColor: AppColors.primaryGold,
                inactiveColor: Colors.white.withValues(alpha: 0.15),
                onChanged: (val) {
                  audioProv.seek(Duration(seconds: val.toInt()));
                },
              ),

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(_formatDuration(currentPos),
                        style: GoogleFonts.cairo(fontSize: 11.5, color: AppColors.textMuted)),
                    Text(_formatDuration(totalDur),
                        style: GoogleFonts.cairo(fontSize: 11.5, color: AppColors.textMuted)),
                  ],
                ),
              ),

              const SizedBox(height: 6),

              // A-B Segment Loop Control Bar (for chanting & memorizing difficult phrases!)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.cardNavy,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: audioProv.hasABLoop
                        ? AppColors.primaryGold
                        : Colors.white.withValues(alpha: 0.08),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.loop_rounded,
                      size: 16,
                      color: audioProv.hasABLoop
                          ? AppColors.primaryGold
                          : AppColors.textMuted,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      audioProv.hasABLoop
                          ? 'تكرار ${_formatDuration(loopA!)} ← ${_formatDuration(loopB!)}'
                          : 'تكرار مقطع A-B:',
                      style: GoogleFonts.cairo(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: audioProv.hasABLoop
                            ? AppColors.primaryGold
                            : AppColors.textMuted,
                      ),
                    ),
                    const Spacer(),
                    _abChip(
                      label: loopA != null ? 'A ${_formatDuration(loopA)}' : 'تحديد A',
                      active: loopA != null,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        audioProv.setLoopPointA();
                      },
                    ),
                    const SizedBox(width: 6),
                    _abChip(
                      label: loopB != null ? 'B ${_formatDuration(loopB)}' : 'تحديد B',
                      active: loopB != null,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        audioProv.setLoopPointB();
                      },
                    ),
                    if (loopA != null || loopB != null) ...[
                      const SizedBox(width: 6),
                      GestureDetector(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          audioProv.clearABLoop();
                        },
                        child: const Icon(Icons.close_rounded,
                            size: 18, color: Colors.redAccent),
                      ),
                    ],
                  ],
                ),
              ),

              const SizedBox(height: 8),

              // Media Controls
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  IconButton(
                    icon: Icon(
                      Icons.repeat_rounded,
                      color: audioProv.isLooping
                          ? AppColors.primaryGold
                          : AppColors.textMuted,
                      size: 23,
                    ),
                    onPressed: () => audioProv.toggleLoop(),
                  ),
                  IconButton(
                    icon: const Icon(Icons.skip_previous_rounded,
                        color: AppColors.textLight, size: 30),
                    onPressed: () => audioProv.skipPrevious(),
                  ),
                  Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.primaryGold,
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primaryGold.withValues(alpha: 0.4),
                          blurRadius: 16,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                    child: IconButton(
                      icon: Icon(
                        audioProv.isPlaying
                            ? Icons.pause_rounded
                            : Icons.play_arrow_rounded,
                        color: Colors.black,
                        size: 32,
                      ),
                      onPressed: () {
                        if (audioProv.isPlaying) {
                          audioProv.pause();
                        } else {
                          audioProv.resume();
                        }
                      },
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.skip_next_rounded,
                        color: AppColors.textLight, size: 30),
                    onPressed: () => audioProv.skipNext(),
                  ),
                  PopupMenuButton<double>(
                    initialValue: audioProv.playbackSpeed,
                    icon: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.cardNavy,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '${audioProv.playbackSpeed}x',
                        style: GoogleFonts.cairo(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primaryGold,
                        ),
                      ),
                    ),
                    onSelected: (speed) => audioProv.setSpeed(speed),
                    itemBuilder: (context) => const [
                      PopupMenuItem(value: 0.75, child: Text('0.75x (تعليمي هادئ)')),
                      PopupMenuItem(value: 1.0, child: Text('1.0x (السرعة العادية)')),
                      PopupMenuItem(value: 1.25, child: Text('1.25x (سريع)')),
                    ],
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _utilityPill({
    required IconData icon,
    required String label,
    required bool active,
    required Color activeColor,
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: active ? activeColor.withValues(alpha: 0.16) : AppColors.cardNavy,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: active ? activeColor : Colors.white.withValues(alpha: 0.12),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: active ? activeColor : AppColors.textMuted),
            const SizedBox(width: 5),
            Text(
              label,
              style: GoogleFonts.cairo(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: active ? activeColor : AppColors.textLight,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _abChip({
    required String label,
    required bool active,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: active
              ? AppColors.primaryGold.withValues(alpha: 0.22)
              : Colors.white.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: active ? AppColors.primaryGold : Colors.white24,
          ),
        ),
        child: Text(
          label,
          style: GoogleFonts.cairo(
            fontSize: 10.5,
            fontWeight: FontWeight.bold,
            color: active ? AppColors.primaryGold : AppColors.textLight,
          ),
        ),
      ),
    );
  }
}
