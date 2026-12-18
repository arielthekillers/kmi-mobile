import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
    return _date.year == now.year &&
        _date.month == now.month &&
        _date.day == now.day;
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
      widget.api.fetchPresensi(date: _dateKey);

  Future<void> _refresh() async {
    setState(() => _future = _load());
    await _future;
  }

  void _stepDay(int delta) {
    if (delta > 0 && _isToday) return;
    HapticFeedback.selectionClick();
    setState(() {
      _date = _date.add(Duration(days: delta));
      _future = _load();
    });
  }

  String _resolveGroup(Map<String, dynamic> it) {
    final explicit = (it['group_category']?.toString() ?? '').toLowerCase();
    if (explicit == 'sholat' || explicit == 'kmi' || explicit == 'insidentil') {
      return explicit;
    }
    final cat = (it['event_category']?.toString() ?? '').toLowerCase();
    final name = (it['event_name']?.toString() ?? '').toLowerCase();
    if (cat == 'sholat' || name.contains('sholat')) return 'sholat';
    if (cat == 'incidental' || cat == 'insidentil') return 'insidentil';
    return 'kmi';
  }

  String _formatTime(Map<String, dynamic> it) {
    final tl = it['time_label']?.toString() ?? '';
    if (tl.isNotEmpty && tl != '-') return tl;
    final raw = it['tapped_at']?.toString() ?? '';
    final dt = DateTime.tryParse(raw.replaceFirst(' ', 'T'));
    if (dt == null) return '-';
    return '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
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

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? const Color(0xFF161B22) : const Color(0xFFF8FAFC);
    final cardBorder =
        isDark ? Colors.white.withValues(alpha: 0.08) : Colors.grey.shade200;

    return ThemedTabScaffold(
      themeController: widget.themeController,
      title: 'Riwayat Presensi',
      onBack: widget.onBack,
      onRefresh: _refresh,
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
              return ErrorView(
                  message: snap.error.toString(), onRetry: _refresh);
            }
            final items = snap.data ?? [];
            if (items.isEmpty) {
              return EmptyView(
                icon: Icons.fingerprint_rounded,
                message: _isToday
                    ? 'Belum ada riwayat presensi Smart Tap pada hari ini.'
                    : 'Tidak ada riwayat presensi Smart Tap pada $_dateLabel.',
              );
            }

            final sholatItems =
                items.where((e) => _resolveGroup(e) == 'sholat').toList();
            final kmiItems =
                items.where((e) => _resolveGroup(e) == 'kmi').toList();
            final insidentilItems =
                items.where((e) => _resolveGroup(e) == 'insidentil').toList();

            final sections = [
              (
                title: 'Absensi Sholat',
                icon: Icons.mosque_rounded,
                color: const Color(0xFF059669),
                list: sholatItems,
              ),
              (
                title: 'Absensi KMI',
                icon: Icons.school_rounded,
                color: const Color(0xFF4F46E5),
                list: kmiItems,
              ),
              (
                title: 'Insidentil',
                icon: Icons.event_note_rounded,
                color: const Color(0xFFD97706),
                list: insidentilItems,
              ),
            ].where((s) => s.list.isNotEmpty).toList();

            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 108),
              children: [
                for (int sIdx = 0; sIdx < sections.length; sIdx++) ...[
                  if (sIdx > 0) const SizedBox(height: 18),
                  _SectionHeader(
                    title: sections[sIdx].title,
                    icon: sections[sIdx].icon,
                    color: sections[sIdx].color,
                    count: sections[sIdx].list.length,
                    isDark: isDark,
                  ),
                  const SizedBox(height: 10),
                  ...sections[sIdx].list.map((it) {
                    final status = it['status']?.toString() ?? 'on_time';
                    final badge = _presensiBadge(status);
                    final timeStr = _formatTime(it);
                    final device = it['device_name']?.toString() ?? 'Terminal';
                    final note = it['note']?.toString() ?? '';

                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(13),
                      decoration: BoxDecoration(
                        color: cardBg,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: cardBorder),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 7),
                            decoration: BoxDecoration(
                              color: sections[sIdx]
                                  .color
                                  .withValues(alpha: isDark ? 0.18 : 0.10),
                              borderRadius: BorderRadius.circular(11),
                            ),
                            child: Text(
                              timeStr,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: sections[sIdx].color,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  it['event_name']?.toString() ?? 'Presensi',
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 2.5),
                                Text(
                                  note.isNotEmpty ? '$device • $note' : device,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: isDark
                                        ? Colors.grey.shade400
                                        : Colors.grey.shade600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 3.5),
                            decoration: BoxDecoration(
                              color: badge.$2
                                  .withValues(alpha: isDark ? 0.20 : 0.12),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              badge.$1,
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: badge.$2,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;
  final int count;
  final bool isDark;

  const _SectionHeader({
    required this.title,
    required this.icon,
    required this.color,
    required this.count,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: color.withValues(alpha: isDark ? 0.20 : 0.12),
            borderRadius: BorderRadius.circular(9),
          ),
          child: Icon(icon, size: 16, color: color),
        ),
        const SizedBox(width: 9),
        Text(
          title,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 7.5, vertical: 2),
          decoration: BoxDecoration(
            color: color.withValues(alpha: isDark ? 0.18 : 0.10),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            '$count',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ),
      ],
    );
  }
}
