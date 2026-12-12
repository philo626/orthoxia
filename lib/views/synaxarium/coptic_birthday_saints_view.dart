import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:share_plus/share_plus.dart';
import '../../core/services/coptic_calendar_service.dart';
import '../../core/services/firebase_service.dart';
import '../../core/services/notification_service.dart';
import '../../core/services/patron_saint_service.dart';
import '../../core/services/storage_service.dart';
import '../../core/theme/app_palette.dart';
import '../../core/widgets/blessing_poster_studio_sheet.dart';
import '../../core/widgets/coptic_cross.dart';
import '../../core/widgets/luxe_widgets.dart';
import '../../core/widgets/sacred_section_banner.dart';
import '../../core/widgets/saint_icon_avatar.dart';

/// «اتولدت إمتى؟ — قديسين يوم ميلادك القبطي»
/// Converts any Gregorian birthday to its exact Coptic birth date (day, month, year AM),
/// shows the liturgical season, weekday born, countdown to the next Coptic birthday,
/// and lists all Saints, Martyrs & Synaxarium commemorations on that exact Coptic day
/// with expandable biographies, Neo-Coptic icons, 1-tap "اختر شفيعي", and shareable poster!
class CopticBirthdaySaintsView extends StatefulWidget {
  final DateTime? initialBirthDate;

  const CopticBirthdaySaintsView({super.key, this.initialBirthDate});

  @override
  State<CopticBirthdaySaintsView> createState() =>
      _CopticBirthdaySaintsViewState();
}

class _CopticBirthdaySaintsViewState extends State<CopticBirthdaySaintsView> {
  static const List<String> _arMonths = [
    'يناير',
    'فبراير',
    'مارس',
    'أبريل',
    'مايو',
    'يونيو',
    'يوليو',
    'أغسطس',
    'سبتمبر',
    'أكتوبر',
    'نوفمبر',
    'ديسمبر',
  ];

  static const List<String> _arWeekdays = [
    'الاثنين',
    'الثلاثاء',
    'الأربعاء',
    'الخميس',
    'الجمعة',
    'السبت',
    'الأحد',
  ];

  final StorageService _storage = StorageService();
  bool _isLoading = true;
  late int _selectedDay;
  late int _selectedMonth;
  late int _selectedYear;
  bool _hasSelectedDate = false;
  bool _isSavedAsMine = false;
  final Set<int> _expandedIndices = {0};
  List<Map<String, String>> _familyBirthdays = [];

  @override
  void initState() {
    super.initState();
    _initSelectedDate();
    _familyBirthdays = _storage.getSavedFamilyBirthdays();
    _loadData();
  }

  void _initSelectedDate() {
    DateTime? initial = widget.initialBirthDate;
    if (initial == null) {
      final savedIso = _storage.getUserBirthDateIso();
      if (savedIso.isNotEmpty) {
        initial = DateTime.tryParse(savedIso);
        if (initial != null) {
          _isSavedAsMine = true;
        }
      }
    }
    if (initial != null) {
      _selectedYear = initial.year.clamp(1925, DateTime.now().year);
      _selectedMonth = initial.month.clamp(1, 12);
      _selectedDay = initial.day.clamp(1, _daysInMonth(_selectedYear, _selectedMonth));
      _hasSelectedDate = true;
    } else {
      _selectedYear = 2000;
      _selectedMonth = 1;
      _selectedDay = 7;
      _hasSelectedDate = false;
    }
  }

