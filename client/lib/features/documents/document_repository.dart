import '../../core/api/api_client.dart';
import '../../core/models/document_file.dart';

class DocumentRepository {
  DocumentRepository(this._api);
  final ApiClient _api;

  Future<List<DocumentFile>> list({String? projectId}) async {
    final data = await _api.get('/api/documents', query: projectId != null ? {'projectId': projectId} : null) as List;
    return data.map((e) => DocumentFile.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<DocumentFile> create(DocumentFile doc) async {
    final data = await _api.post('/api/documents', data: doc.toJson());
    return DocumentFile.fromJson(data as Map<String, dynamic>);
  }

  Future<DocumentFile> update(String id, DocumentFile doc) async {
    final data = await _api.patch('/api/documents/$id', data: doc.toJson());
    return DocumentFile.fromJson(data as Map<String, dynamic>);
  }

  Future<void> delete(String id) => _api.delete('/api/documents/$id');

  /// Dosyayı sunucuya yükler ve `/api/upload` yanıtını döner
  /// ({fileUrl, fileName, fileType, fileSize}).
  Future<Map<String, dynamic>> uploadFile({required String filePath, required String fileName}) async {
    final data = await _api.uploadFile('/api/upload', filePath: filePath, fileName: fileName);
    return data as Map<String, dynamic>;
  }
}
