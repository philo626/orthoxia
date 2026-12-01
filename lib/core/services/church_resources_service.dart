import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../models/church_resource_model.dart';
import 'firebase_service.dart';
import 'security_guard_service.dart';
import 'storage_service.dart';

/// Inter-Church Resource Sharing Network («محتاجين / عندنا»):
/// - Any signed-in ministry member or priest can publish a Need («محتاجين») or Available resource («عندنا»).
/// - Strictly blocks personal phone numbers & family data via `ChurchResourcePrivacyGuard`.
/// - Coordinates strictly under Service Name inside private Firestore subcollection `offers`.
/// - Caches recent posts locally for offline resilience in low-signal church areas.
class ChurchResourcesService {
  static final ChurchResourcesService _instance = ChurchResourcesService._internal();
  factory ChurchResourcesService() => _instance;
  ChurchResourcesService._internal();

  static const String _collection = 'church_resources';
  static const String _localCacheKey = 'church_resources_cache_v1';

  final FirebaseService _firebase = FirebaseService();
  final StorageService _storage = StorageService();

  FirebaseFirestore? get _db =>
      _firebase.isFirebaseReady ? FirebaseFirestore.instance : null;
  String? get currentUid => _firebase.currentUser?.uid;

  Future<List<ChurchResourcePost>> loadCachedPosts() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_localCacheKey);
      if (raw == null || raw.isEmpty) return [];
      final list = jsonDecode(raw) as List;
      return list
          .whereType<Map>()
          .map((m) => ChurchResourcePost.fromLocalJson(Map<String, dynamic>.from(m)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> _saveCache(List<ChurchResourcePost> posts) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _localCacheKey,
        jsonEncode(posts.take(60).map((p) => p.toLocalJson()).toList()),
      );
    } catch (_) {}
  }

  Stream<List<ChurchResourcePost>> watchPosts() {
    final db = _db;
    if (db == null) {
      return Stream.fromFuture(loadCachedPosts());
    }
    return db
        .collection(_collection)
        .orderBy('createdAt', descending: true)
        .limit(80)
        .snapshots()
        .map((snap) {
      final posts = snap.docs
          .map((doc) => ChurchResourcePost.fromFirestore(doc.id, doc.data()))
          .toList();
      _saveCache(posts);
      return posts;
    });
  }

  Stream<List<ResourceOfferMessage>> watchOffers(String postId) {
    final db = _db;
    if (db == null || postId.isEmpty) {
      return const Stream<List<ResourceOfferMessage>>.empty();
    }
    return db
        .collection(_collection)
        .doc(postId)
        .collection('offers')
        .orderBy('createdAt', descending: false)
        .limit(60)
        .snapshots()
        .map((snap) => snap.docs
            .map((d) => ResourceOfferMessage.fromFirestore(d.id, d.data()))
            .toList());
  }

  Future<({bool ok, String message})> createPost({
    required String postType,
    required String category,
    required String title,
    required String description,
    required String serviceName,
    required String churchName,
    required String diocese,
    required String neededDateText,
  }) async {
    final db = _db;
    final uid = currentUid;
    if (db == null || uid == null) {
      return (
        ok: false,
        message: 'سجّل دخولك أولاً لنشر احتياج أو مورد باسم خدمتك.',
      );
    }

    // Rate-limit & anti-spam
    if (!SecurityGuardService().allowAction('church_resource_post',
        cooldown: const Duration(seconds: 5))) {
      return (ok: false, message: 'انتظر لحظات قبل نشر طلب جديد.');
    }

    // Strict Privacy Guard across all user-entered fields
    for (final check in [
      ChurchResourcePrivacyGuard.validatePublicText(title, fieldLabel: 'العنوان'),
      ChurchResourcePrivacyGuard.validatePublicText(description, fieldLabel: 'التفاصيل'),
      ChurchResourcePrivacyGuard.validatePublicText(serviceName, fieldLabel: 'اسم الخدمة'),
      ChurchResourcePrivacyGuard.validatePublicText(churchName, fieldLabel: 'اسم الكنيسة'),
    ]) {
      if (check != null) {
        return (ok: false, message: check);
      }
    }

    final cleanTitle = SecurityGuardService.sanitizeText(title, maxLength: 120);
    final cleanDesc = SecurityGuardService.sanitizeText(description, maxLength: 600);
    final cleanService = SecurityGuardService.sanitizeText(serviceName, maxLength: 100);
    final cleanChurch = SecurityGuardService.sanitizeText(churchName, maxLength: 100);
    final cleanDiocese = SecurityGuardService.sanitizeText(diocese, maxLength: 80);
    final cleanDate = SecurityGuardService.sanitizeText(neededDateText, maxLength: 60);

    // Only registered priests can hold `isVerifiedChurch: true` (enforced in Firestore rules too!)
    bool verified = false;
    if (_storage.isPriestRole()) {
      try {
        final priestDoc = await db.collection('priests').doc(uid).get();
        verified = priestDoc.exists;
      } catch (_) {}
    }

    try {
      await db.collection(_collection).add({
        'postType': postType == 'available' ? 'available' : 'need',
        'category': ChurchResourceCategory.byId(category).id,
        'title': cleanTitle,
        'description': cleanDesc,
        'serviceName': cleanService,
        'churchName': cleanChurch,
        'diocese': cleanDiocese,
        'neededDateText': cleanDate,
        'status': 'open',
        'authorUid': uid,
        'isVerifiedChurch': verified,
        'offersCount': 0,
        'createdAt': FieldValue.serverTimestamp(),
      });
      return (
        ok: true,
        message: postType == 'available'
            ? 'تم نشر المورد المتاح باسم خدمتك — ربنا يبارك محبتكم ☦'
            : 'تم نشر احتياج خدمتك بنجاح — الكنائس القريبة تقدر تتواصل معاك الآن ✨',
      );
    } catch (e) {
      return (
        ok: false,
        message: 'تعذر النشر حالياً — تأكد من اتصال الإنترنت وحاول مرة أخرى.',
      );
    }
  }

  Future<({bool ok, String message})> sendHelpOffer({
    required ChurchResourcePost post,
    required String senderServiceName,
    required String senderChurchName,
    required String message,
  }) async {
    final db = _db;
    final uid = currentUid;
    if (db == null || uid == null) {
      return (ok: false, message: 'سجّل دخولك أولاً للتنسيق باسم خدمتك.');
    }

    for (final check in [
      ChurchResourcePrivacyGuard.validatePublicText(senderServiceName,
          fieldLabel: 'اسم خدمتك'),
      ChurchResourcePrivacyGuard.validatePublicText(senderChurchName,
          fieldLabel: 'اسم كنيستك'),
      ChurchResourcePrivacyGuard.validatePublicText(message, fieldLabel: 'رسالة التنسيق'),
    ]) {
      if (check != null) {
        return (ok: false, message: check);
      }
    }

    bool verified = false;
    if (_storage.isPriestRole()) {
      try {
        final priestDoc = await db.collection('priests').doc(uid).get();
        verified = priestDoc.exists;
      } catch (_) {}
    }

    final cleanService =
        SecurityGuardService.sanitizeText(senderServiceName, maxLength: 100);
    final cleanChurch =
        SecurityGuardService.sanitizeText(senderChurchName, maxLength: 100);
    final cleanMsg = SecurityGuardService.sanitizeText(message, maxLength: 500);

    try {
      final postRef = db.collection(_collection).doc(post.id);
      await postRef.collection('offers').add({
        'senderUid': uid,
        'senderServiceName': cleanService,
        'senderChurchName': cleanChurch,
        'message': cleanMsg,
        'isVerifiedChurch': verified,
        'createdAt': FieldValue.serverTimestamp(),
      });

      await db.runTransaction((tx) async {
        final snap = await tx.get(postRef);
        if (!snap.exists) return;
        final data = snap.data() ?? {};
        final curCount = (data['offersCount'] as num?)?.toInt() ?? 0;
        final curStatus = '${data['status'] ?? 'open'}';
        final nextStatus = curStatus == 'open' ? 'coordinating' : curStatus;
        tx.update(postRef, {
          'offersCount': curCount + 1,
          'status': nextStatus,
        });
      });

      return (
        ok: true,
        message: 'تم إرسال رسالة التنسيق باسم خدمتك — ربنا يعوض تعب محبتكم 🤝',
      );
    } catch (_) {
      return (
        ok: false,
        message: 'تعذر إرسال العرض حالياً — تأكد من الإنترنت وحاول تاني.',
      );
    }
  }

  Future<bool> updatePostStatus(String postId, String status) async {
    final db = _db;
    final uid = currentUid;
    if (db == null || uid == null) return false;
    if (!{'open', 'coordinating', 'fulfilled'}.contains(status)) return false;
    try {
      await db.collection(_collection).doc(postId).update({'status': status});
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> deletePost(String postId) async {
    final db = _db;
    final uid = currentUid;
    if (db == null || uid == null) return false;
    try {
      await db.collection(_collection).doc(postId).delete();
      return true;
    } catch (_) {
      return false;
    }
  }
}
