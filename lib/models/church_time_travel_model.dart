class TimeTravelHotspot {
  final String id;
  final String title;
  final double x; // 0.0 .. 1.0 normalized horizontal position
  final double y; // 0.0 .. 1.0 normalized vertical position
  final String iconType; // 'icon' | 'door' | 'dome' | 'column'
  final String details;

  const TimeTravelHotspot({
    required this.id,
    required this.title,
    required this.x,
    required this.y,
    required this.iconType,
    required this.details,
  });

  factory TimeTravelHotspot.fromJson(Map<String, dynamic> j) {
    return TimeTravelHotspot(
      id: '${j['id'] ?? ''}',
      title: '${j['title'] ?? ''}',
      x: (j['x'] as num?)?.toDouble().clamp(0.05, 0.95) ?? 0.5,
      y: (j['y'] as num?)?.toDouble().clamp(0.05, 0.95) ?? 0.5,
      iconType: '${j['iconType'] ?? 'icon'}',
      details: '${j['details'] ?? ''}',
    );
  }
}

class ChurchTimeTravelSite {
  final String id;
  final String name;
  final String location;
  final String foundedCentury;
  final String archiveYear;
  final String modernYear;
  final String archiveImage;
  final String modernImage;
  final String panoramaImage;
  final String? secondaryModernImage;
  final String archiveCredit;
  final String modernCredit;
  final String storyNarration;
  final String whatChanged;
  final List<TimeTravelHotspot> hotspots;

  const ChurchTimeTravelSite({
    required this.id,
    required this.name,
    required this.location,
    required this.foundedCentury,
    required this.archiveYear,
    required this.modernYear,
    required this.archiveImage,
    required this.modernImage,
    required this.panoramaImage,
    this.secondaryModernImage,
    required this.archiveCredit,
    required this.modernCredit,
    required this.storyNarration,
    required this.whatChanged,
    required this.hotspots,
  });

  factory ChurchTimeTravelSite.fromJson(Map<String, dynamic> j) {
    final hs = (j['hotspots'] as List? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(TimeTravelHotspot.fromJson)
        .toList();
    return ChurchTimeTravelSite(
      id: '${j['id'] ?? ''}',
      name: '${j['name'] ?? ''}',
      location: '${j['location'] ?? ''}',
      foundedCentury: '${j['foundedCentury'] ?? ''}',
      archiveYear: '${j['archiveYear'] ?? ''}',
      modernYear: '${j['modernYear'] ?? 'اليوم'}',
      archiveImage: '${j['archiveImage'] ?? ''}',
      modernImage: '${j['modernImage'] ?? ''}',
      panoramaImage: '${j['panoramaImage'] ?? ''}',
      secondaryModernImage: j['secondaryModernImage'] as String?,
      archiveCredit: '${j['archiveCredit'] ?? ''}',
      modernCredit: '${j['modernCredit'] ?? ''}',
      storyNarration: '${j['storyNarration'] ?? ''}',
      whatChanged: '${j['whatChanged'] ?? ''}',
      hotspots: hs,
    );
  }
}
