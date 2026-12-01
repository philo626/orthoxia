import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'firebase_service.dart';
import 'security_guard_service.dart';
import 'storage_service.dart';

class SignLanguageSectionMeta {
  final int sectionIndex;
  final String visualCueAr;
  final String altarActionAr;
  final String? reviewedYoutubeId;
  final String? reviewerNote;
  final bool isCloudVerified;

  const SignLanguageSectionMeta({
    required this.sectionIndex,
    required this.visualCueAr,
    required this.altarActionAr,
    this.reviewedYoutubeId,
    this.reviewerNote,
    this.isCloudVerified = false,
  });

  bool get hasReviewedVideo =>
      reviewedYoutubeId != null && reviewedYoutubeId!.trim().isNotEmpty;
}

/// «القداس للجميع» — Sign-Language Synchronized Framework for Deaf & Hard-of-Hearing Congregants.
/// - ZERO fake/AI-generated sign language: only plays clips explicitly recorded and reviewed
///   with Deaf community members and certified sign-language interpreters.
/// - Provides clear, high-contrast visual altar cues for EVERY liturgy section right now.
/// - Syncs church-verified clips from Firestore (`sign_language_clips`) automatically so all
///   congregants see approved videos across devices, while also supporting local offline testing!
class SignLanguageLiturgyCatalog {
  static final SignLanguageLiturgyCatalog _instance =
      SignLanguageLiturgyCatalog._internal();
  factory SignLanguageLiturgyCatalog() => _instance;
  SignLanguageLiturgyCatalog._internal();

  static const String _prefsKey = 'sign_language_reviewed_links_v1';
  static const String _collection = 'sign_language_clips';

  Map<String, ({String youtubeId, String reviewer, bool cloud})> _clips = {};
  bool _loadedLocal = false;
  bool _syncedCloud = false;

  static const List<({String cue, String action})> _basilVisualCues = [
    (
      cue: 'تقدمة الحمل وصلاة الشكر',
      action: 'أبونا يختار القربانة ويغسل يديه ويرفع الحمل باللفافة البيضاء — الشعب يرد: هلليلويا ويا رب ارحم.',
    ),
    (
      cue: 'تحليل الخدام ودورة البخور',
      action: 'الكل ينحني بخشوع أثناء تحليل الخدام، ثم يرفع الكاهن البخور — الشعب يرتل الهيتينيات (شفاعة القديسين).',
    ),
    (
      cue: 'قراءات البولس والكاثوليكون والإبركسيس',
      action: 'الشمامسة يقرأون رسائل الرسل وسفر الأعمال وأبونا يبخر وسط الكنيسة.',
    ),
    (
      cue: 'السنكسار المقدس',
      action: 'قراءة سيرة قديسي وشهداء اليوم — استمع وتأمل في سيرتهم.',
    ),
    (
      cue: 'أجيوس والإنجيل وقانون الإيمان',
      action: 'قفوا بخوف لقراءة الإنجيل المقدس، ثم يقف الجميع معاً لقول «بالحقيقة نؤمن» (قانون الإيمان).',
    ),
    (
      cue: 'صلاة الصلح والقبلة المقدسة',
      action: 'الكاهن يصلي من أجل السلام — الشعب يسلّم على بعضه بمحبة بعلامة الصليب والصلح.',
    ),
    (
      cue: 'الأنافورا والتقديس وحلول الروح القدس',
      action: 'أقدس لحظة في القداس: «ارفعوا قلوبكم» ← «هي عند الرب»، ثم يسجد الكل عند حلول الروح القدس وتقديس الجسد والدم.',
    ),
    (
      cue: 'الأواشي ومجمع القديسين والترحيم',
      action: 'الكنيسة تصلي للسلام وللبابا والأساقفة والنيل والزروع، وتذكر القديسين والمنتقلين.',
    ),
    (
      cue: 'القسمة والصلاة الربانية (أبانا الذي)',
      action: 'الكاهن يقسم الجسد المقدس فوق الصينية — ثم يصلي كل الشعب معاً «أبانا الذي في السموات».',
    ),
    (
      cue: 'التحليل والاعتراف الأخير',
      action: 'انحنوا برؤوسكم للصلاة — ثم يرفع الكاهن الصينية ويقول الاعتراف الأخير «آمين آمين آمين أؤمن».',
    ),
    (
      cue: 'التناول المقدس ومزمور ١٥٠ والبركة',
      action: 'وقت التقدم بخشوع للتناول من الجسد والدم الأقدسين أثناء ترتيل مزمور ١٥٠، ثم صلاة التسريح والبركة.',
    ),
  ];

  Future<void> ensureLoaded({bool refreshCloud = true}) async {
    if (!_loadedLocal) {
      _loadedLocal = true;
      try {
        final prefs = await SharedPreferences.getInstance();
        final raw = prefs.getString(_prefsKey);
        if (raw != null && raw.isNotEmpty) {
          final decoded = jsonDecode(raw) as Map<String, dynamic>;
          _clips = decoded.map((k, v) {
            final m = Map<String, dynamic>.from(v as Map);
            return MapEntry(
              k,
              (
                youtubeId: '${m['youtubeId'] ?? ''}',
                reviewer: '${m['reviewer'] ?? ''}',
                cloud: m['cloud'] == true,
              ),
            );
          });
        }
      } catch (_) {}
    }

    if (refreshCloud && !_syncedCloud && FirebaseService().isFirebaseReady) {
      _syncedCloud = true;
      try {
        final snap = await FirebaseFirestore.instance
            .collection(_collection)
            .limit(60)
            .get();
        bool changed = false;
        for (final doc in snap.docs) {
          final data = doc.data();
          final yt = extractYoutubeId('${data['youtubeId'] ?? ''}');
          if (yt != null) {
            _clips[doc.id] = (
              youtubeId: yt,
              reviewer: '${data['reviewerName'] ?? 'خدمة الصم المعتمدة'}',
              cloud: true,
            );
            changed = true;
          }
        }
        if (changed) {
          await _persistLocal();
        }
      } catch (_) {}
    }
  }

