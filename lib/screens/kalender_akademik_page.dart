import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../widgets/common_views.dart';

class KalenderAkademikPage extends StatefulWidget {
  final ApiService api;
  final ThemeController themeController;
  const KalenderAkademikPage({
    required this.api,
    required this.themeController,
  });

  @override
  State<KalenderAkademikPage> createState() => KalenderAkademikPageState();
}

class KalenderAkademikPageState extends State<KalenderAkademikPage> {
  static const _monthNames = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];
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

  final ScrollController _dateScrollCtrl = ScrollController();

  late DateTime _month;
  int? _selectedDay;
  int? _pendingScrollDay;
  bool _refreshing = false;
  late Future<List<Map<String, dynamic>>> _future;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _month = DateTime(now.year, now.month, 1);
    _pendingScrollDay = now.day;
    _future = _load();
  }

  @override
  void dispose() {
    _dateScrollCtrl.dispose();
    super.dispose();
  }

  void _flushPendingScroll() {
    final target = _pendingScrollDay;
    if (target == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_dateScrollCtrl.hasClients) return;
      _pendingScrollDay = null;
      final offset = ((target - 3).clamp(0, 31) * 62.0)
          .clamp(0.0, _dateScrollCtrl.position.maxScrollExtent);
      _dateScrollCtrl.jumpTo(offset);
    });
  }

  String _shortWeekday(DateTime d) {
    return switch (d.weekday) {
      DateTime.saturday => 'Sab',
      DateTime.sunday => 'Aha',
      DateTime.monday => 'Sen',
      DateTime.tuesday => 'Sel',
      DateTime.wednesday => 'Rab',
      DateTime.thursday => 'Kam',
      DateTime.friday => 'Jum',
      _ => 'Sen',
    };
  }

  String get _monthKey =>
      '${_month.year}-${_month.month.toString().padLeft(2, '0')}';

  Future<List<Map<String, dynamic>>> _load({bool forceRefresh = false}) =>
      widget.api.fetchKalenderAkademik(
        month: _monthKey,
        forceRefresh: forceRefresh,
      );

  Future<void> _refresh() async {
    if (_refreshing) return;
    HapticFeedback.selectionClick();
    final nextFuture = _load(forceRefresh: true);
    setState(() {
      _refreshing = true;
      _future = nextFuture;
    });
    try {
      final items = await nextFuture;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 2),
          content: Text(
            'Kalender ${_monthNames[_month.month - 1]} diperbarui (${items.length} kegiatan).',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memperbarui: $e')),
      );
    } finally {
      if (mounted) setState(() => _refreshing = false);
    }
  }

  void _changeMonth(int delta) {
    HapticFeedback.selectionClick();
    final now = DateTime.now();
    final nextMonth = DateTime(_month.year, _month.month + delta, 1);
    setState(() {
      _month = nextMonth;
      _selectedDay = null;
      _pendingScrollDay =
          (now.year == nextMonth.year && now.month == nextMonth.month) ? now.day : 1;
      _future = _load();
    });
  }

  Color _categoryColor(String kategori) {
    return switch (kategori) {
      'Akademik' => const Color(0xFF2563EB),
      'Ujian' => const Color(0xFFE11D48),
      'Kegiatan' => const Color(0xFF059669),
      'Libur' => const Color(0xFFD97706),
      _ => const Color(0xFF64748B),
    };
  }

  bool _eventOccursOnDay(Map<String, dynamic> ev, DateTime day) {
    final start = DateTime.tryParse(ev['tanggal_mulai']?.toString() ?? '');
    if (start == null) return false;
    final rawEnd = ev['tanggal_selesai']?.toString();
    final end = (rawEnd != null && rawEnd.isNotEmpty)
        ? (DateTime.tryParse(rawEnd) ?? start)
        : start;
    final d = DateTime(day.year, day.month, day.day);
    final s = DateTime(start.year, start.month, start.day);
    final e = DateTime(end.year, end.month, end.day);
    return !d.isBefore(s) && !d.isAfter(e);
  }

  String _formatDateLabel(Map<String, dynamic> ev) {
    final start = DateTime.tryParse(ev['tanggal_mulai']?.toString() ?? '');
    if (start == null) return '-';
    final rawEnd = ev['tanggal_selesai']?.toString();
    final end = (rawEnd != null && rawEnd.isNotEmpty)
        ? DateTime.tryParse(rawEnd)
        : null;
    if (end == null ||
        (end.year == start.year && end.month == start.month && end.day == start.day)) {
      return '${start.day} ${_shortMonths[start.month - 1]}';
    }
    if (end.month == start.month && end.year == start.year) {
      return '${start.day}–${end.day} ${_shortMonths[start.month - 1]}';
    }
    return '${start.day} ${_shortMonths[start.month - 1]} – ${end.day} ${_shortMonths[end.month - 1]}';
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final preset = widget.themeController.currentPreset;
    final headerStart = preset.headerStart(isDark);
    final headerEnd = preset.headerEnd(isDark);

    final now = DateTime.now();
    final isCurrentMonth = now.year == _month.year && now.month == _month.month;
    final daysInMonth = DateTime(_month.year, _month.month + 1, 0).day;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarIconBrightness:
            isDark ? Brightness.light : Brightness.dark,
      ),
      child: Scaffold(
        body: FutureBuilder<List<Map<String, dynamic>>>(
          future: _future,
          builder: (context, snap) {
            final allEvents = snap.data ?? [];
            final visibleEvents = _selectedDay == null
                ? allEvents
                : allEvents
                    .where((ev) => _eventOccursOnDay(
                        ev, DateTime(_month.year, _month.month, _selectedDay!)))
                    .toList();

            if (snap.connectionState != ConnectionState.waiting && !snap.hasError) {
              _flushPendingScroll();
            }

            final sheetBg = isDark ? const Color(0xFF0F172A) : Colors.white;
            return Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [headerStart, headerEnd],
                ),
              ),
              child: CustomPaint(
                painter: HeaderTexturePainter(isDark: isDark),
                child: Column(
                  children: [
                  // Unified Colored Header: AppBar + Month Switcher + Date Strip (no dividers)
                  SafeArea(
                    bottom: false,
                    child: Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(8, 4, 8, 2),
                          child: Row(
                            children: [
                              IconButton(
                                icon: const Icon(
                                  Icons.arrow_back_ios_new_rounded,
                                  size: 19,
                                  color: Colors.white,
                                ),
                                onPressed: () => Navigator.pop(context),
                              ),
                              const Expanded(
                                child: Text(
                                  'Kalender Akademik',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.3,
                                  ),
                                ),
                              ),
                              IconButton(
                                tooltip: 'Perbarui dari Server',
                                icon: _refreshing
                                    ? const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : const Icon(
                                        Icons.refresh_rounded,
                                        size: 21,
                                        color: Colors.white,
                                      ),
                                onPressed: _refreshing ? null : _refresh,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(12, 0, 12, 14),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              IconButton(
                                tooltip: 'Bulan Sebelumnya',
                                onPressed: () => _changeMonth(-1),
                                icon: const Icon(
                                  Icons.chevron_left_rounded,
                                  size: 26,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(width: 8),
                              SizedBox(
                                width: 152,
                                child: Column(
                                  children: [
                                    Text(
                                      '${_monthNames[_month.month - 1]} ${_month.year}',
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 16,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: -0.2,
                                      ),
                                    ),
                                    if (isCurrentMonth)
                                      Text(
                                        'Bulan Ini',
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w600,
                                          color: Colors.white.withValues(alpha: 0.85),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              IconButton(
                                tooltip: 'Bulan Selanjutnya',
                                onPressed: () => _changeMonth(1),
                                icon: const Icon(
                                  Icons.chevron_right_rounded,
                                  size: 26,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(
                          height: 76,
                          child: ListView.separated(
                            controller: _dateScrollCtrl,
                            scrollDirection: Axis.horizontal,
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            itemCount: daysInMonth,
                            separatorBuilder: (_, _) => const SizedBox(width: 10),
                            itemBuilder: (context, index) {
                              final day = index + 1;
                              final date = DateTime(_month.year, _month.month, day);
                              final isToday = isCurrentMonth && now.day == day;
                              final isSelected = _selectedDay == day;
                              final activeStyle =
                                  isSelected || (_selectedDay == null && isToday);
                              final dayEvents = allEvents
                                  .where((ev) => _eventOccursOnDay(ev, date))
                                  .toList();
                              final dotColors = dayEvents
                                  .map((ev) =>
                                      _categoryColor(ev['kategori']?.toString() ?? ''))
                                  .toSet()
                                  .take(3)
                                  .toList();

                              return InkWell(
                                borderRadius: BorderRadius.circular(16),
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  setState(() {
                                    _selectedDay = isSelected ? null : day;
                                  });
                                },
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 180),
                                  width: 52,
                                  decoration: BoxDecoration(
                                    color: activeStyle
                                        ? Colors.white
                                        : Colors.white.withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(16),
                                    border: activeStyle
                                        ? null
                                        : Border.all(
                                            color: isToday
                                                ? Colors.white.withValues(alpha: 0.65)
                                                : Colors.white.withValues(alpha: 0.18),
                                          ),
                                  ),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        _shortWeekday(date),
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w600,
                                          color: activeStyle
                                              ? preset.seedColor.withValues(alpha: 0.85)
                                              : Colors.white.withValues(alpha: 0.82),
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        '$day',
                                        style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w800,
                                          color: activeStyle
                                              ? preset.seedColor
                                              : Colors.white,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      if (dotColors.isNotEmpty)
                                        Row(
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          children: dotColors
                                              .map((c) => Container(
                                                    width: 4.5,
                                                    height: 4.5,
                                                    margin:
                                                        const EdgeInsets.symmetric(
                                                            horizontal: 1),
                                                    decoration: BoxDecoration(
                                                      color: activeStyle
                                                          ? c
                                                          : Colors.white,
                                                      shape: BoxShape.circle,
                                                    ),
                                                  ))
                                              .toList(),
                                        )
                                      else
                                        const SizedBox(height: 4.5),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: 20),
                      ],
                    ),
                  ),

                // White/Dark Rounded Sheet Content Area on top of Colored Header
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: sheetBg,
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(28),
                      ),
                    ),
                    child: ClipRRect(
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(28),
                      ),
                      child: Builder(
                        builder: (context) {
                          if (snap.connectionState == ConnectionState.waiting) {
                            return const Center(child: CircularProgressIndicator());
                          }
                          if (snap.hasError) {
                            return ErrorView(
                                message: snap.error.toString(), onRetry: _refresh);
                          }
                          return RefreshIndicator(
                            onRefresh: _refresh,
                            child: ListView(
                              physics: const AlwaysScrollableScrollPhysics(),
                              padding: const EdgeInsets.fromLTRB(20, 22, 20, 32),
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  _selectedDay != null
                                      ? 'Kegiatan $_selectedDay ${_monthNames[_month.month - 1]}'
                                      : 'Agenda ${_monthNames[_month.month - 1]}',
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w800,
                                    color: cs.primary,
                                  ),
                                ),
                                if (_selectedDay != null)
                                  GestureDetector(
                                    onTap: () =>
                                        setState(() => _selectedDay = null),
                                    child: Text(
                                      'Tampilkan Bulan Ini',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: cs.primary,
                                      ),
                                    ),
                                  )
                                else
                                  Text(
                                    '${visibleEvents.length} Kegiatan',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                      color: isDark
                                          ? Colors.grey.shade400
                                          : Colors.grey.shade500,
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            if (visibleEvents.isEmpty)
                              Padding(
                                padding: const EdgeInsets.symmetric(vertical: 36),
                                child: Column(
                                  children: [
                                    Icon(Icons.event_available_rounded,
                                        size: 40, color: Colors.grey.shade400),
                                    const SizedBox(height: 8),
                                    Text(
                                      _selectedDay != null
                                          ? 'Tidak ada agenda pada tanggal $_selectedDay.'
                                          : 'Tidak ada agenda pada bulan ini.',
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: Colors.grey.shade500,
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            else
                              ...List.generate(visibleEvents.length, (i) {
                                final ev = visibleEvents[i];
                                final kategori =
                                    ev['kategori']?.toString() ?? 'Akademik';
                                final color = _categoryColor(kategori);
                                final badgeTextColor = isDark
                                    ? (Color.lerp(color, Colors.white, 0.35) ?? color)
                                    : color;
                                return Padding(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 10),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      SizedBox(
                                        width: 96,
                                        child: Text(
                                          _formatDateLabel(ev),
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w500,
                                            color: isDark
                                                ? Colors.grey.shade400
                                                : Colors.grey.shade600,
                                            height: 1.35,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              ev['keterangan']?.toString() ??
                                                  '-',
                                              style: const TextStyle(
                                                fontSize: 13.5,
                                                fontWeight: FontWeight.w500,
                                                height: 1.35,
                                              ),
                                            ),
                                            const SizedBox(height: 5),
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      horizontal: 8,
                                                      vertical: 2.5),
                                              decoration: BoxDecoration(
                                                color: color.withValues(
                                                    alpha: isDark ? 0.22 : 0.12),
                                                borderRadius:
                                                    BorderRadius.circular(6),
                                              ),
                                              child: Text(
                                                kategori,
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w700,
                                                  color: badgeTextColor,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          ],
        ),
        ),
        );
          },
        ),
      ),
    );
  }
}

