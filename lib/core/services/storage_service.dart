import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../../models/spiritual_tracker_model.dart';
import '../theme/app_theme.dart';
import 'encryption_service.dart';

class StorageService {
  static final StorageService _instance = StorageService._internal();
  factory StorageService() => _instance;
  StorageService._internal();

  SharedPreferences? _prefs;
  final EncryptionService _encryption = EncryptionService();

  Future<void> init() async {
    _prefs ??= await SharedPreferences.getInstance();
    await _encryption.init();
  }

  // Theme Preference (defaults to Warm Atmospheric Sanctuary Gold, 1-tap toggle to Daylight Parchment)
  AppThemeMode getThemeMode() {
    final modeStr = _prefs?.getString('theme_mode_v3') ?? 'darkGold';
    switch (modeStr) {
      case 'amoledChurch':
        return AppThemeMode.amoledChurch;
      case 'lightParchment':
        return AppThemeMode.lightParchment;
      case 'darkGold':
      default:
        return AppThemeMode.darkGold;
    }
  }

  Future<void> setThemeMode(AppThemeMode mode) async {
    await _prefs?.setString('theme_mode_v3', mode.name);
  }

  // Font Size Scale (1.0 default)
  double getFontSizeScale() {
    return _prefs?.getDouble('font_size_scale') ?? 1.0;
  }

  Future<void> setFontSizeScale(double scale) async {
    await _prefs?.setDouble('font_size_scale', scale);
  }

  // User Name & Title (user-entered, never hardcoded to a fake person!)
  String getUserName() {
    final name = (_prefs?.getString('user_name') ?? '').trim();
    if (name.isEmpty) {
      return 'صديق أرثوذكسيا';
    }
    return name;
  }

  bool hasCustomUserName() {
    final name = (_prefs?.getString('user_name') ?? '').trim();
    return name.isNotEmpty && name != 'صديق أرثوذكسيا';
  }

  Future<void> setUserName(String name) async {
    await _prefs?.setString('user_name', name.trim());
  }

  String getUserTitle() {
    final title = _prefs?.getString('user_title') ?? '';
    return title.trim().isEmpty ? 'أرثوذكسي في المسيح' : title.trim();
  }

  Future<void> setUserTitle(String title) async {
    await _prefs?.setString('user_title', title.trim());
  }

  // Personal Patron Saint (شفيعي الشخصي)
  String getPatronSaintId() {
    return _prefs?.getString('patron_saint_id') ?? 'virgin_mary';
  }

  Future<void> setPatronSaintId(String saintId) async {
    await _prefs?.setString('patron_saint_id', saintId);
  }

  // User Gregorian Birthday (for «اتولدت إمتى؟ — قديسين يوم ميلادك القبطي», 100% local)
  String getUserBirthDateIso() {
    return _prefs?.getString('user_birth_date_iso_v1') ?? '';
  }

  Future<void> setUserBirthDateIso(String isoDate) async {
    await _prefs?.setString('user_birth_date_iso_v1', isoDate.trim());
  }

