import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kmi_mobile/main.dart';
import 'package:kmi_mobile/screens/home_shell.dart';
import 'package:kmi_mobile/services/api_service.dart';
import 'package:kmi_mobile/theme/app_theme.dart';

class _FakeApiService extends ApiService {
  @override
  bool get isLoggedIn => true;

  @override
  Map<String, dynamic>? get user => {
        'id': 1,
        'nama': 'Ustadz Test',
        'username': '628123456',
        'role': 'pengajar',
        'profile_score': 80,
        'profile_filled': 9,
        'profile_total': 11,
      };

  @override
  Future<Map<String, dynamic>> fetchDashboard() async => {
        'success': true,
        'user': user,
        'month_label': 'December 2026',
        'summary': {
          'presensi_total': 10,
          'jadwal_hari_ini': 2,
          'mengajar_hadir': 5,
          'tanqih_verified': 1,
          'unread_notifications': 2,
        },
      };

  @override
  Future<List<Map<String, dynamic>>> fetchPresensi({String? date, String? month}) async => [
        {
          'event_name': 'Sholat Dzuhur',
          'group_category': 'sholat',
          'time_label': '12:00',
          'tapped_at': '2026-12-14 12:00:00',
          'device_name': 'Masjid',
          'status': 'on_time',
        },
      ];

  @override
  Future<List<Map<String, dynamic>>> fetchJadwal({bool forceRefresh = false}) async => [
        {'day': 'Senin', 'hour': 3, 'mapel_nama': 'Tarbiyah', 'tingkat': '5', 'abjad': 'C Pa'},
      ];

  @override
  Future<List<Map<String, dynamic>>> fetchAbsensiMengajar({String? date, String? month}) async => [
        {'mapel_nama': 'Tarbiyah', 'tingkat': '5', 'abjad': 'C Pa', 'date': '2026-12-14', 'hour': 3, 'status': 'hadir'},
      ];

  @override
  Future<List<Map<String, dynamic>>> fetchTanqih({String? date, String? month}) async => [
        {'mapel_nama': 'Tarbiyah', 'tingkat': '5', 'abjad': 'C Pa', 'date': '2026-12-14', 'hour': 3, 'verifier_name': 'Admin', 'status': 'verified'},
      ];

  @override
  Future<Map<String, dynamic>> fetchProfile() async => {'success': true, 'user': user};

  @override
  Future<Map<String, dynamic>> getBerita({int limit = 6, int page = 1, bool refresh = false}) async => {
        'success': true,
        'items': [
          {
            'id': 1,
            'title': 'Berita Test Darussalam',
            'date_label': '16 Desember 2026',
            'author': 'Tim Redaksi',
            'image': null,
            'excerpt': 'Ringkasan berita uji coba.',
            'blocks': [
              {'type': 'paragraph', 'text': 'Isi berita lengkap.'},
            ],
          },
        ],
      };
}

void main() {
  testWidgets('KMI Mobile renders login screen when unauthenticated', (WidgetTester tester) async {
    final themeController = ThemeController();
    final apiService = ApiService();

    await tester.pumpWidget(KmiMobileApp(
      themeController: themeController,
      apiService: apiService,
      showSplash: false,
    ));

    expect(find.text('Darussalam Mobile'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Masuk'), findsOneWidget);
  });

  testWidgets('HomeShell renders all tabs without exceptions', (WidgetTester tester) async {
    final themeController = ThemeController();
    final apiService = _FakeApiService();

    await tester.pumpWidget(MaterialApp(
      theme: themeController.buildTheme(Brightness.dark),
      home: HomeShell(
        api: apiService,
        themeController: themeController,
        onLogout: () {},
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Ustadz Test'), findsWidgets);
  });
}
