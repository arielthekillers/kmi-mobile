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

  List<({String key, String label, IconData icon})> get _activePrayers {
    final gender =
        (widget.api.user?['jenis_kelamin']?.toString() ?? '').toLowerCase();
    final isMaleFriday =
        _date.weekday == DateTime.friday && gender != 'perempuan';

    return [
      const (key: 'subuh', label: 'Subuh', icon: Icons.wb_twilight_rounded),
      isMaleFriday
          ? const (key: 'jumat', label: 'Jumat', icon: Icons.mosque_rounded)
          : const (key: 'dzuhur', label: 'Dzuhur', icon: Icons.wb_sunny_rounded),
      const (key: 'ashar', label: 'Ashar', icon: Icons.light_mode_rounded),
      const (key: 'maghrib', label: 'Maghrib', icon: Icons.nights_stay_rounded),
      const (key: 'isya', label: 'Isya', icon: Icons.bedtime_rounded),
    ];
  }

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
        showRefreshNotice(context, 'Riwayat presensi berhasil diperbarui.');
      }
    } catch (_) {
      if (mounted) {
        showRefreshNotice(
          context,
          'Gagal memperbarui riwayat presensi.',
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

  Map<String, dynamic>? _findPrayerLog(
      List<Map<String, dynamic>> sholatItems, String prayerKey) {
    for (final it in sholatItems) {
      final name = (it['event_name']?.toString() ?? '').toLowerCase();
      if (name.contains(prayerKey)) return it;
      if (prayerKey == 'jumat' &&
          (name.contains("jum'at") || name.contains('jumat'))) {
        return it;
      }
      if (prayerKey == 'dzuhur' && name.contains('zuhur')) return it;
      if (prayerKey == 'ashar' && name.contains('asar')) return it;
    }
    return null;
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
              return ErrorView(
                  message: snap.error.toString(), onRetry: _refresh);
            }
            final items = snap.data ?? [];

            final sholatItems =
                items.where((e) => _resolveGroup(e) == 'sholat').toList();
            final kmiItems =
                items.where((e) => _resolveGroup(e) == 'kmi').toList();
            final insidentilItems =
                items.where((e) => _resolveGroup(e) == 'insidentil').toList();

            final prayers = _activePrayers;
            int sholatHadirCount = 0;
            for (final p in prayers) {
              if (_findPrayerLog(sholatItems, p.key) != null) {
                sholatHadirCount++;
              }
            }

            final otherSections = [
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
                // 1. Absensi Sholat (Always show all 5 prayers as cards)
                _SectionHeader(
                  title: 'Absensi Sholat',
                  icon: Icons.mosque_rounded,
                  color: const Color(0xFF059669),
                  badgeText: '$sholatHadirCount/5',
                  isDark: isDark,
                ),
                const SizedBox(height: 12),
                LayoutBuilder(
                  builder: (context, constraints) {
                    const spacing = 10.0;
                    final cardWidth = (constraints.maxWidth - spacing) / 2;
                    return Wrap(
                      spacing: spacing,
                      runSpacing: spacing,
                      children: prayers.map((p) {
                        final log = _findPrayerLog(sholatItems, p.key);
                        final attended = log != null;
                        final status = log?['status']?.toString() ?? 'on_time';
                        final badge = _presensiBadge(status);
                        final accent =
                            attended ? badge.$2 : Colors.grey.shade500;
                        final timeStr = attended ? _formatTime(log) : '--:--';

                        final bg = attended
                            ? accent.withValues(alpha: isDark ? 0.16 : 0.08)
                            : (isDark
                                ? const Color(0xFF10141B)
                                : const Color(0xFFF1F5F9));
                        final border = attended
                            ? accent.withValues(alpha: isDark ? 0.55 : 0.45)
                            : (isDark
                                ? Colors.white.withValues(alpha: 0.05)
                                : Colors.grey.shade200);

                        return SizedBox(
                          width: cardWidth,
                          child: Container(
                            padding: const EdgeInsets.all(13),
                            decoration: BoxDecoration(
                              color: bg,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: border,
                                width: attended ? 1.3 : 1,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      width: 30,
                                      height: 30,
                                      decoration: BoxDecoration(
                                        color: attended
                                            ? accent.withValues(
                                                alpha: isDark ? 0.24 : 0.15)
                                            : (isDark
                                                ? Colors.white
                                                    .withValues(alpha: 0.05)
                                                : Colors.grey.shade200),
                                        borderRadius: BorderRadius.circular(9),
                                      ),
                                      child: Icon(
                                        p.icon,
                                        size: 16,
                                        color: attended
                                            ? accent
                                            : (isDark
                                                ? Colors.grey.shade600
                                                : Colors.grey.shade400),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        p.label,
                                        style: TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w800,
                                          color: attended
                                              ? null
                                              : (isDark
                                                  ? Colors.grey.shade600
                                                  : Colors.grey.shade500),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      timeStr,
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w800,
                                        color: attended
                                            ? accent
                                            : (isDark
                                                ? Colors.grey.shade700
                                                : Colors.grey.shade400),
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 7, vertical: 2.5),
                                      decoration: BoxDecoration(
                                        color: attended
                                            ? accent.withValues(
                                                alpha: isDark ? 0.22 : 0.14)
                                            : (isDark
                                                ? Colors.white
                                                    .withValues(alpha: 0.04)
                                                : Colors.grey.shade200),
                                        borderRadius: BorderRadius.circular(7),
                                      ),
                                      child: Text(
                                        attended
                                            ? badge.$1
                                            : (_isToday
                                                ? 'Belum Tap'
                                                : 'Tidak Hadir'),
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w700,
                                          color: attended
                                              ? accent
                                              : (isDark
                                                  ? Colors.grey.shade600
                                                  : Colors.grey.shade500),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    );
                  },
                ),

                // 2. Absensi KMI & Insidentil
                for (final sec in otherSections) ...[
                  const SizedBox(height: 22),
                  _SectionHeader(
                    title: sec.title,
                    icon: sec.icon,
                    color: sec.color,
                    badgeText: '${sec.list.length}',
                    isDark: isDark,
                  ),
                  const SizedBox(height: 10),
                  ...sec.list.map((it) {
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
                              color: sec.color
                                  .withValues(alpha: isDark ? 0.18 : 0.10),
                              borderRadius: BorderRadius.circular(11),
                            ),
                            child: Text(
                              timeStr,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: sec.color,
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
  final String badgeText;
  final bool isDark;

  const _SectionHeader({
    required this.title,
    required this.icon,
    required this.color,
    required this.badgeText,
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
            badgeText,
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