  // Family & Friends Saved Birthdays ([{'name': 'ماما', 'iso': '1970-05-12'}], 100% local)
  List<Map<String, String>> getSavedFamilyBirthdays() {
    final raw = _prefs?.getString('saved_family_birthdays_v1');
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List;
      return list
          .whereType<Map>()
          .map((m) => {
                'name': '${m['name'] ?? ''}'.trim(),
                'iso': '${m['iso'] ?? ''}'.trim(),
              })
          .where((m) => m['name']!.isNotEmpty && m['iso']!.isNotEmpty)
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveFamilyBirthdays(List<Map<String, String>> entries) async {
    await _prefs?.setString('saved_family_birthdays_v1', jsonEncode(entries));
  }

  // Account Role ('member' = فرد من الشعب, 'priest' = أب كاهن)
  String getUserRole() => _prefs?.getString('user_role_v1') ?? 'member';
  bool isPriestRole() => getUserRole() == 'priest';
  Future<void> setUserRole(String role) async {
    await _prefs?.setString('user_role_v1', role == 'priest' ? 'priest' : 'member');
  }

  // Priest Local Profile Metadata (for instant sanctuary personalization & private code)
  String getPriestTitlePrefix() => _prefs?.getString('priest_title_prefix_v1') ?? 'القس';
  Future<void> setPriestTitlePrefix(String prefix) async =>
      await _prefs?.setString('priest_title_prefix_v1', prefix == 'القمص' ? 'القمص' : 'القس');

  String getPriestChurch() => _prefs?.getString('priest_church_v1') ?? '';
  Future<void> setPriestChurch(String church) async =>
      await _prefs?.setString('priest_church_v1', church.trim());

  String getPriestDiocese() => _prefs?.getString('priest_diocese_v1') ?? '';
  Future<void> setPriestDiocese(String diocese) async =>
      await _prefs?.setString('priest_diocese_v1', diocese.trim());

  String getLocalPriestCode() => _prefs?.getString('priest_private_code_v1') ?? '';
  Future<void> setLocalPriestCode(String code) async =>
      await _prefs?.setString('priest_private_code_v1', code.trim().toUpperCase());

  // Priest Private Encrypted Pastoral Stores (100% on-device AES-256, ZERO cloud!)
  String? getEncryptedAltarNamesJson() {
    final raw = _prefs?.getString('priest_altar_names_enc_v1');
    if (raw == null || raw.isEmpty) return null;
    try {
      return _encryption.decryptAes256(raw);
    } catch (_) {
      return null;
    }
  }

  Future<void> saveEncryptedAltarNamesJson(String plainJson) async {
    await _prefs?.setString(
      'priest_altar_names_enc_v1',
      _encryption.encryptAes256(plainJson),
    );
  }

  String? getEncryptedVisitationJson() {
    final raw = _prefs?.getString('priest_visitation_enc_v1');
    if (raw == null || raw.isEmpty) return null;
    try {
      return _encryption.decryptAes256(raw);
    } catch (_) {
      return null;
    }
  }

  Future<void> saveEncryptedVisitationJson(String plainJson) async {
    await _prefs?.setString(
      'priest_visitation_enc_v1',
      _encryption.encryptAes256(plainJson),
    );
  }

  String? getEncryptedSermonsJson() {
    final raw = _prefs?.getString('priest_sermons_enc_v1');
    if (raw == null || raw.isEmpty) return null;
    try {
      return _encryption.decryptAes256(raw);
    } catch (_) {
      return null;
    }
  }

  Future<void> saveEncryptedSermonsJson(String plainJson) async {
    await _prefs?.setString(
      'priest_sermons_enc_v1',
      _encryption.encryptAes256(plainJson),
    );
  }

  // Private Selected Father of Confession (stored privately on user's device & private user doc)
  String getConfessionFatherUid() => _prefs?.getString('confession_father_uid_v1') ?? '';
  String getConfessionFatherName() => _prefs?.getString('confession_father_name_v1') ?? '';
  String getConfessionFatherChurch() => _prefs?.getString('confession_father_church_v1') ?? '';
  String getConfessionFatherDiocese() => _prefs?.getString('confession_father_diocese_v1') ?? '';

  Future<void> setConfessionFather({
    required String uid,
    required String name,
    required String church,
    required String diocese,
  }) async {
    await _prefs?.setString('confession_father_uid_v1', uid.trim());
    await _prefs?.setString('confession_father_name_v1', name.trim());
    await _prefs?.setString('confession_father_church_v1', church.trim());
    await _prefs?.setString('confession_father_diocese_v1', diocese.trim());
  }

  Future<void> clearConfessionFather() async {
    await _prefs?.remove('confession_father_uid_v1');
    await _prefs?.remove('confession_father_name_v1');
    await _prefs?.remove('confession_father_church_v1');
    await _prefs?.remove('confession_father_diocese_v1');
  }

  // Priest Liturgical Bookmark («حفظ موضع القراءة جوه الكنيسة»)
  Map<String, String>? getPriestBookmark() {
    final raw = _prefs?.getString('priest_liturgical_bookmark_v1') ?? '';
    if (raw.isEmpty) return null;
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      return map.map((k, v) => MapEntry(k, '$v'));
    } catch (_) {
      return null;
    }
  }