  Future<void> _loadData() async {
    await CopticCalendarService.ensureLectionaryLoaded();
    await PatronSaintService.ensureLoaded();
    if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  int _daysInMonth(int year, int month) {
    if (month == 2) {
      return CopticCalendarService.isGregorianLeapYear(year) ? 29 : 28;
    }
    const shortMonths = {4, 6, 9, 11};
    return shortMonths.contains(month) ? 30 : 31;
  }

  DateTime get _selectedDate =>
      DateTime(_selectedYear, _selectedMonth, _selectedDay);

  String _formatGregorianAr(DateTime dt) {
    final wd = _arWeekdays[(dt.weekday - 1).clamp(0, 6)];
    final m = _arMonths[(dt.month - 1).clamp(0, 11)];
    return 'يوم $wd ${dt.day} $m ${dt.year}';
  }

  String _toWesternDigits(String s) {
    const ar = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
    var out = s;
    for (int i = 0; i < ar.length; i++) {
      out = out.replaceAll(ar[i], '$i');
    }
    return out;
  }

  PatronSaintProfile? _matchSaintProfile({
    required int copticMonth,
    required int copticDay,
    required int eventIndex,
    required String eventTitle,
  }) {
    final all = PatronSaintService.saints;
    final exactSynId = 'syn_$copticMonth-${copticDay}_$eventIndex';
    for (final s in all) {
      if (s.id == exactSynId) return s;
    }
    final cleanTitle = eventTitle
        .replaceFirst(RegExp(r'^(نياحة|استشهاد|إستشهاد|تذكار|تعييد|ميلاد)\s+'), '')
        .trim();
    final monthName = CopticCalendarService.copticMonths[(copticMonth - 1).clamp(0, 12)];
    final dayToken = '$copticDay $monthName';

    for (final s in all) {
      if (s.name == cleanTitle ||
          (cleanTitle.length >= 6 &&
              (s.name.contains(cleanTitle) || cleanTitle.contains(s.shortName)))) {
        return s;
      }
    }
    for (final s in all) {
      final normFeast = _toWesternDigits(s.feastDate);
      if (normFeast.contains(dayToken) &&
          (eventTitle.contains(s.shortName) ||
              s.name.contains(cleanTitle.split(' ').first))) {
        return s;
      }
    }
    return null;
  }

  Future<void> _saveAsMyBirthday() async {
    HapticFeedback.mediumImpact();
    final iso =
        '${_selectedYear.toString().padLeft(4, '0')}-${_selectedMonth.toString().padLeft(2, '0')}-${_selectedDay.toString().padLeft(2, '0')}';
    await _storage.setUserBirthDateIso(iso);
    await NotificationService().syncScheduledNotifications();
    if (!mounted) return;
    setState(() {
      _hasSelectedDate = true;
      _isSavedAsMine = true;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'تم حفظ تاريخ ميلادك وهنبعتلك تهنئة في عيد ميلادك القبطي ✨',
          style: GoogleFonts.cairo(fontSize: 13),
        ),
      ),
    );
  }

