/// `dart:io`'nun `File` sınıfıyla çakışmaması için "DocumentFile" adı
/// kullanılmıştır (reference modülün adı: Dökümanlar).
class DocumentFile {
  final String id;
  final String projectId;
  final String name;
  final String category;
  final String fileUrl;
  final String? fileType;
  final int? fileSize;
  final String? description;
  final String? uploadedBy;
  final String? createdAt;

  DocumentFile({
    required this.id,
    required this.projectId,
    required this.name,
    this.category = 'Diğer',
    required this.fileUrl,
    this.fileType,
    this.fileSize,
    this.description,
    this.uploadedBy,
    this.createdAt,
  });

  factory DocumentFile.fromJson(Map<String, dynamic> json) => DocumentFile(
        id: json['id'] as String,
        projectId: json['projectId'] as String,
        name: json['name'] as String,
        category: (json['category'] as String?) ?? 'Diğer',
        fileUrl: json['fileUrl'] as String,
        fileType: json['fileType'] as String?,
        fileSize: json['fileSize'] != null ? (json['fileSize'] as num).toInt() : null,
        description: json['description'] as String?,
        uploadedBy: json['uploadedBy'] as String?,
        createdAt: json['createdAt'] as String?,
      );

  Map<String, dynamic> toJson() => {
        'projectId': projectId,
        'name': name,
        'category': category,
        'fileUrl': fileUrl,
        if (fileType != null) 'fileType': fileType,
        if (fileSize != null) 'fileSize': fileSize,
        if (description != null) 'description': description,
      };
}

const documentCategories = [
  'Sözleşme',
  'Proje',
  'Hakediş',
  'Fatura',
  'Teknik Çizim',
  'Fotoğraf',
  'Rapor',
  'Diğer',
];