  Future<void> savePriestBookmark({
    required String bookKey,
    required String title,
    required String note,
  }) async {
    await _prefs?.setString(
      'priest_liturgical_bookmark_v1',
      jsonEncode({'bookKey': bookKey, 'title': title, 'note': note}),
    );
  }

  // Daily Verse & Optional Family Prayer Notifications
  bool isNotificationPromptShown() => _prefs?.getBool('notif_prompt_shown') ?? false;
  Future<void> setNotificationPromptShown(bool val) async =>
      await _prefs?.setBool('notif_prompt_shown', val);

  bool isDailyVerseNotificationEnabled() =>
      _prefs?.getBool('daily_verse_notif_enabled') ?? false;
  Future<void> setDailyVerseNotificationEnabled(bool val) async =>
      await _prefs?.setBool('daily_verse_notif_enabled', val);

  int getDailyVerseHour() => _prefs?.getInt('daily_verse_hour') ?? 8;
  int getDailyVerseMinute() => _prefs?.getInt('daily_verse_minute') ?? 0;
  Future<void> setDailyVerseTime(int hour, int minute) async {
    await _prefs?.setInt('daily_verse_hour', hour);
    await _prefs?.setInt('daily_verse_minute', minute);
  }

  // Morning Coptic Day & Synaxarium / Fasting Briefing Notification
  bool isCopticMorningBriefingEnabled() =>
      _prefs?.getBool('coptic_morning_briefing_enabled_v1') ?? false;
  Future<void> setCopticMorningBriefingEnabled(bool val) async =>
      await _prefs?.setBool('coptic_morning_briefing_enabled_v1', val);

  int getCopticMorningHour() => _prefs?.getInt('coptic_morning_hour_v1') ?? 7;
  int getCopticMorningMinute() => _prefs?.getInt('coptic_morning_min_v1') ?? 30;
  Future<void> setCopticMorningTime(int hour, int minute) async {
    await _prefs?.setInt('coptic_morning_hour_v1', hour);
    await _prefs?.setInt('coptic_morning_min_v1', minute);
  }

  bool isFamilyPrayerReminderEnabled() =>
      _prefs?.getBool('family_prayer_notif_enabled') ?? false; // Strictly optional!
  Future<void> setFamilyPrayerReminderEnabled(bool val) async =>
      await _prefs?.setBool('family_prayer_notif_enabled', val);

  int getFamilyPrayerHour() => _prefs?.getInt('family_prayer_hour') ?? 21;
  int getFamilyPrayerMinute() => _prefs?.getInt('family_prayer_minute') ?? 0;
  Future<void> setFamilyPrayerTime(int hour, int minute) async {
    await _prefs?.setInt('family_prayer_hour', hour);
    await _prefs?.setInt('family_prayer_minute', minute);
  }

  // Personalized Prayer Alarms («يلا بينا نصلي يا [اسمك] — صلاة [الساعة]»)
  bool isPersonalizedPrayerAlarmOptIn() =>
      _prefs?.getBool('prayer_personal_name_opt_in_v1') ?? false;
  Future<void> setPersonalizedPrayerAlarmOptIn(bool val) async =>
      await _prefs?.setBool('prayer_personal_name_opt_in_v1', val);

  bool isPrayerVoiceGreetingEnabled() =>
      _prefs?.getBool('prayer_voice_greeting_v1') ?? false;
  Future<void> setPrayerVoiceGreetingEnabled(bool val) async =>
      await _prefs?.setBool('prayer_voice_greeting_v1', val);

