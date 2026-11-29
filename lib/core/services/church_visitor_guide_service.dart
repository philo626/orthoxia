import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'firebase_service.dart';
import 'live_liturgy_service.dart';
import 'security_guard_service.dart';

/// Verified first-time visitor information for a single church («أول مرة أزور الكنيسة»).
/// Every missing or unconfirmed field STRICTLY displays [unconfirmedLabel] — NEVER guessed!
class ChurchVisitorGuide {
  static const String unconfirmedLabel = 'المعلومة لسه ما اتأكدتش';

  final String churchKey;
  final String diocese;
  final String churchName;
  final String entrancePhotoUrl;
  final String nearestLandmark;
  final String arrivalDirections;

  /// Tri-state accessibility status:
  /// `'yes'` | `'no'` | `'unknown'` (NEVER default to yes/no when unconfirmed!).
  final String wheelchairAccessStatus;
  final String wheelchairNote;
  final String meetingLocation;
  final String updatedByUid;
  final String updatedByName;
  final DateTime? lastUpdatedAt;
  final bool isConfirmedRecord;

  const ChurchVisitorGuide({
    required this.churchKey,
    required this.diocese,
    required this.churchName,
    this.entrancePhotoUrl = '',
    this.nearestLandmark = '',
    this.arrivalDirections = '',
    this.wheelchairAccessStatus = 'unknown',
    this.wheelchairNote = '',
    this.meetingLocation = '',
    this.updatedByUid = '',
    this.updatedByName = '',
    this.lastUpdatedAt,
    this.isConfirmedRecord = false,
  });

  factory ChurchVisitorGuide.empty({
    required String diocese,
    required String churchName,
  }) =>
      ChurchVisitorGuide(
        churchKey: LiveLiturgyService.buildChurchKey(diocese, churchName),
        diocese: diocese,
        churchName: churchName,
        isConfirmedRecord: false,
      );

  bool get hasSafePhotoUrl =>
      entrancePhotoUrl.trim().isNotEmpty &&
      SecurityGuardService.isSafeExternalUrl(entrancePhotoUrl.trim());

  String get displayLandmark =>
      nearestLandmark.trim().isEmpty ? unconfirmedLabel : nearestLandmark.trim();

  String get displayDirections =>
      arrivalDirections.trim().isEmpty ? unconfirmedLabel : arrivalDirections.trim();

  String get displayMeetingLocation =>
      meetingLocation.trim().isEmpty ? unconfirmedLabel : meetingLocation.trim();

  String get displayWheelchairStatus {
    final note = wheelchairNote.trim();
    switch (wheelchairAccessStatus) {
      case 'yes':
        return note.isEmpty
            ? 'نعم — يوجد مدخل مناسب للكراسي المتحركة'
            : 'نعم — يوجد مدخل مناسب للكراسي المتحركة ($note)';
      case 'no':
        return note.isEmpty
            ? 'لا يوجد مدخل مناسب للكراسي المتحركة حالياً'
            : 'لا يوجد مدخل مناسب للكراسي المتحركة حالياً ($note)';
      default:
        return unconfirmedLabel;
    }
  }

  String get displayLastUpdated {
    final dt = lastUpdatedAt;
    if (dt == null) return unconfirmedLabel;
    final y = dt.year.toString();
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '$d/$m/$y';
  }

  Map<String, dynamic> toLocalJson() => {
        'churchKey': churchKey,
        'diocese': diocese,
        'churchName': churchName,
        'entrancePhotoUrl': entrancePhotoUrl,
        'nearestLandmark': nearestLandmark,
        'arrivalDirections': arrivalDirections,
        'wheelchairAccessStatus': wheelchairAccessStatus,
        'wheelchairNote': wheelchairNote,
        'meetingLocation': meetingLocation,
        'updatedByUid': updatedByUid,
        'updatedByName': updatedByName,
        'lastUpdatedIso': lastUpdatedAt?.toIso8601String() ?? '',
        'isConfirmedRecord': isConfirmedRecord,
      };

