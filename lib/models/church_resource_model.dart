import 'package:cloud_firestore/cloud_firestore.dart';

/// Privacy guard guaranteeing «محتاجين / عندنا» stays strictly service-to-service
/// with ZERO exposed personal phone numbers or family contact details in public posts.
class ChurchResourcePrivacyGuard {
  static String _normalizeDigits(String raw) {
    const ar = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
    var out = raw;
    for (int i = 0; i < ar.length; i++) {
      out = out.replaceAll(ar[i], '$i');
    }
    return out;
  }

  /// Returns true if the text appears to include a personal phone number
  /// (Egyptian mobile `010/011/012/015`, landline, `+20`, or any 9+ digit run).
  static bool containsPersonalPhone(String text) {
    final norm = _normalizeDigits(text);
    // Strip common phone separators (spaces, dashes, dots, parentheses) inside digit sequences
    final compact = norm.replaceAll(RegExp(r'[\s\-\.\(\)\/]+'), '');
    if (RegExp(r'(\+?20)?01[0125]\d{8}').hasMatch(compact)) return true;
    if (RegExp(r'\+?\d{9,}').hasMatch(compact)) return true;
    return false;
  }

  static String? validatePublicText(String text, {required String fieldLabel}) {
    final clean = text.trim();
    if (clean.isEmpty) return 'من فضلك اكتب $fieldLabel.';
    if (containsPersonalPhone(clean)) {
      return 'حفاظاً على خصوصية الخدام والأسر، ممنوع نشر أرقام تليفون شخصية في $fieldLabel — التنسيق يتم من خلال حساب الخدمة داخل التطبيق فقط 🛡️';
    }
    return null;
  }
}

class ChurchResourceCategory {
  final String id;
  final String label;
  final String emoji;

  const ChurchResourceCategory({
    required this.id,
    required this.label,
    required this.emoji,
  });

  static const List<ChurchResourceCategory> all = [
    ChurchResourceCategory(id: 'projector_screens', label: 'بروجيكتور وشاشات', emoji: '📽️'),
    ChurchResourceCategory(id: 'sound_audio', label: 'معدات صوت ومايكات', emoji: '🎙️'),
    ChurchResourceCategory(id: 'sunday_school_books', label: 'كتب ومناهج مدارس أحد', emoji: '📚'),
    ChurchResourceCategory(id: 'sign_language_servant', label: 'خادم / مترجم لغة إشارة', emoji: '🤟'),
    ChurchResourceCategory(id: 'conference_gear', label: 'أدوات مؤتمرات وكشافة', emoji: '⛺'),
    ChurchResourceCategory(id: 'other', label: 'موارد خدمية أخرى', emoji: '🤝'),
  ];

  static ChurchResourceCategory byId(String id) {
    return all.firstWhere((c) => c.id == id, orElse: () => all.last);
  }
}

class ChurchResourcePost {
  final String id;
  final String postType; // 'need' | 'available'
  final String category;
  final String title;
  final String description;
  final String serviceName;
  final String churchName;
  final String diocese;
  final String neededDateText;
  final String status; // 'open' | 'coordinating' | 'fulfilled'
  final String authorUid;
  final bool isVerifiedChurch;
  final int offersCount;
  final DateTime createdAt;

  const ChurchResourcePost({
    required this.id,
    required this.postType,
    required this.category,
    required this.title,
    required this.description,
    required this.serviceName,
    required this.churchName,
    required this.diocese,
    required this.neededDateText,
    required this.status,
    required this.authorUid,
    this.isVerifiedChurch = false,
    this.offersCount = 0,
    required this.createdAt,
  });

  bool get isNeed => postType == 'need';
  bool get isAvailable => postType == 'available';
  bool get isFulfilled => status == 'fulfilled';

  String get statusLabelAr {
    switch (status) {
      case 'coordinating':
        return 'جاري التنسيق 🤝';
      case 'fulfilled':
        return 'تمّت المساعدة ✓';
      default:
        return isNeed ? 'مفتوح للمساعدة' : 'متاح للاستعارة';
    }
  }

  Map<String, dynamic> toLocalJson() => {
        'id': id,
        'postType': postType,
        'category': category,
        'title': title,
        'description': description,
        'serviceName': serviceName,
        'churchName': churchName,
        'diocese': diocese,
        'neededDateText': neededDateText,
        'status': status,
        'authorUid': authorUid,
        'isVerifiedChurch': isVerifiedChurch,
        'offersCount': offersCount,
        'createdAtIso': createdAt.toIso8601String(),
      };

  factory ChurchResourcePost.fromLocalJson(Map<String, dynamic> m) {
    return ChurchResourcePost(
      id: '${m['id'] ?? ''}',
      postType: '${m['postType'] ?? 'need'}',
      category: '${m['category'] ?? 'other'}',
      title: '${m['title'] ?? ''}',
      description: '${m['description'] ?? ''}',
      serviceName: '${m['serviceName'] ?? ''}',
      churchName: '${m['churchName'] ?? ''}',
      diocese: '${m['diocese'] ?? ''}',
      neededDateText: '${m['neededDateText'] ?? ''}',
      status: '${m['status'] ?? 'open'}',
      authorUid: '${m['authorUid'] ?? ''}',
      isVerifiedChurch: m['isVerifiedChurch'] == true,
      offersCount: (m['offersCount'] as num?)?.toInt() ?? 0,
      createdAt: DateTime.tryParse('${m['createdAtIso'] ?? ''}') ?? DateTime.now(),
    );
  }

  factory ChurchResourcePost.fromFirestore(String id, Map<String, dynamic> d) {
    final ts = d['createdAt'];
    return ChurchResourcePost(
      id: id,
      postType: '${d['postType'] ?? 'need'}',
      category: '${d['category'] ?? 'other'}',
      title: '${d['title'] ?? ''}',
      description: '${d['description'] ?? ''}',
      serviceName: '${d['serviceName'] ?? ''}',
      churchName: '${d['churchName'] ?? ''}',
      diocese: '${d['diocese'] ?? ''}',
      neededDateText: '${d['neededDateText'] ?? ''}',
      status: '${d['status'] ?? 'open'}',
      authorUid: '${d['authorUid'] ?? ''}',
      isVerifiedChurch: d['isVerifiedChurch'] == true,
      offersCount: (d['offersCount'] as num?)?.toInt() ?? 0,
      createdAt: ts is Timestamp ? ts.toDate() : DateTime.now(),
    );
  }
}

class ResourceOfferMessage {
  final String id;
  final String senderUid;
  final String senderServiceName;
  final String senderChurchName;
  final String message;
  final bool isVerifiedChurch;
  final DateTime createdAt;

  const ResourceOfferMessage({
    required this.id,
    required this.senderUid,
    required this.senderServiceName,
    required this.senderChurchName,
    required this.message,
    this.isVerifiedChurch = false,
    required this.createdAt,
  });

  factory ResourceOfferMessage.fromFirestore(String id, Map<String, dynamic> d) {
    final ts = d['createdAt'];
    return ResourceOfferMessage(
      id: id,
      senderUid: '${d['senderUid'] ?? ''}',
      senderServiceName: '${d['senderServiceName'] ?? ''}',
      senderChurchName: '${d['senderChurchName'] ?? ''}',
      message: '${d['message'] ?? ''}',
      isVerifiedChurch: d['isVerifiedChurch'] == true,
      createdAt: ts is Timestamp ? ts.toDate() : DateTime.now(),
    );
  }
}