  Map<String, ({int hour, int minute})> getCustomAgpeyaTimes() {
    final raw = _prefs?.getString('agpeya_custom_times_v1') ?? '';
    if (raw.isEmpty) return {};
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final out = <String, ({int hour, int minute})>{};
      decoded.forEach((key, val) {
        if (val is Map) {
          final h = (val['h'] as num?)?.toInt();
          final m = (val['m'] as num?)?.toInt();
          if (h != null && m != null && h >= 0 && h <= 23 && m >= 0 && m <= 59) {
            out[key] = (hour: h, minute: m);
          }
        }
      });
      return out;
    } catch (_) {
      return {};
    }
  }

  Future<void> setCustomAgpeyaTime(String hourId, int hour, int minute) async {
    final current = getCustomAgpeyaTimes();
    current[hourId] = (hour: hour.clamp(0, 23), minute: minute.clamp(0, 59));
    final map = <String, Map<String, int>>{};
    current.forEach((k, v) => map[k] = {'h': v.hour, 'm': v.minute});
    await _prefs?.setString('agpeya_custom_times_v1', jsonEncode(map));
  }

  /// Stable per-user offset (0..99) so every user gets their own varied daily Bible verse sequence.
  int getUserVerseSalt() {
    final existing = _prefs?.getInt('user_daily_verse_salt_v1');
    if (existing != null) return existing;
    final seed = (DateTime.now().microsecondsSinceEpoch ^ getUserName().hashCode).abs() % 100;
    _prefs?.setInt('user_daily_verse_salt_v1', seed);
    return seed;
  }

  /// User's customizable personal spiritual rule («قانوني اليومي البسيط» — 100% local).
  Map<String, dynamic>? getSpiritualRuleJson() {
    final raw = _prefs?.getString('spiritual_personal_rule_v1');
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      return decoded is Map<String, dynamic> ? decoded : null;
    } catch (_) {
      return null;
    }
  }

  Future<void> saveSpiritualRuleJson(Map<String, dynamic> rule) async {
    await _prefs?.setString('spiritual_personal_rule_v1', jsonEncode(rule));
  }

  // First-Launch Cinematic Christ Walkthrough Gate
  bool isWalkthroughCompleted() =>
      _prefs?.getBool('christ_walkthrough_v2_completed') ?? false;
  Future<void> setWalkthroughCompleted(bool val) async =>
      await _prefs?.setBool('christ_walkthrough_v2_completed', val);

  // Biometric Lock for Confession Notes
  bool isBiometricConfessionLockEnabled() =>
      _prefs?.getBool('biometric_lock_confession') ?? true;
  Future<void> setBiometricConfessionLockEnabled(bool val) async =>
      await _prefs?.setBool('biometric_lock_confession', val);

  // Guest Mode & Auth V2
  bool isGuestMode() {
    return _prefs?.getBool('is_guest_mode') ?? true;
  }

  Future<void> setGuestMode(bool isGuest) async {
    await _prefs?.setBool('is_guest_mode', isGuest);
  }

  bool isAuthV2Completed() {
    return _prefs?.getBool('auth_v2_completed') ?? false;
  }

  Future<void> setAuthV2Completed(bool completed) async {
    await _prefs?.setBool('auth_v2_completed', completed);
  }

  String getUserEmail() {
    return _prefs?.getString('user_email') ?? '';
  }

  Future<void> setUserEmail(String email) async {
    await _prefs?.setString('user_email', email.trim());
  }

  String getUserPhone() {
    return _prefs?.getString('user_phone') ?? '';
  }

  Future<void> setUserPhone(String phone) async {
    await _prefs?.setString('user_phone', phone.trim());
  }

  Future<void> deleteAllUserData() async {
    await _prefs?.clear();
    await _encryption.wipeMasterKey();
    await _encryption.init();
  }

  /// Encrypted storage for Remember Them Diptych ("دفتر اذكرهم يا رب")
  String? getEncryptedDiptychJson() {
    final raw = _prefs?.getString('remember_them_diptych_v1');
    if (raw == null || raw.isEmpty) return null;
    try {
      return _encryption.decryptAes256(raw);
    } catch (_) {
      return null;
    }
  }

  Future<void> saveEncryptedDiptychJson(String plainJson) async {
    await _prefs?.setString(
      'remember_them_diptych_v1',
      _encryption.encryptAes256(plainJson),
    );
  }

  // Onboarding Done
  bool isOnboardingCompleted() {
    return _prefs?.getBool('onboarding_completed') ?? false;
  }

  Future<void> setOnboardingCompleted(bool completed) async {
    await _prefs?.setBool('onboarding_completed', completed);
  }

  // Gamification & Infinite Quiz Persistence
  int getTriviaScore() => _prefs?.getInt('trivia_score') ?? 120;
  Future<void> setTriviaScore(int val) async => await _prefs?.setInt('trivia_score', val);

  int getTriviaCoins() => _prefs?.getInt('trivia_coins') ?? 50;
  Future<void> setTriviaCoins(int val) async => await _prefs?.setInt('trivia_coins', val);

  int getTriviaStreak() => _prefs?.getInt('trivia_streak') ?? 3;
  Future<void> setTriviaStreak(int val) async => await _prefs?.setInt('trivia_streak', val);

  int getTotalQuestionsAnswered() => _prefs?.getInt('trivia_total_answered') ?? 0;
  Future<void> setTotalQuestionsAnswered(int val) async =>
      await _prefs?.setInt('trivia_total_answered', val);

  // Spiritual Tracker Logs (100% locally AES-256 encrypted on-device, ZERO cloud)
  List<SpiritualLog> getSpiritualLogs() {
    final raw = _prefs?.getString('spiritual_logs_encrypted') ?? '[]';
    try {
      final decrypted = _encryption.decryptAes256(raw);
      final list = jsonDecode(decrypted) as List;
      return list.map((item) => SpiritualLog.fromJson(item)).toList();
    } catch (e) {
      return [];
    }
  }

  Future<void> saveSpiritualLogs(List<SpiritualLog> logs) async {
    final jsonStr = jsonEncode(logs.map((l) => l.toJson()).toList());
    await _prefs?.setString('spiritual_logs_encrypted', _encryption.encryptAes256(jsonStr));
  }

  // Personal Prayer Requests & Answered Prayers Vault (100% locally AES-256 encrypted, ZERO cloud)
  List<PersonalPrayerRequest> getPersonalPrayerRequests() {
    final raw = _prefs?.getString('spiritual_prayer_requests_encrypted') ?? '';
    if (raw.isEmpty) return [];
    try {
      final decrypted = _encryption.decryptAes256(raw);
      final list = jsonDecode(decrypted) as List;
      return list
          .map((item) =>
              PersonalPrayerRequest.fromJson(Map<String, dynamic>.from(item)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> savePersonalPrayerRequests(
      List<PersonalPrayerRequest> items) async {
    final jsonStr = jsonEncode(items.map((e) => e.toJson()).toList());
    await _prefs?.setString(
      'spiritual_prayer_requests_encrypted',
      _encryption.encryptAes256(jsonStr),
    );
  }

  // Conscience Exam Questions & Confession Notes (100% locally AES-256 encrypted, ZERO cloud)
  List<ConscienceQuestion> getConscienceQuestions() {
    final raw = _prefs?.getString('conscience_exam_notes') ?? '';
    if (raw.isNotEmpty) {
      try {
        final decrypted = _encryption.decryptAes256(raw);
        final list = jsonDecode(decrypted) as List;
        return list.map((i) => ConscienceQuestion.fromJson(i)).toList();
      } catch (e) {
        // Fallback to default
      }
    }
    return _defaultConscienceQuestions;
  }

  Future<void> saveConscienceQuestions(List<ConscienceQuestion> questions) async {
    final jsonStr = jsonEncode(questions.map((q) => q.toJson()).toList());
    await _prefs?.setString('conscience_exam_notes', _encryption.encryptAes256(jsonStr));
  }

  // ===========================================================================
  // COMMUNION & CONFESSION READINESS TRACKER (100% LOCAL ON USER'S DEVICE)
  // ===========================================================================
  String getLastConfessionDateIso() => _prefs?.getString('last_confession_date_iso') ?? '';
  Future<void> setLastConfessionDateIso(String iso) async =>
      await _prefs?.setString('last_confession_date_iso', iso);

  String getLastCommunionDateIso() => _prefs?.getString('last_communion_date_iso') ?? '';
  Future<void> setLastCommunionDateIso(String iso) async =>
      await _prefs?.setString('last_communion_date_iso', iso);

  // Spiritual Exercise Box from Abouna (100% offline local daily check-in!)
  String getActiveSpiritualExercise() => _prefs?.getString('abouna_spiritual_exercise_v1') ?? '';
  Future<void> setActiveSpiritualExercise(String text) async =>
      await _prefs?.setString('abouna_spiritual_exercise_v1', text);

  List<String> getSpiritualExerciseDoneDays() =>
      _prefs?.getStringList('abouna_exercise_done_days_v1') ?? const [];
  Future<void> toggleSpiritualExerciseDoneToday(String todayIso) async {
    final list = List<String>.from(getSpiritualExerciseDoneDays());
    if (list.contains(todayIso)) {
      list.remove(todayIso);
    } else {
      list.add(todayIso);
    }
    await _prefs?.setStringList('abouna_exercise_done_days_v1', list);
  }

  String getLastCleanedConfessionIso() => _prefs?.getString('last_cleaned_confession_iso') ?? '';
  Future<void> setLastCleanedConfessionIso(String iso) async =>
      await _prefs?.setString('last_cleaned_confession_iso', iso);

  bool hasAnyConscienceNotes() => (_prefs?.getString('conscience_exam_notes') ?? '').isNotEmpty;

  Future<void> clearConscienceNotes() async {
    await _prefs?.remove('conscience_exam_notes');
  }

  static final List<ConscienceQuestion> _defaultConscienceQuestions = [
    ConscienceQuestion(
      id: 'god_1',
      category: 'علاقتي بالله',
      title: 'الأمانة في الصلاة اليومية وقراءة الإنجيل',
      explanation: 'هل أبدأ يومي وأختمه بحديث قلبي مع الرب، أم تمضي الأيام في انشغال العالم؟',
    ),
    ConscienceQuestion(
      id: 'god_2',
      category: 'علاقتي بالله',
      title: 'الشكر والتسليم في أوقات الضيق',
      explanation: 'هل أتذمر عند حدوث التجارب، أم أشكر الله صانع الخيرات واثقاً في عنايته؟',
    ),
    ConscienceQuestion(
      id: 'god_3',
      category: 'علاقتي بالله',
      title: 'احترام بيت الله وسر التناول',
      explanation: 'هل أحضر القداسات بخشوع واستعداد ووقار أم بتكاسل وسرحان؟',
    ),
    ConscienceQuestion(
      id: 'others_1',
      category: 'علاقتي بالقريب',
      title: 'المحبة وعدم الإدانة',
      explanation: 'هل تسرعت في الحكم على الآخرين، أو تكلمت عن نقائصهم في غيابهم؟',
    ),
    ConscienceQuestion(
      id: 'others_2',
      category: 'علاقتي بالقريب',
      title: 'المسامحة ونزع مرارة الغضب',
      explanation: 'هل أحمل في قلبي حقداً أو غيظاً تجاه شخص أساء إليّ، رافضاً المصالحة؟',
    ),
    ConscienceQuestion(
      id: 'others_3',
      category: 'علاقتي بالقريب',
      title: 'العطاء وأعمال الرحمة',
      explanation: 'هل تفقدت المحتاجين وساعدت بالمال أو الوقت أو الكلمة المشجعة؟',
    ),
    ConscienceQuestion(
      id: 'self_1',
      category: 'نقاوة القلب والجسد',
      title: 'طهارة الفكر والنظر',
      explanation: 'هل سمحت لخيالات أو مشاهد غير نقية بالتسلل إلى قلبي وإفساد سلامي الداخلي؟',
    ),
    ConscienceQuestion(
      id: 'self_2',
      category: 'نقاوة القلب والجسد',
      title: 'الصدق والأمانة في المعاملات',
      explanation: 'هل نطقت بالكذب أو بالغت في الحديث أو قصرت في عملي ومسؤولياتي؟',
    ),
    ConscienceQuestion(
      id: 'self_3',
      category: 'نقاوة القلب والجسد',
      title: 'محاربة الكبرياء والغرور',
      explanation: 'هل نسبت الفضل لنفسي وتباهيت بإنجازاتي، أم قدمت المجد لله بكل اتضاع؟',
    ),
  ];
}
