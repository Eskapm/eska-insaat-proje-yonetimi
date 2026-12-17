class SiteDiaryEntry {
  final String id;
  final String projectId;
  final String date;
  final String? weather;
  final String workDone;
  final String? materialsUsed;
  final int? totalWorkers;
  final String? issues;
  final String? notes;

  SiteDiaryEntry({
    required this.id,
    required this.projectId,
    required this.date,
    this.weather,
    required this.workDone,
    this.materialsUsed,
    this.totalWorkers,
    this.issues,
    this.notes,
  });

  factory SiteDiaryEntry.fromJson(Map<String, dynamic> json) => SiteDiaryEntry(
        id: json['id'] as String,
        projectId: json['projectId'] as String,
        date: json['date'] as String,
        weather: json['weather'] as String?,
        workDone: json['workDone'] as String,
        materialsUsed: json['materialsUsed'] as String?,
        totalWorkers: json['totalWorkers'] != null ? (json['totalWorkers'] as num).toInt() : null,
        issues: json['issues'] as String?,
        notes: json['notes'] as String?,
      );

  Map<String, dynamic> toJson() => {
        'projectId': projectId,
        'date': date,
        if (weather != null) 'weather': weather,
        'workDone': workDone,
        if (materialsUsed != null) 'materialsUsed': materialsUsed,
        if (totalWorkers != null) 'totalWorkers': totalWorkers,
        if (issues != null) 'issues': issues,
        if (notes != null) 'notes': notes,
      };
}