  Future<void> _promptSaveFamilyBirthday() async {
    HapticFeedback.selectionClick();
    final p = context.palette;
    final nameCtrl = TextEditingController();
    final iso =
        '${_selectedYear.toString().padLeft(4, '0')}-${_selectedMonth.toString().padLeft(2, '0')}-${_selectedDay.toString().padLeft(2, '0')}';

    final pickedName = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: p.surface,
        title: Text(
          'حفظ في أعياد العيلة والأصحاب',
          style: GoogleFonts.amiri(
            fontSize: 21,
            fontWeight: FontWeight.bold,
            color: p.ink,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'التاريخ المختار: $_selectedDay ${_arMonths[_selectedMonth - 1]} $_selectedYear',
              style: GoogleFonts.cairo(fontSize: 12, color: p.accent, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: nameCtrl,
              autofocus: true,
              style: GoogleFonts.cairo(color: p.ink, fontSize: 14),
              decoration: InputDecoration(
                hintText: 'اكتب الاسم (مثال: ماما، بابا، مينا...)',
                hintStyle: GoogleFonts.cairo(color: p.inkMuted, fontSize: 12.5),
                filled: true,
                fillColor: p.surfaceSubtle,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onSubmitted: (v) => Navigator.pop(ctx, v.trim()),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('إلغاء', style: GoogleFonts.cairo(color: p.inkMuted)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, nameCtrl.text.trim()),
            child: Text('حفظ', style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
    nameCtrl.dispose();
    if (pickedName == null || pickedName.isEmpty) return;

    final updated = List<Map<String, String>>.from(_familyBirthdays)
      ..removeWhere((e) => e['name'] == pickedName)
      ..insert(0, {'name': pickedName, 'iso': iso});
    await _storage.saveFamilyBirthdays(updated);
    if (!mounted) return;
    setState(() {
      _familyBirthdays = updated;
      _hasSelectedDate = true;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'تم حفظ عيد ميلاد «$pickedName» في قائمتك ✨',
          style: GoogleFonts.cairo(fontSize: 12.5),
        ),
      ),
    );
  }

  Future<void> _deleteFamilyBirthday(int idx) async {
    HapticFeedback.selectionClick();
    final updated = List<Map<String, String>>.from(_familyBirthdays)..removeAt(idx);
    await _storage.saveFamilyBirthdays(updated);
    if (mounted) setState(() => _familyBirthdays = updated);
  }

  void _selectFamilyBirthday(Map<String, String> entry) {
    final dt = DateTime.tryParse(entry['iso'] ?? '');
    if (dt == null) return;
    HapticFeedback.selectionClick();
    setState(() {
      _selectedYear = dt.year.clamp(1925, DateTime.now().year);
      _selectedMonth = dt.month.clamp(1, 12);
      _selectedDay = dt.day.clamp(1, _daysInMonth(_selectedYear, _selectedMonth));
      _hasSelectedDate = true;
      _isSavedAsMine = false;
      _expandedIndices
        ..clear()
        ..add(0);
    });
  }

  Future<void> _pickWithCalendarDialog() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(1925, 1, 1),
      lastDate: DateTime(now.year, now.month, now.day),
      helpText: 'اختار تاريخ ميلادك الميلادي',
      cancelText: 'إلغاء',
      confirmText: 'اعرف قديسين يومي',
    );
    if (picked == null || !mounted) return;
    HapticFeedback.selectionClick();
    setState(() {
      _selectedYear = picked.year;
      _selectedMonth = picked.month;
      _selectedDay = picked.day;
      _hasSelectedDate = true;
      _isSavedAsMine = false;
      _expandedIndices
        ..clear()
        ..add(0);
    });
  }

  Future<void> _chooseAsPatronSaint(PatronSaintProfile saint) async {
    HapticFeedback.mediumImpact();
    await _storage.setPatronSaintId(saint.id);
    await FirebaseService().syncPublicProfile(
      displayName: _storage.getUserName(),
      patronSaintId: saint.id,
    );
    await NotificationService().syncScheduledNotifications();
    if (!mounted) return;
    setState(() {});
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'تم اختيار «${saint.shortName}» شفيعاً شخصياً لك ✝',
          style: GoogleFonts.cairo(fontSize: 13),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final currentYear = DateTime.now().year;
    final maxDays = _daysInMonth(_selectedYear, _selectedMonth);
    if (_selectedDay > maxDays) {
      _selectedDay = maxDays;
    }

    final birthDate = _selectedDate;
    final copticBirth = CopticCalendarService.fromGregorian(birthDate);

    // Combine ALL Synaxarium saints on this Coptic day + any curated saint on this day
    // so 100% of all ~900+ ancient & contemporary saints are included!
    final List<Map<String, dynamic>> events = [];
    if (_hasSelectedDate) {
      final synEvents = CopticCalendarService.getSynaxariumEventsForDate(
        copticBirth.month,
        copticBirth.day,
      );
      events.addAll(synEvents);
      final curatedOnDay = PatronSaintService.getCuratedSaintsOnCopticDay(
        copticBirth.month,
        copticBirth.day,
      );
      for (final cs in curatedOnDay) {
        final shortToken = cs.shortName.split(' ').last;
        final alreadyIncluded = events.any((e) {
          final t = '${e['title'] ?? ''}';
          return t.contains(cs.shortName) ||
              (shortToken.length >= 4 && t.contains(shortToken));
        });
        if (!alreadyIncluded) {
          events.add({
            'title': 'تذكار ${cs.name}',
            'text': cs.biography.isNotEmpty
                ? cs.biography
                : '${cs.title}\n\n${cs.quotes.isNotEmpty ? cs.quotes.first.quote : ''}\n${cs.intercessionPrayer}',
            'category_name': cs.category,
            'date': '${copticBirth.day} ${copticBirth.monthName}',
            'matched_saint_id': cs.id,
          });
        }
      }
    }

    final exactBirthdays = _hasSelectedDate
        ? PatronSaintService.getDocumentedBirthdaysOnDate(
            gregorianMonth: birthDate.month,
            gregorianDay: birthDate.day,
            copticMonth: copticBirth.month,
            copticDay: copticBirth.day,
          )
        : const <Map<String, dynamic>>[];

    final nextCopticBday = CopticCalendarService.nextGregorianOccurrence(
      copticBirth.month,
      copticBirth.day,
    );
    final todayUtc = DateTime.utc(
      DateTime.now().year,
      DateTime.now().month,
      DateTime.now().day,
    );
    final nextUtc = DateTime.utc(
      nextCopticBday.year,
      nextCopticBday.month,
      nextCopticBday.day,
    );
    final daysUntilCopticBday = nextUtc.difference(todayUtc).inDays;
    final currentPatronId = _storage.getPatronSaintId();

    return Scaffold(
      backgroundColor: p.canvas,
      appBar: AppBar(
        backgroundColor: p.canvas,
        elevation: 0,
        centerTitle: true,
        title: Text(
          'اتولدت إمتى؟',
          style: GoogleFonts.amiri(
            fontSize: 23,
            fontWeight: FontWeight.bold,
            color: p.ink,
          ),
        ),
        actions: [
          if (_hasSelectedDate && events.isNotEmpty)
            IconButton(
              tooltip: 'مشاركة كارت يوم ميلادك القبطي',
              icon: Icon(Icons.ios_share_rounded, color: p.gold, size: 20),
              onPressed: () => _openBirthdayPoster(
                copticBirth: copticBirth,
                birthDate: birthDate,
                events: events,
              ),
            ),
        ],
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator(color: p.gold))
          : ListView(
              padding: const EdgeInsets.fromLTRB(18, 6, 18, 44),
              children: [
                const SacredSectionBanner(
                  imageAsset: 'assets/images/banner_coptic_birthday.jpg',
                  title: 'شفعاء يوم ميلادك القبطي',
                  subtitle: 'اكتشف تاريخ ميلادك بالتقويم القبطي والقديسين المتعيد لهم في يومك',
                  badge: 'تقويم الشهداء',
                  height: 100,
                  margin: EdgeInsets.only(bottom: 14),
                ),
                // 1. Warm Sanctuary Intro + Birthday Picker Card
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: p.surface,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: p.goldBorder),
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
                              borderRadius: BorderRadius.circular(13),
                              border: Border.all(color: p.goldBorder),
                            ),
                            child: Icon(
                              Icons.cake_rounded,
                              color: p.gold,
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'اكتشف قديسين يوم ميلادك القبطي',
                                  style: GoogleFonts.amiri(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                    color: p.ink,
                                    height: 1.25,
                                  ),
                                ),
                                Text(
                                  'اكتب تاريخ ميلادك الميلادي عشان تعرف يومك القبطي وقديسين السنكسار في نفس اليوم',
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
                      const SizedBox(height: 16),

                      // Clean 3-Column Day / Month / Year Dropdowns
                      Row(
                        children: [
                          Expanded(
                            flex: 2,
                            child: _dropdownBox<int>(
                              p: p,
                              label: 'اليوم',
                              value: _selectedDay,
                              items: List.generate(
                                maxDays,
                                (i) => DropdownMenuItem(
                                  value: i + 1,
                                  child: Text('${i + 1}'),
                                ),
                              ),
                              onChanged: (v) {
                                if (v == null) return;
                                setState(() {
                                  _selectedDay = v;
                                  _hasSelectedDate = true;
                                  _isSavedAsMine = false;
                                  _expandedIndices
                                    ..clear()
                                    ..add(0);
                                });
                              },
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            flex: 3,
                            child: _dropdownBox<int>(
                              p: p,
                              label: 'الشهر',
                              value: _selectedMonth,
                              items: List.generate(
                                12,
                                (i) => DropdownMenuItem(
                                  value: i + 1,
                                  child: Text(
                                    '${i + 1} - ${_arMonths[i]}',
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ),
                              onChanged: (v) {
                                if (v == null) return;
                                setState(() {
                                  _selectedMonth = v;
                                  final maxD = _daysInMonth(_selectedYear, v);
                                  if (_selectedDay > maxD) _selectedDay = maxD;
                                  _hasSelectedDate = true;
                                  _isSavedAsMine = false;
                                  _expandedIndices
                                    ..clear()
                                    ..add(0);
                                });
                              },
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            flex: 3,
                            child: _dropdownBox<int>(
                              p: p,
                              label: 'السنة',
                              value: _selectedYear,
                              items: List.generate(
                                currentYear - 1925 + 1,
                                (i) {
                                  final y = currentYear - i;
                                  return DropdownMenuItem(
                                    value: y,
                                    child: Text('$y'),
                                  );
                                },
                              ),
                              onChanged: (v) {
                                if (v == null) return;
                                setState(() {
                                  _selectedYear = v;
                                  final maxD = _daysInMonth(v, _selectedMonth);
                                  if (_selectedDay > maxD) _selectedDay = maxD;
                                  _hasSelectedDate = true;
                                  _isSavedAsMine = false;
                                  _expandedIndices
                                    ..clear()
                                    ..add(0);
                                });
                              },
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 12),

                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: () {
                                HapticFeedback.lightImpact();
                                setState(() {
                                  _hasSelectedDate = true;
                                  _expandedIndices
                                    ..clear()
                                    ..add(0);
                                });
                              },
                              icon: const Icon(Icons.auto_awesome_rounded, size: 17),
                              label: Text(
                                _hasSelectedDate
                                    ? 'عرض قديسين هذا اليوم'
                                    : 'اعرف قديسين يوم ميلادي',
                                style: GoogleFonts.cairo(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          LuxeCircleButton(
                            icon: Icons.calendar_month_rounded,
                            size: 44,
                            tooltip: 'اختيار من النتيجة',
                            onTap: _pickWithCalendarDialog,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // Family & Friends Saved Birthdays Strip («أعياد العيلة والأصحاب»)
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
                  decoration: BoxDecoration(
                    color: p.surface,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: p.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.family_restroom_rounded, size: 17, color: p.gold),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'أعياد العيلة والأصحاب',
                              style: GoogleFonts.cairo(
                                fontSize: 12.5,
                                fontWeight: FontWeight.bold,
                                color: p.ink,
                              ),
                            ),
                          ),
                          TextButton.icon(
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            onPressed: _promptSaveFamilyBirthday,
                            icon: Icon(Icons.person_add_alt_1_rounded, size: 15, color: p.accent),
                            label: Text(
                              'احفظ هذا التاريخ',
                              style: GoogleFonts.cairo(
                                fontSize: 11.5,
                                fontWeight: FontWeight.bold,
                                color: p.accent,
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (_familyBirthdays.isEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            'احفظ تواريخ ميلاد أسرتك وأصحابك هنا عشان تفتح قديسين يوم ميلادهم بلمسة واحدة.',
                            style: GoogleFonts.cairo(fontSize: 11, color: p.inkMuted),
                          ),
                        )
                      else ...[
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: List.generate(_familyBirthdays.length, (i) {
                            final item = _familyBirthdays[i];
                            return InputChip(
                              backgroundColor: p.goldSoft,
                              side: BorderSide(color: p.goldBorder),
                              label: Text(
                                '${item['name']}',
                                style: GoogleFonts.cairo(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.bold,
                                  color: p.ink,
                                ),
                              ),
                              onPressed: () => _selectFamilyBirthday(item),
                              deleteIcon: Icon(Icons.close_rounded, size: 15, color: p.inkMuted),
                              onDeleted: () => _deleteFamilyBirthday(i),
                            );
                          }),
                        ),
                      ],
                    ],
                  ),
                ),

                if (_hasSelectedDate) ...[
                  const SizedBox(height: 16),

                  // 2. Royal Coptic Birth Certificate Hero Card
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topRight,
                        end: Alignment.bottomLeft,
                        colors: p.isDark
                            ? const [Color(0xFF2B2114), Color(0xFF17130E)]
                            : [p.goldSoft, p.surface],
                      ),
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: p.gold, width: 1.2),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            CopticCross(size: 18, color: p.gold),
                            const SizedBox(width: 8),
                            Text(
                              'تاريخ ميلادك في التقويم القبطي',
                              style: GoogleFonts.cairo(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: p.gold,
                              ),
                            ),
                            const SizedBox(width: 8),
                            CopticCross(size: 18, color: p.gold),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${copticBirth.day} ${copticBirth.monthName} ${copticBirth.year} للشهداء',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.amiri(
                            fontSize: 30,
                            fontWeight: FontWeight.bold,
                            color: p.ink,
                            height: 1.25,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _formatGregorianAr(birthDate),
                          textAlign: TextAlign.center,
                          style: GoogleFonts.cairo(
                            fontSize: 13,
                            color: p.inkSecondary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          alignment: WrapAlignment.center,
                          children: [
                            _metaChip(
                              p,
                              Icons.church_rounded,
                              copticBirth.seasonName,
                            ),
                            _metaChip(
                              p,
                              Icons.event_available_rounded,
                              daysUntilCopticBday == 0
                                  ? 'النهاردة عيد ميلادك القبطي! كل سنة وأنت طيب 🎉'
                                  : 'عيد ميلادك القبطي الجاي: ${nextCopticBday.day} ${_arMonths[nextCopticBday.month - 1]} (باقي $daysUntilCopticBday يوم)',
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: _saveAsMyBirthday,
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: p.gold,
                                  side: BorderSide(color: p.goldBorder),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(13),
                                  ),
                                ),
                                icon: Icon(
                                  _isSavedAsMine
                                      ? Icons.bookmark_added_rounded
                                      : Icons.bookmark_add_outlined,
                                  size: 17,
                                ),
                                label: Text(
                                  _isSavedAsMine
                                      ? 'محفوظ كتاريخ ميلادي ✓'
                                      : 'احفظ تاريخ ميلادي',
                                  style: GoogleFonts.cairo(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: ElevatedButton.icon(
                                onPressed: () => _openBirthdayPoster(
                                  copticBirth: copticBirth,
                                  birthDate: birthDate,
                                  events: events,
                                ),
                                icon: const Icon(Icons.share_rounded, size: 17),
                                label: Text(
                                  'شارك كارت ميلادك',
                                  style: GoogleFonts.cairo(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 18),

                  // 2.5 Special Golden Card when user shares an exact documented EARTHLY BIRTHDAY with a Saint!
                  if (exactBirthdays.isNotEmpty) ...[
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: p.goldSoft,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: p.gold, width: 1.4),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.auto_awesome_rounded,
                                  color: p.gold, size: 20),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'اتولدت في نفس يوم ميلاد بالظبط!',
                                  style: GoogleFonts.amiri(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                    color: p.ink,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          for (final bItem in exactBirthdays) ...[
                            Builder(
                              builder: (_) {
                                final sId = '${bItem['saintId'] ?? ''}';
                                final saintProf =
                                    PatronSaintService.getSaintById(sId);
                                final img =
                                    PatronSaintService.getImageUrlForSaint(
                                        saintProf);
                                final isCur = saintProf.id == currentPatronId;
                                return Container(
                                  margin: const EdgeInsets.only(bottom: 8),
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: p.surface,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(color: p.goldBorder),
                                  ),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      SaintIconAvatar(
                                        imageUrl: img,
                                        size: 52,
                                        shape: SaintAvatarShape.arch,
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              '${bItem['name']}',
                                              style: GoogleFonts.amiri(
                                                fontSize: 18.5,
                                                fontWeight: FontWeight.bold,
                                                color: p.ink,
                                              ),
                                            ),
                                            Text(
                                              'تاريخ الميلاد: ${bItem['birthLabel']}',
                                              style: GoogleFonts.cairo(
                                                fontSize: 11,
                                                fontWeight: FontWeight.bold,
                                                color: p.gold,
                                              ),
                                            ),
                                            const SizedBox(height: 3),
                                            Text(
                                              '${bItem['note']}',
                                              style: GoogleFonts.cairo(
                                                fontSize: 11.5,
                                                color: p.inkSecondary,
                                                height: 1.45,
                                              ),
                                            ),
                                            const SizedBox(height: 8),
                                            OutlinedButton.icon(
                                              onPressed: isCur
                                                  ? null
                                                  : () => _chooseAsPatronSaint(
                                                      saintProf),
                                              style: OutlinedButton.styleFrom(
                                                foregroundColor: p.gold,
                                                side: BorderSide(
                                                    color: p.goldBorder),
                                                visualDensity:
                                                    VisualDensity.compact,
                                              ),
                                              icon: Icon(
                                                isCur
                                                    ? Icons.check_circle_rounded
                                                    : Icons.favorite_rounded,
                                                size: 15,
                                              ),
                                              label: Text(
                                                isCur
                                                    ? 'شفيعي الحالي ✓'
                                                    : 'اختاره شفيعي الشخصي',
                                                style: GoogleFonts.cairo(
                                                  fontSize: 11.5,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                  ],

                  // 3. Saints & Commemorations Section Header
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'قديسين وتذكارات يوم ${copticBirth.day} ${copticBirth.monthName} (${events.length})',
                          style: GoogleFonts.amiri(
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
                    'شامل كل قديسي السنكسار القبطي (٣٦٦ يوم • ٨٨٧+ قديس وشهيد) وكل القديسين المعاصرين في نفس يوم ميلادك القبطي (اضغط على أي قديس لقراءة سيرته الكاملة):',
                    style: GoogleFonts.cairo(
                      fontSize: 11.5,
                      color: p.inkMuted,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 12),

                  // 4. Saint Cards
                  for (int i = 0; i < events.length; i++)
                    _buildSaintEventCard(
                      p: p,
                      event: events[i],
                      index: i,
                      copticBirth: copticBirth,
                      matchedSaint: events[i]['matched_saint_id'] != null
                          ? PatronSaintService.getSaintById(
                              '${events[i]['matched_saint_id']}',
                            )
                          : _matchSaintProfile(
                              copticMonth: copticBirth.month,
                              copticDay: copticBirth.day,
                              eventIndex: i,
                              eventTitle: '${events[i]['title'] ?? ''}',
                            ),
                      currentPatronId: currentPatronId,
                    ),
                ] else ...[
                  const SizedBox(height: 24),
                  Container(
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      color: p.surfaceSubtle,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: p.border),
                    ),
                    child: Column(
                      children: [
                        CopticCross(size: 32, color: p.gold),
                        const SizedBox(height: 12),
                        Text(
                          'كل يوم في السنة القبطية له قديسين وشفعاء في السماء',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.amiri(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: p.ink,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'اختار يوم وشهر وسنة ميلادك فوق واضغط «اعرف قديسين يوم ميلادي»، وهيظهرلك فوراً تاريخك القبطي بالظبط وسِيَر القديسين في يومك.',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.cairo(
                            fontSize: 12.5,
                            color: p.inkSecondary,
                            height: 1.6,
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

  Widget _dropdownBox<T>({
    required AppPalette p,
    required String label,
    required T value,
    required List<DropdownMenuItem<T>> items,
    required ValueChanged<T?> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.cairo(
            fontSize: 11,
            fontWeight: FontWeight.bold,
            color: p.inkMuted,
          ),
        ),
        const SizedBox(height: 4),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: p.surfaceSubtle,
            borderRadius: BorderRadius.circular(13),
            border: Border.all(color: p.border),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<T>(
              value: value,
              isExpanded: true,
              dropdownColor: p.surface,
              style: GoogleFonts.cairo(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: p.ink,
              ),
              items: items,
              onChanged: onChanged,
            ),
          ),
        ),
      ],
    );
  }

  Widget _metaChip(AppPalette p, IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: p.surface.withValues(alpha: 0.78),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: p.goldBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: p.gold),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              style: GoogleFonts.cairo(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: p.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSaintEventCard({
    required AppPalette p,
    required Map<String, dynamic> event,
    required int index,
    required CopticDate copticBirth,
    required PatronSaintProfile? matchedSaint,
    required String currentPatronId,
  }) {
    final title = '${event['title'] ?? ''}'.trim();
    final body = '${event['text'] ?? ''}'.trim();
    final catName = '${event['category_name'] ?? 'السنكسار القبطي'}';
    final isExpanded = _expandedIndices.contains(index);
    final isCurrentPatron =
        matchedSaint != null && matchedSaint.id == currentPatronId;
    final imgUrl = matchedSaint != null
        ? PatronSaintService.getImageUrlForSaint(matchedSaint)
        : '';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isCurrentPatron ? p.gold : p.border,
          width: isCurrentPatron ? 1.5 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: () {
              HapticFeedback.selectionClick();
              setState(() {
                if (isExpanded) {
                  _expandedIndices.remove(index);
                } else {
                  _expandedIndices.add(index);
                }
              });
            },
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (imgUrl.isNotEmpty)
                    SaintIconAvatar(
                      imageUrl: imgUrl,
                      size: 50,
                      shape: SaintAvatarShape.arch,
                    )
                  else
                    Container(
                      width: 46,
                      height: 46,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: p.goldSoft,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: p.goldBorder),
                      ),
                      child: CopticCross(size: 20, color: p.gold),
                    ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: p.goldSoft,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            catName,
                            style: GoogleFonts.cairo(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: p.gold,
                            ),
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          title,
                          style: GoogleFonts.amiri(
                            fontSize: 18.5,
                            fontWeight: FontWeight.bold,
                            color: p.ink,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    isExpanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    color: p.inkMuted,
                  ),
                ],
              ),
            ),
          ),
          if (isExpanded) ...[
            Divider(height: 1, color: p.border),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SelectableText(
                    body,
                    style: GoogleFonts.amiri(
                      fontSize: 17.5,
                      height: 1.85,
                      color: p.ink,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      if (matchedSaint != null)
                        ElevatedButton.icon(
                          onPressed: isCurrentPatron
                              ? null
                              : () => _chooseAsPatronSaint(matchedSaint),
                          icon: Icon(
                            isCurrentPatron
                                ? Icons.check_circle_rounded
                                : Icons.favorite_rounded,
                            size: 16,
                          ),
                          label: Text(
                            isCurrentPatron
                                ? 'شفيعي الشخصي الحالي ✓'
                                : 'اختاره شفيعي الشخصي',
                            style: GoogleFonts.cairo(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      OutlinedButton.icon(
                        onPressed: () {
                          SharePlus.instance.share(
                            ShareParams(
                              text:
                                  '✝ قديس يوم ميلادي القبطي (${copticBirth.day} ${copticBirth.monthName})\n$title\n\n$body\n\nمن تطبيق أرثوذكسيا',
                            ),
                          );
                        },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: p.ink,
                          side: BorderSide(color: p.border),
                        ),
                        icon: const Icon(Icons.share_outlined, size: 15),
                        label: Text(
                          'مشاركة السيرة',
                          style: GoogleFonts.cairo(fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  void _openBirthdayPoster({
    required CopticDate copticBirth,
    required DateTime birthDate,
    required List<Map<String, dynamic>> events,
  }) {
    final firstTitle = events.isNotEmpty
        ? '${events.first['title'] ?? ''}'.trim()
        : 'قديسي يوم ${copticBirth.day} ${copticBirth.monthName}';
    final extraCount = events.length > 1 ? ' (+${events.length - 1} تذكار آخر)' : '';
    BlessingPosterStudioSheet.show(
      context,
      title: 'تاريخ ميلادي القبطي: ${copticBirth.formatted}',
      bodyText: '$firstTitle$extraCount',
      reference: _formatGregorianAr(birthDate),
      footerPrayer:
          'بركة صلوات وشفاعات قديسي يوم ميلادي تكون معي دائماً. آمين.',
    );
  }
}
