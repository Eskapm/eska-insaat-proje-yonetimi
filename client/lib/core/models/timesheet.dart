class Timesheet {
  final String id;
  final String projectId;
  final String? subcontractorId;
  final String date;
  final String isGrubu;
  final int workerCount;
  final String hours;
  final String? notes;

  Timesheet({
    required this.id,
    required this.projectId,
    this.subcontractorId,
    required this.date,
    required this.isGrubu,
    required this.workerCount,
    required this.hours,
    this.notes,
  });

  factory Timesheet.fromJson(Map<String, dynamic> json) => Timesheet(
        id: json['id'] as String,
        projectId: json['projectId'] as String,
        subcontractorId: json['subcontractorId'] as String?,
        date: json['date'] as String,
        isGrubu: json['isGrubu'] as String,
        workerCount: (json['workerCount'] as num).toInt(),
        hours: json['hours'] as String,
        notes: json['notes'] as String?,
      );

  Map<String, dynamic> toJson() => {
        'projectId': projectId,
        if (subcontractorId != null) 'subcontractorId': subcontractorId,
        'date': date,
        'isGrubu': isGrubu,
        'workerCount': workerCount,
        'hours': hours,
        if (notes != null) 'notes': notes,
      };
}
