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
  }) : completedAgpeyaHourIds = completedAgpeyaHourIds ?? [];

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