  factory ChurchVisitorGuide.fromLocalJson(Map<String, dynamic> m) {
    final status = '${m['wheelchairAccessStatus'] ?? 'unknown'}';
    return ChurchVisitorGuide(
      churchKey: '${m['churchKey'] ?? ''}',
      diocese: '${m['diocese'] ?? ''}',
      churchName: '${m['churchName'] ?? ''}',
      entrancePhotoUrl: '${m['entrancePhotoUrl'] ?? ''}',
      nearestLandmark: '${m['nearestLandmark'] ?? ''}',
      arrivalDirections: '${m['arrivalDirections'] ?? ''}',
      wheelchairAccessStatus: (status == 'yes' || status == 'no') ? status : 'unknown',
      wheelchairNote: '${m['wheelchairNote'] ?? ''}',
      meetingLocation: '${m['meetingLocation'] ?? ''}',
      updatedByUid: '${m['updatedByUid'] ?? ''}',
      updatedByName: '${m['updatedByName'] ?? ''}',
      lastUpdatedAt: DateTime.tryParse('${m['lastUpdatedIso'] ?? ''}'),
      isConfirmedRecord: m['isConfirmedRecord'] == true,
    );
  }

  factory ChurchVisitorGuide.fromFirestore(
    String churchKey,
    Map<String, dynamic> d, {
    required String fallbackDiocese,
    required String fallbackChurch,
  }) {
    final ts = d['lastUpdatedAt'];
    final status = '${d['wheelchairAccessStatus'] ?? 'unknown'}';
    return ChurchVisitorGuide(
      churchKey: churchKey,
      diocese: '${d['diocese'] ?? fallbackDiocese}',
      churchName: '${d['churchName'] ?? fallbackChurch}',
      entrancePhotoUrl: '${d['entrancePhotoUrl'] ?? ''}',
      nearestLandmark: '${d['nearestLandmark'] ?? ''}',
      arrivalDirections: '${d['arrivalDirections'] ?? ''}',
      wheelchairAccessStatus: (status == 'yes' || status == 'no') ? status : 'unknown',
      wheelchairNote: '${d['wheelchairNote'] ?? ''}',
      meetingLocation: '${d['meetingLocation'] ?? ''}',
      updatedByUid: '${d['updatedByUid'] ?? ''}',
      updatedByName: '${d['updatedByName'] ?? ''}',
      lastUpdatedAt: ts is Timestamp ? ts.toDate() : null,
      isConfirmedRecord: true,
    );
  }
}

/// Manages verified «أول مرة أزور الكنيسة» church visitor cards:
/// - Reads without requesting GPS or user location permissions.
/// - Only an authorized Church Steward or registered Priest for that specific church can save/review info.
/// - Caches confirmed guides locally so written directions stay available offline.
class ChurchVisitorGuideService {
  static final ChurchVisitorGuideService _instance = ChurchVisitorGuideService._internal();
  factory ChurchVisitorGuideService() => _instance;
  ChurchVisitorGuideService._internal();

  static const String _cachePrefix = 'church_visitor_guide_v1_';
  final FirebaseService _firebase = FirebaseService();

  FirebaseFirestore? get _db =>
      _firebase.isFirebaseReady ? FirebaseFirestore.instance : null;
  String? get currentUid => _firebase.currentUser?.uid;

