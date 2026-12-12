import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../core/services/confession_service.dart';
import '../core/services/notification_router.dart';
import '../core/services/notification_service.dart';
import '../core/services/storage_service.dart';
import '../core/theme/app_palette.dart';
import '../core/theme/app_typography.dart';
import '../core/widgets/sacred_animations.dart';
import '../providers/audio_provider.dart';
import 'books/scripture_library_hub_view.dart';
import 'home/home_dashboard_view.dart';
import 'hymns/hymns_library_view.dart';
import 'liturgical/liturgical_hub_view.dart';
import 'spiritual_tracker/spiritual_tracker_view.dart';

/// Main 4-Tab App Shell featuring a Floating Frosted Glass Navigation Pill
/// («ليالي السماء» — Concept #2) with luminous active highlight and Haptic feedback.
class MainNavigationShell extends StatefulWidget {
  const MainNavigationShell({super.key});

  @override
  State<MainNavigationShell> createState() => _MainNavigationShellState();
}

class _MainNavigationShellState extends State<MainNavigationShell> {
  int _currentIndex = 0;
  final ValueNotifier<int> _liturgicalSubTab = ValueNotifier<int>(0);
  final ValueNotifier<int> _librarySubTab = ValueNotifier<int>(0);

  @override
  void initState() {
    super.initState();
    if (StorageService().isPriestRole()) {
      ConfessionService().startPriestRealtimeAlertListener();
    }
    NotificationService.onNotificationTapped = _handleNotificationPayload;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final pending = NotificationService.consumePendingPayload();
      if (pending != null && mounted) {
        _handleNotificationPayload(pending);
      }
    });
  }

  void _handleNotificationPayload(String payload) {
    if (!mounted) return;
    NotificationRouter.handlePayload(
      context,
      payload,
      onSelectTab: (tab) => _navigateToTab(tab),
      isPriestShell: false,
    );
  }

  @override
  void dispose() {
    if (NotificationService.onNotificationTapped == _handleNotificationPayload) {
      NotificationService.onNotificationTapped = null;
    }
    NotificationService.onPrayerNotificationTapped = null;
    ConfessionService().stopPriestRealtimeAlertListener();
    _liturgicalSubTab.dispose();
    _librarySubTab.dispose();
    super.dispose();
  }

  void _navigateToTab(int index, {int? subTab}) {
    HapticFeedback.selectionClick();
    final clamped = index.clamp(0, 4);
    if (clamped == 1 && subTab != null) {
      _liturgicalSubTab.value = subTab.clamp(0, 3);
    } else if (clamped == 2 && subTab != null) {
      _librarySubTab.value = subTab.clamp(0, 3);
    }
    setState(() => _currentIndex = clamped);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final screens = [
      HomeDashboardView(
        onNavigateTab: (tab, {int? subTab}) =>
            _navigateToTab(tab, subTab: subTab),
      ),
      LiturgicalHubView(externalTabNotifier: _liturgicalSubTab),
      ScriptureLibraryHubView(externalTabNotifier: _librarySubTab),
      const HymnsLibraryView(),
      const SpiritualTrackerView(embeddedInShell: true),
    ];

    return Scaffold(
      backgroundColor: p.canvas,
      extendBody: true,
      body: SacredAnimatedTabStage(
        currentIndex: _currentIndex,
        children: screens,
      ),
      bottomNavigationBar: Consumer<AudioProvider>(
        builder: (context, audioProv, _) {
          final isAudioPlaying = audioProv.isPlaying;
          return SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Center(
                heightFactor: 1.0,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 540),
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(32),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black
                              .withValues(alpha: p.isDark ? 0.48 : 0.14),
                          blurRadius: 24,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(32),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                        child: Container(
                          height: 68,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: p.isDark
                                ? const Color(0xFF111B31)
                                    .withValues(alpha: 0.84)
                                : p.surface.withValues(alpha: 0.90),
                            borderRadius: BorderRadius.circular(32),
                            border: Border.all(
                              color: p.isDark
                                  ? Colors.white.withValues(alpha: 0.14)
                                  : p.goldBorder.withValues(alpha: 0.65),
                              width: 1.05,
                            ),
                          ),
                          child: Row(
                            children: [
                              _buildNavTab(
                                p: p,
                                index: 0,
                                icon: Icons.home_outlined,
                                activeIcon: Icons.home_rounded,
                                label: 'يومي',
                              ),
                              _buildNavTab(
                                p: p,
                                index: 1,
                                icon: Icons.church_outlined,
                                activeIcon: Icons.church_rounded,
                                label: 'صلواتي',
                              ),
                              _buildNavTab(
                                p: p,
                                index: 2,
                                icon: Icons.menu_book_outlined,
                                activeIcon: Icons.menu_book_rounded,
                                label: 'الكتاب',
                              ),
                              _buildNavTab(
                                p: p,
                                index: 3,
                                icon: Icons.music_note_outlined,
                                activeIcon: Icons.graphic_eq_rounded,
                                label: 'الألحان',
                                liveDot: isAudioPlaying,
                              ),
                              _buildNavTab(
                                p: p,
                                index: 4,
                                icon: Icons.edit_note_outlined,
                                activeIcon: Icons.edit_note_rounded,
                                label: 'نوتتي',
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildNavTab({
    required AppPalette p,
    required int index,
    required IconData icon,
    required IconData activeIcon,
    required String label,
    bool liveDot = false,
  }) {
    final selected = _currentIndex == index;
    final activeColor = p.gold;

    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _navigateToTab(index),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
          margin: const EdgeInsets.symmetric(horizontal: 2),
          decoration: BoxDecoration(
            color: selected
                ? p.gold.withValues(alpha: p.isDark ? 0.17 : 0.14)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(24),
            border: selected
                ? Border.all(
                    color: p.gold.withValues(alpha: p.isDark ? 0.42 : 0.38),
                    width: 1,
                  )
                : null,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  AnimatedScale(
                    scale: selected ? 1.08 : 1.0,
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutBack,
                    child: Icon(
                      selected ? activeIcon : icon,
                      size: 22,
                      color: selected ? activeColor : p.inkMuted,
                    ),
                  ),
                  if (liveDot)
                    Positioned(
                      top: -2,
                      left: -4,
                      child: Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: p.crimson,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.ui(
                  fontSize: 11,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected ? activeColor : p.inkMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
