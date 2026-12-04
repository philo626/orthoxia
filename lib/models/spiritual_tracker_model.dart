class SpiritualLog {
  final String date; // YYYY-MM-DD
  int bibleChaptersRead;
  int agpeyaHoursCompleted;
  int personalPrayerMinutes;
  bool tookCommunion;
  bool actsOfCharity;
  bool keptFasting;
  int metanoiasCount;
  List<String> completedAgpeyaHourIds;
  String reflectionNote;
  String heartMood; // '' | 'peace' | 'grateful' | 'anxious' | 'tired' | 'longing'

  SpiritualLog({
    required this.date,
    this.bibleChaptersRead = 0,
    this.agpeyaHoursCompleted = 0,
    this.personalPrayerMinutes = 0,
    this.tookCommunion = false,
    this.actsOfCharity = false,
    this.keptFasting = false,
    this.metanoiasCount = 0,
    List<String>? completedAgpeyaHourIds,
    this.reflectionNote = '',
    this.heartMood = '',
  }) : completedAgpeyaHourIds = completedAgpeyaHourIds ?? [];

  bool get hasAnyActivity =>
      agpeyaHoursCompleted > 0 ||
      bibleChaptersRead > 0 ||
      personalPrayerMinutes > 0 ||
      tookCommunion ||
      actsOfCharity ||
      keptFasting ||
      metanoiasCount > 0 ||
      reflectionNote.trim().isNotEmpty ||
      heartMood.trim().isNotEmpty;

  factory SpiritualLog.fromJson(Map<String, dynamic> json) {
    final rawHours = json['completedAgpeyaHourIds'];
    final hoursList = rawHours is List
        ? rawHours.map((e) => e.toString()).toList()
        : <String>[];
    return SpiritualLog(
      date: json['date'] ?? '',
      bibleChaptersRead: json['bibleChaptersRead'] ?? 0,
      agpeyaHoursCompleted: json['agpeyaHoursCompleted'] ?? hoursList.length,
      personalPrayerMinutes: json['personalPrayerMinutes'] ?? 0,
      tookCommunion: json['tookCommunion'] ?? false,
      actsOfCharity: json['actsOfCharity'] ?? false,
      keptFasting: json['keptFasting'] ?? false,
      metanoiasCount: json['metanoiasCount'] ?? 0,
      completedAgpeyaHourIds: hoursList,
      reflectionNote: json['reflectionNote'] ?? '',
      heartMood: json['heartMood'] ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'date': date,
        'bibleChaptersRead': bibleChaptersRead,
        'agpeyaHoursCompleted': agpeyaHoursCompleted,
        'personalPrayerMinutes': personalPrayerMinutes,
        'tookCommunion': tookCommunion,
        'actsOfCharity': actsOfCharity,
        'keptFasting': keptFasting,
        'metanoiasCount': metanoiasCount,
        'completedAgpeyaHourIds': completedAgpeyaHourIds,
        'reflectionNote': reflectionNote,
        'heartMood': heartMood,
      };
}

/// Private locally-encrypted prayer intention & answered-prayer thanksgiving entry.
class PersonalPrayerRequest {
  final String id;
  final String text;
  final String createdDate; // YYYY-MM-DD
  bool isAnswered;
  String? answeredDate;
  String thanksgivingNote;

  PersonalPrayerRequest({
    required this.id,
    required this.text,
    required this.createdDate,
    this.isAnswered = false,
    this.answeredDate,
    this.thanksgivingNote = '',
  });

  factory PersonalPrayerRequest.fromJson(Map<String, dynamic> json) {
    return PersonalPrayerRequest(
      id: '${json['id'] ?? ''}',
      text: '${json['text'] ?? ''}',
      createdDate: '${json['createdDate'] ?? ''}',
      isAnswered: json['isAnswered'] == true,
      answeredDate: json['answeredDate']?.toString(),
      thanksgivingNote: '${json['thanksgivingNote'] ?? ''}',
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'text': text,
        'createdDate': createdDate,
        'isAnswered': isAnswered,
        'answeredDate': answeredDate,
        'thanksgivingNote': thanksgivingNote,
      };
}

class ConscienceQuestion {
  final String id;
  final String category; // 'WITH_GOD', 'WITH_OTHERS', 'WITH_SELF'
  final String title;
  final String explanation;
  bool isChecked;
  String personalNote;

  ConscienceQuestion({
    required this.id,
    required this.category,
    required this.title,
    required this.explanation,
    this.isChecked = false,
    this.personalNote = '',
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'category': category,
        'title': title,
        'explanation': explanation,
        'isChecked': isChecked,
        'personalNote': personalNote,
      };

  factory ConscienceQuestion.fromJson(Map<String, dynamic> json) {
    return ConscienceQuestion(
      id: json['id'],
      category: json['category'],
      title: json['title'],
      explanation: json['explanation'],
      isChecked: json['isChecked'] ?? false,
      personalNote: json['personalNote'] ?? '',
    );
  }
}
