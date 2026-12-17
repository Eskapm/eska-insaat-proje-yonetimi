class ChecklistItem {
  final String id;
  final String text;
  final bool completed;

  ChecklistItem({required this.id, required this.text, this.completed = false});

  factory ChecklistItem.fromJson(Map<String, dynamic> json) => ChecklistItem(
        id: json['id'] as String,
        text: json['text'] as String,
        completed: json['completed'] as bool? ?? false,
      );

  Map<String, dynamic> toJson() => {'id': id, 'text': text, 'completed': completed};

  ChecklistItem copyWith({String? text, bool? completed}) =>
      ChecklistItem(id: id, text: text ?? this.text, completed: completed ?? this.completed);
}

class ProjectTask {
  final String id;
  final String? projectId;
  final String title;
  final String? description;
  final String? startDate;
  final String? dueDate;
  final String status;
  final String priority;
  final int progress;
  final String? assignedTo;
  final List<ChecklistItem> checklist;

  ProjectTask({
    required this.id,
    this.projectId,
    required this.title,
    this.description,
    this.startDate,
    this.dueDate,
    this.status = 'Beklemede',
    this.priority = 'Orta',
    this.progress = 0,
    this.assignedTo,
    this.checklist = const [],
  });

  factory ProjectTask.fromJson(Map<String, dynamic> json) => ProjectTask(
        id: json['id'] as String,
        projectId: json['projectId'] as String?,
        title: json['title'] as String,
        description: json['description'] as String?,
        startDate: json['startDate'] as String?,
        dueDate: json['dueDate'] as String?,
        status: (json['status'] as String?) ?? 'Beklemede',
        priority: (json['priority'] as String?) ?? 'Orta',
        progress: json['progress'] != null ? (json['progress'] as num).toInt() : 0,
        assignedTo: json['assignedTo'] as String?,
        checklist: (json['checklist'] as List?)?.map((e) => ChecklistItem.fromJson(e as Map<String, dynamic>)).toList() ?? [],
      );

  Map<String, dynamic> toJson() => {
        if (projectId != null) 'projectId': projectId,
        'title': title,
        if (description != null) 'description': description,
        if (startDate != null) 'startDate': startDate,
        if (dueDate != null) 'dueDate': dueDate,
        'status': status,
        'priority': priority,
        'progress': progress,
        if (assignedTo != null) 'assignedTo': assignedTo,
        'checklist': checklist.map((c) => c.toJson()).toList(),
      };
}

const taskStatuses = ['Beklemede', 'Devam Ediyor', 'Tamamlandı', 'İptal'];
const taskPriorities = ['Düşük', 'Orta', 'Yüksek', 'Acil'];
