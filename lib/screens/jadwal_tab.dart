import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../widgets/common_views.dart';

class JadwalTab extends StatefulWidget {
  final ApiService api;
  final ThemeController themeController;
  final VoidCallback onBack;

  const JadwalTab({
    super.key,
    required this.api,
    required this.themeController,
    required this.onBack,
  });

  @override
  State<JadwalTab> createState() => JadwalTabState();
}

class JadwalTabState extends State<JadwalTab> {
  // Friday has no KBM, so only 6 teaching days are shown.
  static const _weekOrder = [
    'Sabtu',
    'Ahad',
    'Senin',
    'Selasa',
    'Rabu',
    'Kamis',
  ];

  late final String _todayName;
  late final List<String> _orderedDays;
  late String _selectedDay;
  bool _refreshing = false;
  late Future<List<Map<String, dynamic>>> _future;

  @override
  void initState() {
    super.initState();
    _todayName = _resolveTodayName();
    final idx = _weekOrder.indexOf(_todayName);
    _orderedDays = idx >= 0
        ? [..._weekOrder.sublist(idx), ..._weekOrder.sublist(0, idx)]
        : List<String>.from(_weekOrder);
    _selectedDay = _orderedDays.first;
    _future = widget.api.fetchJadwal();
  }

  String _resolveTodayName() {
    return switch (DateTime.now().weekday) {
      DateTime.saturday => 'Sabtu',
      DateTime.sunday => 'Ahad',
      DateTime.monday => 'Senin',
      DateTime.tuesday => 'Selasa',
      DateTime.wednesday => 'Rabu',
      DateTime.thursday => 'Kamis',
      DateTime.friday => 'Sabtu', // Friday is off -> start from Saturday
      _ => 'Senin',
    };
  }

