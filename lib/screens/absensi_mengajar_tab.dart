import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../widgets/common_views.dart';

class AbsensiMengajarTab extends StatefulWidget {
  final ApiService api;
  final ThemeController themeController;
  final VoidCallback onBack;

  const AbsensiMengajarTab({
    super.key,
    required this.api,
    required this.themeController,
    required this.onBack,
  });

  @override
  State<AbsensiMengajarTab> createState() => AbsensiMengajarTabState();
}

class AbsensiMengajarTabState extends State<AbsensiMengajarTab> {
  static const _shortMonths = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  late DateTime _date;
  bool _refreshing = false;
  late Future<List<Map<String, dynamic>>> _future;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _date = DateTime(now.year, now.month, now.day);
    _future = _load();
  }

  String get _dateKey =>
      '${_date.year}-${_date.month.toString().padLeft(2, '0')}-${_date.day.toString().padLeft(2, '0')}';

  bool get _isToday {
    final now = DateTime.now();
    return _date.year == now.year && _date.month == now.month && _date.day == now.day;
  }

  String _dayName(DateTime d) {
    return switch (d.weekday) {
      DateTime.saturday => 'Sabtu',
      DateTime.sunday => 'Ahad',
      DateTime.monday => 'Senin',
      DateTime.tuesday => 'Selasa',
      DateTime.wednesday => 'Rabu',
      DateTime.thursday => 'Kamis',
      DateTime.friday => 'Jumat',
      _ => 'Senin',
    };
  }

  String get _dateLabel =>
      '${_dayName(_date)}, ${_date.day} ${_shortMonths[_date.month - 1]} ${_date.year}';

  Future<List<Map<String, dynamic>>> _load() =>
      widget.api.fetchAbsensiMengajar(date: _dateKey);

  Future<void> _refresh() async {
    if (_refreshing) return;
    HapticFeedback.selectionClick();
    final next = _load();
    setState(() {
      _refreshing = true;
      _future = next;
    });
    try {
      await next;
      if (mounted) {
        showRefreshNotice(context, 'Absensi mengajar berhasil diperbarui.');
      }
    } catch (_) {
      if (mounted) {
        showRefreshNotice(
          context,
          'Gagal memperbarui absensi mengajar.',
          isError: true,
        );
      }
    } finally {
      if (mounted) setState(() => _refreshing = false);
    }
  }

  void _stepDay(int delta) {
    if (delta > 0 && _isToday) return;
    HapticFeedback.selectionClick();
    setState(() {
      _date = _date.add(Duration(days: delta));
      _future = _load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final dividerColor = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : Colors.grey.shade200;

    return ThemedTabScaffold(
      themeController: widget.themeController,
      title: 'Absensi Mengajar',
      onBack: widget.onBack,
      onRefresh: _refresh,
      refreshing: _refreshing,
      headerBottom: ThemedDailyNavigator(
        dateLabel: _dateLabel,
        isToday: _isToday,
        onPrev: () => _stepDay(-1),
        onNext: () => _stepDay(1),
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: FutureBuilder<List<Map<String, dynamic>>>(
              future: _future,
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snap.hasError) {
                  return ErrorView(message: snap.error.toString(), onRetry: _refresh);
                }
                final items = snap.data ?? [];
                if (items.isEmpty) {
                  return EmptyView(
                    icon: Icons.fact_check_rounded,
                    message: _isToday
                        ? 'Tidak ada jadwal mengajar pada hari ini.'
                        : 'Tidak ada jadwal atau catatan mengajar pada $_dateLabel.',
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 108),
                  itemCount: items.length,
                  separatorBuilder: (_, _) => Divider(height: 1, color: dividerColor),
                  itemBuilder: (context, i) {
                    final it = items[i];
                    final status = (it['status']?.toString() ?? 'belum').toLowerCase();
                    final badge = switch (status) {
                      'hadir' => ('Hadir', const Color(0xFF059669)),
                      'izin' => ('Izin', Colors.blue),
                      'sakit' => ('Sakit', Colors.amber.shade700),
                      'alpha' || 'alpa' => ('Alpa', Colors.red),
                      'substitute' => ('Digantikan', Colors.indigo),
                      _ => ('Belum Diabsen', Colors.grey),
                    };
                    final subName = it['substitute_name']?.toString().trim() ?? '';
                    final note = it['note']?.toString().trim() ?? '';
                    final isLateNote = note.toLowerCase().contains('terlambat');
                    final kelasText =
                        'Kelas ${it['tingkat'] ?? '-'}-${it['abjad'] ?? '-'}';

                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      child: IntrinsicHeight(
                        child: Row(
                          children: [
                            SizedBox(
                              width: 58,
                              child: Text(
                                'Jam ${it['hour']}',
                                style: TextStyle(
                                  color: cs.primary,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                            Container(
                              width: 2,
                              margin: const EdgeInsets.symmetric(vertical: 2),
                              color: badge.$2.withValues(alpha: 0.45),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          it['mapel_nama']?.toString() ?? 'KBM',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 15.5,
                                            letterSpacing: -0.2,
                                          ),
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          kelasText,
                                          style: TextStyle(
                                            fontSize: 13,
                                            color: isDark
                                                ? Colors.grey.shade400
                                                : Colors.grey.shade600,
                                          ),
                                        ),
                                        if (subName.isNotEmpty) ...[
                                          const SizedBox(height: 6),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 8, vertical: 3.5),
                                            decoration: BoxDecoration(
                                              color: (isDark
                                                      ? Colors.indigoAccent
                                                      : Colors.indigo)
                                                  .withValues(alpha: isDark ? 0.20 : 0.10),
                                              borderRadius: BorderRadius.circular(6),
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(
                                                  Icons.swap_horiz_rounded,
                                                  size: 14,
                                                  color: isDark
                                                      ? Colors.indigoAccent.shade100
                                                      : Colors.indigo.shade700,
                                                ),
                                                const SizedBox(width: 4),
                                                Flexible(
                                                  child: Text(
                                                    'Pengganti: $subName',
                                                    style: TextStyle(
                                                      fontSize: 12,
                                                      fontWeight: FontWeight.w700,
                                                      color: isDark
                                                          ? Colors.indigoAccent.shade100
                                                          : Colors.indigo.shade700,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Container(
                                            width: 7,
                                            height: 7,
                                            decoration: BoxDecoration(
                                              color: badge.$2,
                                              shape: BoxShape.circle,
                                            ),
                                          ),
                                          const SizedBox(width: 5),
                                          Text(
                                            badge.$1,
                                            style: TextStyle(
                                              color: badge.$2,
                                              fontWeight: FontWeight.w700,
                                              fontSize: 12,
                                            ),
                                          ),
                                        ],
                                      ),
                                      if (note.isNotEmpty) ...[
                                        const SizedBox(height: 4),
                                        ConstrainedBox(
                                          constraints: const BoxConstraints(maxWidth: 130),
                                          child: Text(
                                            note,
                                            textAlign: TextAlign.right,
                                            style: TextStyle(
                                              fontSize: 11.5,
                                              fontWeight: isLateNote
                                                  ? FontWeight.w700
                                                  : FontWeight.w500,
                                              color: isLateNote
                                                  ? (isDark
                                                      ? Colors.amberAccent
                                                      : Colors.orange.shade800)
                                                  : (isDark
                                                      ? Colors.grey.shade400
                                                      : Colors.grey.shade600),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
    );
  }
}

