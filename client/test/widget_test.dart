import 'package:eska_proje_yonetim/core/api/api_client.dart';
import 'package:eska_proje_yonetim/features/auth/auth_state.dart';
import 'package:eska_proje_yonetim/features/auth/login_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// path_provider'ın gerçek platform uygulaması widget testlerinde (headless,
/// D-Bus oturumu olmayan ortamlarda) süresiz asılı kalabiliyor; bu yüzden
/// test ortamında sahte bir uygulamayla değiştirilir.
class _FakePathProviderPlatform extends PathProviderPlatform
    with MockPlatformInterfaceMixin {
  @override
  Future<String?> getApplicationSupportPath() async => '.';
}

void main() {
  setUp(() {
    PathProviderPlatform.instance = _FakePathProviderPlatform();
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('Login screen shows the expected fields', (tester) async {
    final api = await ApiClient.create(baseUrl: 'http://localhost:1');

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<ApiClient>.value(value: api),
          ChangeNotifierProvider<AuthState>(create: (_) => AuthState(api)),
        ],
        child: const MaterialApp(home: LoginScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('İnşaat Proje Yönetim Sistemi'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'Kullanıcı Adı'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'Şifre'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Giriş Yap'), findsOneWidget);
  });
}
