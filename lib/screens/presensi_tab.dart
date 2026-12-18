import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../widgets/common_views.dart';

class PresensiTab extends StatefulWidget {
  final ApiService api;
  final ThemeController themeController;
  final VoidCallback onBack;

  const PresensiTab({
    super.key,
    required this.api,
    required this.themeController,
    required this.onBack,
  });

  @override
  State<PresensiTab> createState() => PresensiTabState();
}

class PresensiTabState extends State<PresensiTab> {
  String? _month = monthKeyOffset(0);
  late Future<List<Map<String, dynamic>>> _future;

  @override
  void initState() {
    super.initState();
    _future = widget.api.fetchPresensi(month: _month);
  }

  Future<void> _refresh() async {
    setState(() => _future = widget.api.fetchPresensi(month: _month));
    await _future;
  }

  @override
  Widget build(BuildContext context) {
    return ThemedTabScaffold(
      themeController: widget.themeController,
      title: 'Riwayat Presensi',
      onBack: widget.onBack,
      onRefresh: _refresh,
      body: Column(
        children: [
          MonthFilterBar(
            selectedMonth: _month,
            onChanged: (m) {
              _month = m;
              _refresh();
            },
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _refresh,
              child: FutureBuilder<List<Map<String, dynamic>>>(
                future: _future,
                builder: (context, snap) {
                  if (snap.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snap.hasError) {
                    return ErrorView(
                        message: snap.error.toString(), onRetry: _refresh);
                  }
                  final items = snap.data ?? [];
                  if (items.isEmpty) {
                    return const EmptyView(
                      icon: Icons.fingerprint_rounded,
                      message:
                          'Belum ada riwayat presensi Smart Tap pada periode ini.',
                    );
                  }
                  final isDark =
                      Theme.of(context).brightness == Brightness.dark;
                  final dividerColor = isDark
                      ? Colors.white.withValues(alpha: 0.08)
                      : Colors.grey.shade200;
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 108),
                    itemCount: items.length,
                    separatorBuilder: (_, _) =>
                        Divider(height: 1, color: dividerColor),
                    itemBuilder: (context, i) {
                      final it = items[i];
                      final status = it['status']?.toString() ?? 'on_time';
                      final badge = _presensiBadge(status);
                      return AccentCard(
                        accentColor: badge.$2,
                        title: it['event_name']?.toString() ?? 'Presensi',
                        subtitle:
                            '${it['tapped_at'] ?? '-'} • ${it['device_name'] ?? 'Terminal'}',
                        pillLabel: badge.$1,
                      );
                    },
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  (String, Color) _presensiBadge(String status) {
    switch (status) {
      case 'on_time':
        return ('Tepat Waktu', const Color(0xFF059669));
      case 'late':
        return ('Terlambat', Colors.orange);
      case 'very_late':
        return ('Sangat Terlambat', Colors.deepOrange);
      default:
        return ('Ditolak', Colors.red);
    }
  }
}

