import 'dart:io';

import 'package:cookie_jar/cookie_jar.dart';
import 'package:dio/dio.dart';
import 'package:dio_cookie_manager/dio_cookie_manager.dart';
import 'package:path_provider/path_provider.dart';

/// Sunucunun API taban adresi.
///
/// Geliştirme sırasında --dart-define=API_BASE_URL=... ile değiştirilebilir.
/// Varsayılan olarak masaüstünde yerel sunucuyu, Android emülatöründe ise
/// host makinenin loopback adresini (10.0.2.2) hedefler.
String get defaultApiBaseUrl {
  const override = String.fromEnvironment('API_BASE_URL');
  if (override.isNotEmpty) return override;
  if (Platform.isAndroid) return 'http://10.0.2.2:5000';
  return 'http://localhost:5000';
}

class ApiException implements Exception {
  final int? statusCode;
  final String message;

  ApiException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

/// Oturum çerezini (session cookie) kalıcı olarak saklayan, tüm API
/// isteklerinin üzerinden geçtiği tek Dio istemcisi.
class ApiClient {
  ApiClient._(this._dio, this._cookieJar);

  final Dio _dio;
  final CookieJar _cookieJar;

  static Future<ApiClient> create({String? baseUrl}) async {
    final dio = Dio(
      BaseOptions(
        baseUrl: baseUrl ?? defaultApiBaseUrl,
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 15),
        validateStatus: (status) => status != null && status < 500,
      ),
    );

    final cookieJar = await _buildCookieJar();
    dio.interceptors.add(CookieManager(cookieJar));

    return ApiClient._(dio, cookieJar);
  }

  static Future<CookieJar> _buildCookieJar() async {
    try {
      // Platform kanalının yanıt vermediği ortamlarda (ör. widget testleri,
      // D-Bus oturumu olmayan headless Linux) bu çağrı süresiz asılı
      // kalabilir; bu yüzden bir zaman aşımıyla sınırlandırılır.
      final supportDir = await getApplicationSupportDirectory().timeout(const Duration(seconds: 3));
      return PersistCookieJar(storage: FileStorage('${supportDir.path}/.cookies/'));
    } catch (_) {
      // Kalıcı olmayan bir çerez deposuna düş; oturum yalnızca uygulama
      // açıkken bellekte tutulur.
      return CookieJar();
    }
  }

  Future<void> clearSession() => _cookieJar.deleteAll();

  Future<dynamic> get(String path, {Map<String, dynamic>? query}) =>
      _unwrap(_dio.get(path, queryParameters: query));

  Future<dynamic> post(String path, {Object? data}) =>
      _unwrap(_dio.post(path, data: data));

  Future<dynamic> patch(String path, {Object? data}) =>
      _unwrap(_dio.patch(path, data: data));

  Future<void> delete(String path) async {
    await _unwrap(_dio.delete(path));
  }

  /// Çok parçalı (multipart) dosya yükleme — sözleşme dökümanları vb. için.
  Future<dynamic> uploadFile(String path, {required String filePath, required String fileName}) =>
      _unwrap(_dio.post(
        path,
        data: FormData.fromMap({
          'file': MultipartFile.fromFileSync(filePath, filename: fileName),
        }),
      ));

  Future<dynamic> _unwrap(Future<Response> request) async {
    try {
      final response = await request;
      final status = response.statusCode ?? 0;
      if (status >= 200 && status < 300) {
        return response.data;
      }
      throw ApiException(_messageFrom(response.data), statusCode: status);
    } on DioException catch (e) {
      if (e.response != null) {
        throw ApiException(
          _messageFrom(e.response!.data),
          statusCode: e.response!.statusCode,
        );
      }
      throw ApiException('Sunucuya ulaşılamıyor. İnternet bağlantınızı kontrol edin.');
    }
  }

  String _messageFrom(dynamic data) {
    if (data is Map && data['message'] is String) return data['message'] as String;
    if (data is String && data.isNotEmpty) return data;
    return 'Beklenmeyen bir hata oluştu.';
  }
}