  Future<void> _persistLocal() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _prefsKey,
        jsonEncode(_clips.map((k, v) => MapEntry(k, {
              'youtubeId': v.youtubeId,
              'reviewer': v.reviewer,
              'cloud': v.cloud,
            }))),
      );
    } catch (_) {}
  }

  /// Extracts a clean 11-character YouTube video ID from any YouTube URL or bare ID.
  static String? extractYoutubeId(String raw) {
    final s = raw.trim();
    if (s.isEmpty) return null;
    if (RegExp(r'^[a-zA-Z0-9_-]{11}$').hasMatch(s)) return s;
    final patterns = [
      RegExp(r'youtu\.be/([a-zA-Z0-9_-]{11})'),
      RegExp(r'[?&]v=([a-zA-Z0-9_-]{11})'),
      RegExp(r'youtube\.com/embed/([a-zA-Z0-9_-]{11})'),
      RegExp(r'youtube\.com/shorts/([a-zA-Z0-9_-]{11})'),
    ];
    for (final re in patterns) {
      final m = re.firstMatch(s);
      if (m != null) return m.group(1);
    }
    return null;
  }

  SignLanguageSectionMeta getSectionMeta(String liturgyId, int sectionIndex) {
    final key = '${liturgyId}_$sectionIndex';
    final custom = _clips[key];
    final safeIdx = sectionIndex.clamp(0, _basilVisualCues.length - 1);
    final info = _basilVisualCues[safeIdx];
    return SignLanguageSectionMeta(
      sectionIndex: sectionIndex,
      visualCueAr: info.cue,
      altarActionAr: info.action,
      reviewedYoutubeId:
          (custom != null && custom.youtubeId.isNotEmpty) ? custom.youtubeId : null,
      reviewerNote:
          (custom != null && custom.reviewer.isNotEmpty) ? custom.reviewer : null,
      isCloudVerified: custom?.cloud ?? false,
    );
  }

  /// Saves a reviewed Deaf-ministry clip locally, and ALSO publishes it church-wide to
  /// Firestore `sign_language_clips` when executed from a verified registered Priest account.
  Future<bool> saveReviewedClip({
    required String liturgyId,
    required int sectionIndex,
    required String rawYoutubeUrlOrId,
    required String reviewerName,
  }) async {
    final res = await saveReviewedClipWithSyncStatus(
      liturgyId: liturgyId,
      sectionIndex: sectionIndex,
      rawYoutubeUrlOrId: rawYoutubeUrlOrId,
      reviewerName: reviewerName,
    );
    return res.ok;
  }

  Future<({bool ok, bool syncedToCloud})> saveReviewedClipWithSyncStatus({
    required String liturgyId,
    required int sectionIndex,
    required String rawYoutubeUrlOrId,
    required String reviewerName,
  }) async {
    await ensureLoaded(refreshCloud: false);
    final ytId = extractYoutubeId(rawYoutubeUrlOrId);
    if (ytId == null) return (ok: false, syncedToCloud: false);

    final key = '${liturgyId}_$sectionIndex';
    final cleanReviewer = SecurityGuardService.sanitizeText(
      reviewerName.trim().isEmpty ? 'خدمة الصم وضعاف السمع' : reviewerName,
      maxLength: 100,
    );

    bool cloudSaved = false;
    final fb = FirebaseService();
    final uid = fb.currentUser?.uid;
    if (fb.isFirebaseReady && uid != null && StorageService().isPriestRole()) {
      try {
        await FirebaseFirestore.instance.collection(_collection).doc(key).set({
          'liturgyId': SecurityGuardService.sanitizeText(liturgyId, maxLength: 40),
          'sectionIndex': sectionIndex,
          'youtubeId': ytId,
          'reviewerName': cleanReviewer,
          'publishedByUid': uid,
          'updatedAt': FieldValue.serverTimestamp(),
        });
        cloudSaved = true;
      } catch (_) {}
    }

    _clips[key] = (
      youtubeId: ytId,
      reviewer: cleanReviewer,
      cloud: cloudSaved,
    );
    await _persistLocal();
    return (ok: true, syncedToCloud: cloudSaved);
  }

  Future<void> clearReviewedClip(String liturgyId, int sectionIndex) async {
    await ensureLoaded(refreshCloud: false);
    final key = '${liturgyId}_$sectionIndex';
    _clips.remove(key);
    await _persistLocal();

    final fb = FirebaseService();
    final uid = fb.currentUser?.uid;
    if (fb.isFirebaseReady && uid != null && StorageService().isPriestRole()) {
      try {
        await FirebaseFirestore.instance.collection(_collection).doc(key).delete();
      } catch (_) {}
    }
  }
}