  Future<void> cacheLocally(ChurchVisitorGuide guide) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('$_cachePrefix${guide.churchKey}', jsonEncode(guide.toLocalJson()));
    } catch (_) {}
  }

  Future<ChurchVisitorGuide?> loadCached(String churchKey) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('$_cachePrefix$churchKey');
      if (raw == null || raw.isEmpty) return null;
      return ChurchVisitorGuide.fromLocalJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  /// Streams the church's verified visitor guide (NO location permission required!).
  Stream<ChurchVisitorGuide> watchChurchGuide({
    required String diocese,
    required String churchName,
  }) {
    final key = LiveLiturgyService.buildChurchKey(diocese, churchName);
    final db = _db;
    if (db == null) {
      return Stream.value(ChurchVisitorGuide.empty(diocese: diocese, churchName: churchName));
    }
    return db.collection('church_visitor_guides').doc(key).snapshots().map((snap) {
      if (!snap.exists || snap.data() == null) {
        return ChurchVisitorGuide.empty(diocese: diocese, churchName: churchName);
      }
      final g = ChurchVisitorGuide.fromFirestore(
        key,
        snap.data()!,
        fallbackDiocese: diocese,
        fallbackChurch: churchName,
      );
      cacheLocally(g);
      return g;
    });
  }

  /// Checks whether the current signed-in user is authorized to edit THIS specific church's guide
  /// (either registered priest of THIS church, or an active steward in `church_stewards/{churchKey}/members/{uid}`).
  Future<bool> canCurrentUserEditChurch({
    required String diocese,
    required String churchName,
  }) async {
    final db = _db;
    final uid = currentUid;
    if (db == null || uid == null) return false;
    final key = LiveLiturgyService.buildChurchKey(diocese, churchName);
    try {
      final priestDoc = await db.collection('priests').doc(uid).get();
      if (priestDoc.exists && (priestDoc.data()?['church'] ?? '') == churchName) {
        return true;
      }
    } catch (_) {}
    try {
      final stewardDoc = await db
          .collection('church_stewards')
          .doc(key)
          .collection('members')
          .doc(uid)
          .get();
      if (stewardDoc.exists && stewardDoc.data()?['active'] == true) {
        return true;
      }
    } catch (_) {}
    return false;
  }

  /// Authorized Church Steward or Church Priest saves/reviews visitor guide details.
  Future<(bool, String)> saveChurchGuide({
    required String diocese,
    required String churchName,
    required String entrancePhotoUrl,
    required String nearestLandmark,
    required String arrivalDirections,
    required String wheelchairAccessStatus, // 'yes' | 'no' | 'unknown'
    required String wheelchairNote,
    required String meetingLocation,
    required String reviewerName,
  }) async {
    final db = _db;
    final uid = currentUid;
    if (db == null || uid == null) {
      return (false, 'من فضلك سجّل دخول كمسؤول الكنيسة المفوّض لحفظ البيانات.');
    }

    final cleanPhoto = entrancePhotoUrl.trim();
    if (cleanPhoto.isNotEmpty && !SecurityGuardService.isSafeExternalUrl(cleanPhoto)) {
      return (false, 'رابط صورة المدخل لازم يبدأ بـ https:// ويكون رابطاً آمناً.');
    }

    final safeDiocese = SecurityGuardService.sanitizeText(diocese, maxLength: 100, allowNewlines: false);
    final safeChurch = SecurityGuardService.sanitizeText(churchName, maxLength: 120, allowNewlines: false);
    final safeLandmark = SecurityGuardService.sanitizeText(nearestLandmark, maxLength: 180, allowNewlines: false);
    final safeDirections = SecurityGuardService.sanitizeText(arrivalDirections, maxLength: 600, allowNewlines: true);
    final safeWheelNote = SecurityGuardService.sanitizeText(wheelchairNote, maxLength: 160, allowNewlines: false);
    final safeMeeting = SecurityGuardService.sanitizeText(meetingLocation, maxLength: 220, allowNewlines: true);
    final safeReviewer = SecurityGuardService.sanitizeText(
      reviewerName.trim().isEmpty ? 'مسؤول الكنيسة' : reviewerName,
      maxLength: 80,
      allowNewlines: false,
    );
    final safeWheelStatus = (wheelchairAccessStatus == 'yes' || wheelchairAccessStatus == 'no')
        ? wheelchairAccessStatus
        : 'unknown';

    final key = LiveLiturgyService.buildChurchKey(safeDiocese, safeChurch);

    try {
      await db.collection('church_visitor_guides').doc(key).set({
        'churchKey': key,
        'diocese': safeDiocese,
        'churchName': safeChurch,
        'entrancePhotoUrl': cleanPhoto,
        'nearestLandmark': safeLandmark,
        'arrivalDirections': safeDirections,
        'wheelchairAccessStatus': safeWheelStatus,
        'wheelchairNote': safeWheelNote,
        'meetingLocation': safeMeeting,
        'updatedByUid': uid,
        'updatedByName': safeReviewer,
        'lastUpdatedAt': FieldValue.serverTimestamp(),
      });

      await cacheLocally(
        ChurchVisitorGuide(
          churchKey: key,
          diocese: safeDiocese,
          churchName: safeChurch,
          entrancePhotoUrl: cleanPhoto,
          nearestLandmark: safeLandmark,
          arrivalDirections: safeDirections,
          wheelchairAccessStatus: safeWheelStatus,
          wheelchairNote: safeWheelNote,
          meetingLocation: safeMeeting,
          updatedByUid: uid,
          updatedByName: safeReviewer,
          lastUpdatedAt: DateTime.now(),
          isConfirmedRecord: true,
        ),
      );
      return (true, 'تم حفظ ومراجعة معلومات «أول مرة أزور الكنيسة» بنجاح ✓');
    } catch (e) {
      if (kDebugMode) debugPrint('saveChurchGuide err: $e');
      return (false, 'لا تملك صلاحية تعديل بيانات هذه الكنيسة، أو تأكد من الاتصال بالإنترنت.');
    }
  }
}
