class ProjectComment {
  final String id;
  final String projectId;
  final String authorId;
  final String authorName;
  final String authorRole;
  final String body;
  final DateTime? createdAt;

  ProjectComment({
    required this.id,
    required this.projectId,
    required this.authorId,
    required this.authorName,
    required this.authorRole,
    required this.body,
    this.createdAt,
  });

  factory ProjectComment.fromJson(Map<String, dynamic> json) => ProjectComment(
        id: json['id'] as String,
        projectId: json['projectId'] as String,
        authorId: json['authorId'] as String,
        authorName: json['authorName'] as String,
        authorRole: json['authorRole'] as String,
        body: json['body'] as String,
        createdAt: json['createdAt'] == null ? null : DateTime.tryParse(json['createdAt'] as String),
      );
}
