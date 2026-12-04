import 'package:flutter/material.dart';
import '../../core/theme/app_palette.dart';
import '../../core/theme/app_typography.dart';
import 'church_resources_view.dart';
import 'prayer_wall_view.dart';
import 'trivia_game_view.dart';

class CommunityHubView extends StatelessWidget {
  const CommunityHubView({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        backgroundColor: p.canvas,
        appBar: AppBar(
          backgroundColor: p.canvas,
          foregroundColor: p.ink,
          elevation: 0,
          title: Text(
            'المجتمع والخدمة بين الكنائس',
            style: AppTypography.sacred(
              fontWeight: FontWeight.bold,
              fontSize: 22,
              color: p.ink,
            ),
          ),
          bottom: TabBar(
            labelColor: p.gold,
            unselectedLabelColor: p.inkMuted,
            indicatorColor: p.gold,
            indicatorWeight: 3,
            labelStyle:
                AppTypography.ui(fontWeight: FontWeight.bold, fontSize: 12.2),
            tabs: const [
              Tab(
                icon: Icon(Icons.handshake_rounded, size: 20),
                text: 'محتاجين / عندنا',
              ),
              Tab(
                icon: Icon(Icons.emoji_events_rounded, size: 20),
                text: 'المسابقات',
              ),
              Tab(
                icon: Icon(Icons.volunteer_activism_rounded, size: 20),
                text: 'حائط الصلوات',
              ),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            ChurchResourcesView(showAppBar: false),
            TriviaGameView(),
            PrayerWallView(),
          ],
        ),
      ),
    );
  }
}