  Future<void> _refresh() async {
    if (_refreshing) return;
    HapticFeedback.selectionClick();
    final next = widget.api.fetchJadwal(forceRefresh: true);
    setState(() {
      _refreshing = true;
      _future = next;
    });
    try {
      await next;
      if (mounted) {
        showRefreshNotice(context, 'Jadwal mengajar berhasil diperbarui.');
      }
    } catch (_) {
      if (mounted) {
        showRefreshNotice(
          context,
          'Gagal memperbarui jadwal mengajar.',
          isError: true,
        );
      }
    } finally {
      if (mounted) setState(() => _refreshing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final preset = widget.themeController.currentPreset;
    final headerStart = preset.headerStart(isDark);
    final headerEnd = preset.headerEnd(isDark);
    final sheetBg = isDark ? const Color(0xFF0D1117) : Colors.white;
    final isFriday = DateTime.now().weekday == DateTime.friday;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarIconBrightness:
            isDark ? Brightness.light : Brightness.dark,
      ),
      child: FutureBuilder<List<Map<String, dynamic>>>(
        future: _future,
        builder: (context, snap) {
          final allItems = snap.data ?? [];
          final items = allItems.where((e) => e['day'] == _selectedDay).toList()
            ..sort((a, b) {
              final ha = int.tryParse(a['hour']?.toString() ?? '') ?? 0;
              final hb = int.tryParse(b['hour']?.toString() ?? '') ?? 0;
              return ha.compareTo(hb);
            });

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
                  SafeArea(
                    bottom: false,
                    child: Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(8, 4, 8, 2),
                          child: Row(
                            children: [
                              IconButton(
                                tooltip: 'Kembali ke Beranda',
                                icon: const Icon(
                                  Icons.arrow_back_ios_new_rounded,
                                  size: 19,
                                  color: Colors.white,
                                ),
                                onPressed: widget.onBack,
                              ),
                              const Expanded(
                                child: Text(
                                  'Jadwal Mengajar',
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
                                tooltip: 'Muat Ulang Jadwal',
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
                        SizedBox(
                          height: 48,
                          child: ListView.separated(
                            clipBehavior: Clip.none,
                            scrollDirection: Axis.horizontal,
                            padding: const EdgeInsets.fromLTRB(20, 6, 20, 2),
                            itemCount: _orderedDays.length,
                            separatorBuilder: (_, _) => const SizedBox(width: 8),
                            itemBuilder: (context, i) {
                              final d = _orderedDays[i];
                              final selected = _selectedDay == d;
                              final isToday = !isFriday && d == _todayName;

                              return Stack(
                                clipBehavior: Clip.none,
                                children: [
                                  InkWell(
                                    borderRadius: BorderRadius.circular(20),
                                    onTap: () {
                                      HapticFeedback.selectionClick();
                                      setState(() => _selectedDay = d);
                                    },
                                    child: AnimatedContainer(
                                      duration:
                                          const Duration(milliseconds: 180),
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 18),
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        color: selected
                                            ? Colors.white
                                            : Colors.white
                                                .withValues(alpha: 0.14),
                                        borderRadius: BorderRadius.circular(20),
                                        border: selected
                                            ? null
                                            : Border.all(
                                                color: Colors.white
                                                    .withValues(alpha: 0.22),
                                              ),
                                      ),
                                      child: Text(
                                        d,
                                        style: TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: selected
                                              ? FontWeight.w800
                                              : FontWeight.w600,
                                          color: selected
                                              ? preset.seedColor
                                              : Colors.white,
                                        ),
                                      ),
                                    ),
                                  ),
                                  if (isToday)
                                    Positioned(
                                      top: -6,
                                      right: -2,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 6, vertical: 1.5),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFF10B981),
                                          borderRadius:
                                              BorderRadius.circular(8),
                                          border: Border.all(
                                            color: headerStart,
                                            width: 1.4,
                                          ),
                                        ),
                                        child: const Text(
                                          'Hari ini',
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 8.5,
                                            fontWeight: FontWeight.w800,
                                            height: 1.1,
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: 18),
                      ],
                    ),
                  ),

                  // Rounded Sheet Content Area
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
                              return const Center(
                                  child: CircularProgressIndicator());
                            }
                            if (snap.hasError) {
                              return ErrorView(
                                  message: snap.error.toString(),
                                  onRetry: _refresh);
                            }
                            if (items.isEmpty) {
                              return EmptyView(
                                icon: Icons.event_available_rounded,
                                message:
                                    'Tidak ada jadwal mengajar pada hari $_selectedDay.',
                              );
                            }

                            return RefreshIndicator(
                              onRefresh: _refresh,
                              child: ListView(
                                physics: const AlwaysScrollableScrollPhysics(),
                                padding:
                                    const EdgeInsets.fromLTRB(20, 22, 20, 108),
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        'Jadwal $_selectedDay',
                                        style: TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w800,
                                          color: cs.primary,
                                        ),
                                      ),
                                      Text(
                                        '${items.length} Jam Pelajaran',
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
                                  const SizedBox(height: 14),
                                  ...List.generate(items.length, (i) {
                                    final it = items[i];
                                    final isSub = it['is_substitute'] == true;
                                    final origTeacher =
                                        it['original_teacher_name']
                                                ?.toString() ??
                                            '';
                                    final subDateLabel =
                                        it['substitute_date_label']
                                                ?.toString() ??
                                            '';
                                    final kelasText =
                                        '${it['tingkat'] ?? '-'}-${it['abjad'] ?? '-'}';
                                    const subAccent = Color(0xFFD97706);
                                    final accentColor =
                                        isSub ? subAccent : cs.primary;
                                    final stripColor =
                                        isSub ? subAccent : preset.seedColor;
                                    final cardBg = isSub
                                        ? subAccent.withValues(
                                            alpha: isDark ? 0.13 : 0.06)
                                        : (isDark
                                            ? const Color(0xFF161B22)
                                            : const Color(0xFFF8FAFC));
                                    final cardBorder = isSub
                                        ? subAccent.withValues(
                                            alpha: isDark ? 0.48 : 0.40)
                                        : (isDark
                                            ? Colors.white
                                                .withValues(alpha: 0.08)
                                            : Colors.grey.shade200);

                                    return Container(
                                      margin: const EdgeInsets.only(bottom: 12),
                                      decoration: BoxDecoration(
                                        color: cardBg,
                                        borderRadius: BorderRadius.circular(18),
                                        border: Border.all(color: cardBorder),
                                        boxShadow: isDark
                                            ? null
                                            : [
                                                BoxShadow(
                                                  color: Colors.black
                                                      .withValues(alpha: 0.03),
                                                  blurRadius: 10,
                                                  offset: const Offset(0, 4),
                                                ),
                                              ],
                                      ),
                                      child: ClipRRect(
                                        borderRadius: BorderRadius.circular(18),
                                        child: IntrinsicHeight(
                                          child: Row(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.stretch,
                                            children: [
                                              Container(
                                                width: 4.5,
                                                color: stripColor,
                                              ),
                                              Expanded(
                                                child: Padding(
                                                  padding:
                                                      const EdgeInsets.all(15),
                                                  child: Row(
                                                    children: [
                                                      Expanded(
                                                        child: Column(
                                                          crossAxisAlignment:
                                                              CrossAxisAlignment
                                                                  .start,
                                                          children: [
                                                            Wrap(
                                                              spacing: 6,
                                                              runSpacing: 4,
                                                              crossAxisAlignment:
                                                                  WrapCrossAlignment
                                                                      .center,
                                                              children: [
                                                                Container(
                                                                  padding: const EdgeInsets
                                                                      .symmetric(
                                                                    horizontal:
                                                                        9,
                                                                    vertical: 3,
                                                                  ),
                                                                  decoration:
                                                                      BoxDecoration(
                                                                    color: accentColor
                                                                        .withValues(
                                                                            alpha:
                                                                                isDark ? 0.20 : 0.12),
                                                                    borderRadius:
                                                                        BorderRadius.circular(
                                                                            7),
                                                                  ),
                                                                  child: Text(
                                                                    'Jam ${it['hour']}',
                                                                    style:
                                                                        TextStyle(
                                                                      fontSize:
                                                                          11.5,
                                                                      fontWeight:
                                                                          FontWeight
                                                                              .w800,
                                                                      color:
                                                                          accentColor,
                                                                    ),
                                                                  ),
                                                                ),
                                                                if (isSub)
                                                                  Container(
                                                                    padding: const EdgeInsets
                                                                        .symmetric(
                                                                      horizontal:
                                                                          8,
                                                                      vertical:
                                                                          3,
                                                                    ),
                                                                    decoration:
                                                                        BoxDecoration(
                                                                      color: subAccent
                                                                          .withValues(
                                                                              alpha: isDark ? 0.25 : 0.15),
                                                                      borderRadius:
                                                                          BorderRadius.circular(
                                                                              7),
                                                                    ),
                                                                    child:
                                                                        const Text(
                                                                      'Pengganti',
                                                                      style:
                                                                          TextStyle(
                                                                        fontSize:
                                                                            10.5,
                                                                        fontWeight:
                                                                            FontWeight.w800,
                                                                        color:
                                                                            subAccent,
                                                                      ),
                                                                    ),
                                                                  ),
                                                              ],
                                                            ),
                                                            const SizedBox(
                                                                height: 8),
                                                            Text(
                                                              it['mapel_nama']
                                                                      ?.toString() ??
                                                                  '-',
                                                              style:
                                                                  const TextStyle(
                                                                fontSize: 14,
                                                                fontWeight:
                                                                    FontWeight
                                                                        .w600,
                                                                letterSpacing:
                                                                    -0.1,
                                                              ),
                                                            ),
                                                            if (isSub &&
                                                                (origTeacher
                                                                        .isNotEmpty ||
                                                                    subDateLabel
                                                                        .isNotEmpty)) ...[
                                                              const SizedBox(
                                                                  height: 4),
                                                              Text(
                                                                origTeacher
                                                                        .isNotEmpty
                                                                    ? 'Menggantikan $origTeacher${subDateLabel.isNotEmpty ? ' • $subDateLabel' : ''}'
                                                                    : subDateLabel,
                                                                style:
                                                                    TextStyle(
                                                                  fontSize:
                                                                      11.5,
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .w600,
                                                                  color: isDark
                                                                      ? Colors
                                                                          .amber
                                                                          .shade300
                                                                      : const Color(
                                                                          0xFFB45309),
                                                                ),
                                                              ),
                                                            ],
                                                          ],
                                                        ),
                                                      ),
                                                      const SizedBox(width: 12),
                                                      Container(
                                                        padding: const EdgeInsets
                                                            .symmetric(
                                                          horizontal: 12,
                                                          vertical: 8,
                                                        ),
                                                        decoration:
                                                            BoxDecoration(
                                                          color: accentColor
                                                              .withValues(
                                                                  alpha: isDark
                                                                      ? 0.16
                                                                      : 0.09),
                                                          borderRadius:
                                                              BorderRadius
                                                                  .circular(12),
                                                        ),
                                                        child: Text(
                                                          kelasText,
                                                          style: TextStyle(
                                                            fontSize: 16,
                                                            fontWeight:
                                                                FontWeight.w800,
                                                            color: accentColor,
                                                            letterSpacing: -0.3,
                                                          ),
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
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
    );
  }
}
