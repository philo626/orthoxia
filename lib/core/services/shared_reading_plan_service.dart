import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'firebase_service.dart';
import 'storage_service.dart';

class SharedPlanMember {
  final String uid;
  final String name;
  final int daysDone;
  final String lastDoneDate;
  final int cheers;

  const SharedPlanMember({
    required this.uid,
    required this.name,
    required this.daysDone,
    required this.lastDoneDate,
    required this.cheers,
  });

  factory SharedPlanMember.fromMap(String uid, Map<String, dynamic> m) => SharedPlanMember(
        uid: uid,
        name: '${m['name'] ?? 'صديق أرثوذكسيا'}',
        daysDone: (m['daysDone'] as num?)?.toInt() ?? 0,
        lastDoneDate: '${m['lastDoneDate'] ?? ''}',
        cheers: (m['cheers'] as num?)?.toInt() ?? 0,
      );
}

class SharedPlanGroup {
  final String code;
  final String groupName;
  final String planTitle;
  final String filterMode;
  final String readingStyle;
  final int totalDays;
  final List<SharedPlanMember> members;

  const SharedPlanGroup({
    required this.code,
    required this.groupName,
    required this.planTitle,
    required this.filterMode,
    required this.readingStyle,
    required this.totalDays,
    required this.members,
  });
}

/// Manages «اقرأ مع صحابك / أسرة الخدمة» shared Bible reading plan groups via Firestore
/// (`reading_plan_groups/{code}`), with safe offline degradation.
class SharedReadingPlanService {
  static final SharedReadingPlanService _instance = SharedReadingPlanService._internal();
  factory SharedReadingPlanService() => _instance;
  SharedReadingPlanService._internal();

  static const String _kJoinedCodesKey = 'orthodoxia_shared_plan_codes_v1';

  String _generateCode() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final r = Random.secure();
    final suffix = List.generate(4, (_) => chars[r.nextInt(chars.length)]).join();
    return 'ORTH-$suffix';
  }

  String get _myUid =>
      FirebaseAuth.instance.currentUser?.uid ??
      'local_${StorageService().getUserName().hashCode.abs()}';

  String get _myName {
    final n = StorageService().getUserName().trim();
    return n.isEmpty ? 'صديق أرثوذكسيا' : n;
  }

  Future<List<String>> getJoinedGroupCodes() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_kJoinedCodesKey) ?? const [];
  }

  Future<void> _rememberCode(String code) async {
    final prefs = await SharedPreferences.getInstance();
    final current = List<String>.from(prefs.getStringList(_kJoinedCodesKey) ?? const []);
    if (!current.contains(code)) {
      current.insert(0, code);
      await prefs.setStringList(_kJoinedCodesKey, current.take(10).toList());
    }
  }

  Future<String?> createGroup({
    required String groupName,
    required String planTitle,
    required String filterMode,
    required String readingStyle,
    required int totalDays,
    required int initialDaysDone,
  }) async {
    if (!FirebaseService().isFirebaseReady) return null;
    try {
      final code = _generateCode();
      final uid = _myUid;
      await FirebaseFirestore.instance.collection('reading_plan_groups').doc(code).set({
        'code': code,
        'groupName': groupName.trim().isEmpty ? 'مجموعة قراءة الكتاب المقدس' : groupName.trim(),
        'planTitle': planTitle,
        'filterMode': filterMode,
        'readingStyle': readingStyle,
        'totalDays': totalDays,
        'createdBy': uid,
        'createdAt': FieldValue.serverTimestamp(),
        'members': {
          uid: {
            'name': _myName,
            'daysDone': initialDaysDone,
            'lastDoneDate': '',
            'cheers': 0,
          },
        },
      });
      await _rememberCode(code);
      return code;
    } catch (_) {
      return null;
    }
  }

  Future<SharedPlanGroup?> joinGroup(String rawCode, {int initialDaysDone = 0}) async {
    if (!FirebaseService().isFirebaseReady) return null;
    final code = rawCode.trim().toUpperCase();
    if (code.length < 4) return null;
    try {
      final ref = FirebaseFirestore.instance.collection('reading_plan_groups').doc(code);
      final snap = await ref.get();
      if (!snap.exists || snap.data() == null) return null;
      final uid = _myUid;
      await ref.set({
        'members': {
          uid: {
            'name': _myName,
            'daysDone': initialDaysDone,
            'lastDoneDate': '',
            'cheers': 0,
          },
        },
      }, SetOptions(merge: true));
      await _rememberCode(code);
      final updated = await ref.get();
      return _parseGroup(code, updated.data() ?? snap.data()!);
    } catch (_) {
      return null;
    }
  }

  Future<SharedPlanGroup?> fetchGroup(String code) async {
    if (!FirebaseService().isFirebaseReady) return null;
    try {
      final snap = await FirebaseFirestore.instance
          .collection('reading_plan_groups')
          .doc(code.trim().toUpperCase())
          .get();
      if (!snap.exists || snap.data() == null) return null;
      return _parseGroup(snap.id, snap.data()!);
    } catch (_) {
      return null;
    }
  }

  Future<void> syncMyProgress(String code, int daysDone) async {
    if (!FirebaseService().isFirebaseReady) return;
    try {
      final now = DateTime.now();
      final today = '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
      await FirebaseFirestore.instance
          .collection('reading_plan_groups')
          .doc(code.trim().toUpperCase())
          .set({
        'members': {
          _myUid: {
            'name': _myName,
            'daysDone': daysDone,
            'lastDoneDate': today,
          },
        },
      }, SetOptions(merge: true));
    } catch (_) {}
  }

  Future<void> sendCheer(String code, String targetUid) async {
    if (!FirebaseService().isFirebaseReady) return;
    try {
      await FirebaseFirestore.instance
          .collection('reading_plan_groups')
          .doc(code.trim().toUpperCase())
          .update({
        'members.$targetUid.cheers': FieldValue.increment(1),
      });
    } catch (_) {}
  }

  SharedPlanGroup _parseGroup(String code, Map<String, dynamic> data) {
    final rawMembers = (data['members'] as Map?) ?? {};
    final members = <SharedPlanMember>[];
    rawMembers.forEach((k, v) {
      if (v is Map) {
        members.add(SharedPlanMember.fromMap('$k', Map<String, dynamic>.from(v)));
      }
    });
    members.sort((a, b) => b.daysDone.compareTo(a.daysDone));
    return SharedPlanGroup(
      code: code,
      groupName: '${data['groupName'] ?? 'مجموعة قراءة'}',
      planTitle: '${data['planTitle'] ?? 'خطة قراءة الكتاب المقدس'}',
      filterMode: '${data['filterMode'] ?? 'all'}',
      readingStyle: '${data['readingStyle'] ?? 'balanced'}',
      totalDays: (data['totalDays'] as num?)?.toInt() ?? 90,
      members: members,
    );
  }
}
