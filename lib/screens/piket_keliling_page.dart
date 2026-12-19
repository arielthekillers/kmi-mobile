import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../widgets/common_views.dart';

class PiketKelilingPage extends StatefulWidget {
  final ApiService api;
  final ThemeController themeController;
  final VoidCallback onOpenAbsensiMengajar;

  const PiketKelilingPage({
    super.key,
    required this.api,
    required this.themeController,
    required this.onOpenAbsensiMengajar,
  });

  @override
  State<PiketKelilingPage> createState() => _PiketKelilingPageState();
}

class _PiketKelilingPageState extends State<PiketKelilingPage> {
  bool _loading = true;
  bool _refreshing = false;
  String? _error;
  Map<String, dynamic>? _data;
  int _selectedHour = 1;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool notify = false}) async {
    if (notify) {
      if (_refreshing) return;
      setState(() => _refreshing = true);
    } else {
      setState(() {
        _loading = true;
        _error = null;
      });
    }

    try {
      final res = await widget.api.getPiketKeliling();
      if (!mounted) return;
      final items =
          (res['items'] as List? ?? []).cast<Map<String, dynamic>>();
      final curHour = res['current_hour'] as int?;
      final availableHours = items
          .map((e) => int.tryParse(e['hour']?.toString() ?? '') ?? 0)
          .where((h) => h > 0)
          .toSet()
          .toList()
        ..sort();

      setState(() {
        _data = res;
        if (curHour != null && availableHours.contains(curHour)) {
          _selectedHour = curHour;
        } else if (availableHours.isNotEmpty &&
            !availableHours.contains(_selectedHour)) {
          final assigned = items.firstWhere(
            (e) => e['is_assigned_session'] == true,
            orElse: () => items.first,
          );
          _selectedHour =
              int.tryParse(assigned['hour']?.toString() ?? '') ??
                  availableHours.first;
        }
        _loading = false;
        _refreshing = false;
      });
      if (notify) {
        showRefreshNotice(context, 'Data Piket Keliling berhasil diperbarui.');
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _loading = false;
        _refreshing = false;
      });
      if (notify) {
        showRefreshNotice(
          context,
          'Gagal memperbarui data Piket Keliling.',
          isError: true,
        );
      }
    }
  }

  (String, Color) _statusBadge(Map<String, dynamic> it) {
    final status = it['status']?.toString();
    final ketepatan = it['ketepatan']?.toString();
    if (status == null || status.isEmpty) {
      return ('Belum Dicatat', Colors.grey);
    }
    if (status == 'hadir') {
      if (ketepatan == 'terlambat') {
        final jam = it['jam_datang']?.toString() ?? '';
        return (jam.isNotEmpty ? 'Terlambat ($jam)' : 'Terlambat', Colors.orange);
      }
      return ('Hadir', const Color(0xFF059669));
    }
    if (status == 'izin') return ('Izin', const Color(0xFF2563EB));
    if (status == 'sakit') return ('Sakit', const Color(0xFF7C3AED));
    return ('Alpa', Colors.redAccent);
  }

  Future<void> _openRecordSheet(Map<String, dynamic> item) async {
    HapticFeedback.selectionClick();
    final teachers = (_data?['teachers'] as List? ?? [])
        .cast<Map<String, dynamic>>();
    final date = _data?['date']?.toString() ?? '';

    String status = item['status']?.toString() ?? 'hadir';
    String ketepatan = item['ketepatan']?.toString() ?? 'tepat_waktu';
    final jamDatangCtrl =
        TextEditingController(text: item['jam_datang']?.toString() ?? '');
    int? substituteId = item['pengajar_pengganti'] is int
        ? item['pengajar_pengganti'] as int
        : int.tryParse(item['pengajar_pengganti']?.toString() ?? '');
    bool saving = false;

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        final cs = Theme.of(ctx).colorScheme;
        final isDark = Theme.of(ctx).brightness == Brightness.dark;
        final fill =
            isDark ? const Color(0xFF1F242D) : const Color(0xFFF3F4F6);
        final muted = isDark ? Colors.grey.shade400 : Colors.grey.shade600;

        return StatefulBuilder(
          builder: (ctx, setSheet) => Padding(
            padding: EdgeInsets.fromLTRB(
              18,
              0,
              18,
              MediaQuery.of(ctx).viewInsets.bottom + 24,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Kelas ${item['kelas_label']} • Jam ${item['hour']}',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: cs.primary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    item['mapel_nama']?.toString() ?? '-',
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                  Text(
                    item['teacher_nama']?.toString() ?? '-',
                    style: TextStyle(fontSize: 12.5, color: muted),
                  ),
                  const SizedBox(height: 16),

                  Text(
                    'Status Kehadiran',
                    style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: muted),
                  ),
                  const SizedBox(height: 7),
                  Row(
                    children: [
                      ('hadir', 'Hadir', const Color(0xFF059669)),
                      ('izin', 'Izin', const Color(0xFF2563EB)),
                      ('sakit', 'Sakit', const Color(0xFF7C3AED)),
                      ('alpa', 'Alpa', Colors.redAccent),
                    ].map((opt) {
                      final active = status == opt.$1;
                      return Expanded(
                        child: Padding(
                          padding: EdgeInsets.only(
                              right: opt.$1 == 'alpa' ? 0 : 6),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(10),
                            onTap: () => setSheet(() => status = opt.$1),
                            child: Container(
                              padding:
                                  const EdgeInsets.symmetric(vertical: 9),
                              decoration: BoxDecoration(
                                color: active
                                    ? opt.$3.withValues(
                                        alpha: isDark ? 0.24 : 0.12)
                                    : fill,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: active
                                      ? opt.$3.withValues(alpha: 0.7)
                                      : Colors.transparent,
                                ),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                opt.$2,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: active
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: active ? opt.$3 : muted,
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),

                  if (status == 'hadir') ...[
                    const SizedBox(height: 14),
                    Text(
                      'Ketepatan Waktu',
                      style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: muted),
                    ),
                    const SizedBox(height: 7),
                    Row(
                      children: [
                        ('tepat_waktu', 'Tepat Waktu', const Color(0xFF059669)),
                        ('terlambat', 'Terlambat', Colors.orange),
                      ].map((opt) {
                        final active = ketepatan == opt.$1;
                        return Expanded(
                          child: Padding(
                            padding: EdgeInsets.only(
                                right: opt.$1 == 'terlambat' ? 0 : 8),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(10),
                              onTap: () => setSheet(() => ketepatan = opt.$1),
                              child: Container(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 9),
                                decoration: BoxDecoration(
                                  color: active
                                      ? opt.$3.withValues(
                                          alpha: isDark ? 0.24 : 0.12)
                                      : fill,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: active
                                        ? opt.$3.withValues(alpha: 0.7)
                                        : Colors.transparent,
                                  ),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  opt.$2,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: active
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                    color: active ? opt.$3 : muted,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    if (ketepatan == 'terlambat') ...[
                      const SizedBox(height: 12),
                      Text(
                        'Jam Datang (Opsional)',
                        style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: muted),
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        controller: jamDatangCtrl,
                        style: const TextStyle(fontSize: 13),
                        decoration: InputDecoration(
                          hintText: 'Contoh: 07:15',
                          hintStyle: TextStyle(fontSize: 12.5, color: muted),
                          filled: true,
                          fillColor: fill,
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 12),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                    ],
                  ] else ...[
                    const SizedBox(height: 14),
                    Text(
                      'Pengajar Pengganti (Opsional)',
                      style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: muted),
                    ),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<int?>(
                      initialValue: substituteId,
                      isExpanded: true,
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: fill,
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 11),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                      ),
                      items: [
                        const DropdownMenuItem<int?>(
                          value: null,
                          child: Text('Tidak ada pengganti',
                              style: TextStyle(fontSize: 13)),
                        ),
                        ...teachers.map((t) => DropdownMenuItem<int?>(
                              value: t['id'] as int,
                              child: Text(
                                t['nama']?.toString() ?? '',
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 13),
                              ),
                            )),
                      ],
                      onChanged: (v) => setSheet(() => substituteId = v),
                    ),
                  ],

                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    height: 46,
                    child: FilledButton(
                      onPressed: saving
                          ? null
                          : () async {
                              setSheet(() => saving = true);
                              try {
                                await widget.api.savePiketAttendance({
                                  'date': date,
                                  'kelas_id': item['kelas_id'],
                                  'hour': item['hour'],
                                  'teacher_id': item['teacher_id'],
                                  'status': status,
                                  if (status == 'hadir') 'ketepatan': ketepatan,
                                  if (status == 'hadir' &&
                                      ketepatan == 'terlambat')
                                    'jam_datang': jamDatangCtrl.text.trim(),
                                  if (status != 'hadir' && substituteId != null)
                                    'pengajar_pengganti': substituteId,
                                });
                                if (ctx.mounted) Navigator.pop(ctx, true);
                              } catch (e) {
                                setSheet(() => saving = false);
                                if (ctx.mounted) {
                                  ScaffoldMessenger.of(ctx).showSnackBar(
                                    SnackBar(
                                      content: Text(e
                                          .toString()
                                          .replaceFirst('Exception: ', '')),
                                      behavior: SnackBarBehavior.floating,
                                    ),
                                  );
                                }
                              }
                            },
                      style: FilledButton.styleFrom(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(13),
                        ),
                      ),
                      child: saving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.white),
                            )
                          : const Text(
                              'Simpan Absensi',
                              style: TextStyle(
                                  fontSize: 13.5, fontWeight: FontWeight.w700),
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );

    jamDatangCtrl.dispose();
    if (saved == true && mounted) {
      showRefreshNotice(context, 'Absensi berhasil disimpan.');
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final preset = widget.themeController.currentPreset;
    final cardBg = isDark ? const Color(0xFF161B22) : const Color(0xFFF8FAFC);
    final cardBorder =
        isDark ? Colors.white.withValues(alpha: 0.08) : Colors.grey.shade200;

    final authorized = _data?['authorized'] == true;
    final allItems =
        (_data?['items'] as List? ?? []).cast<Map<String, dynamic>>();
    final hours = allItems
        .map((e) => int.tryParse(e['hour']?.toString() ?? '') ?? 0)
        .where((h) => h > 0)
        .toSet()
        .toList()
      ..sort();
    final curHour = _data?['current_hour'] as int?;
    final visibleItems = allItems
        .where((e) => (int.tryParse(e['hour']?.toString() ?? '') ?? 0) == _selectedHour)
        .toList();

    Widget? headerBottom;
    if (authorized && hours.isNotEmpty) {
      headerBottom = SizedBox(
        height: 44,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          itemCount: hours.length,
          separatorBuilder: (_, _) => const SizedBox(width: 8),
          itemBuilder: (_, i) {
            final h = hours[i];
            final active = h == _selectedHour;
            final isNow = curHour != null && h == curHour;
            return InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () {
                HapticFeedback.selectionClick();
                setState(() => _selectedHour = h);
              },
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: active
                      ? Colors.white
                      : Colors.white.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: active
                        ? Colors.white
                        : Colors.white.withValues(alpha: 0.24),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Jam $h',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: active ? preset.seedColor : Colors.white,
                      ),
                    ),
                    if (isNow) ...[
                      const SizedBox(width: 6),
                      Container(
                        width: 7,
                        height: 7,
                        decoration: const BoxDecoration(
                          color: Color(0xFF10B981),
                          shape: BoxShape.circle,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        ),
      );
    }

    return Scaffold(
      body: ThemedTabScaffold(
        themeController: widget.themeController,
        title: 'Piket Keliling',
        onBack: () => Navigator.of(context).pop(),
        onRefresh: () => _load(notify: true),
        refreshing: _refreshing,
        headerBottom: headerBottom,
        body: Builder(
          builder: (context) {
            if (_loading) {
              return const Center(child: CircularProgressIndicator());
            }
            if (_error != null) {
              return ErrorView(message: _error!, onRetry: () => _load());
            }
            if (!authorized) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircleAvatar(
                        radius: 34,
                        backgroundColor: cs.primary.withValues(alpha: 0.12),
                        child: Icon(Icons.badge_outlined,
                            size: 34, color: cs.primary),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Khusus Petugas Piket Keliling',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _data?['message']?.toString() ??
                            'Halaman ini hanya untuk petugas Piket Keliling. Jika ingin melihat absensi Anda, buka menu Absensi Mengajar.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13,
                          height: 1.5,
                          color: isDark
                              ? Colors.grey.shade400
                              : Colors.grey.shade600,
                        ),
                      ),
                      const SizedBox(height: 20),
                      FilledButton.icon(
                        onPressed: widget.onOpenAbsensiMengajar,
                        icon: const Icon(Icons.fact_check_rounded, size: 18),
                        label: const Text(
                          'Buka Absensi Mengajar',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }

            if (visibleItems.isEmpty) {
              return const EmptyView(
                icon: Icons.event_available_rounded,
                message: 'Tidak ada jadwal KBM pada jam ini.',
              );
            }

            return RefreshIndicator(
              onRefresh: () => _load(notify: true),
              child: ListView.separated(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 18, 16, 36),
                itemCount: visibleItems.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (_, i) {
                  final it = visibleItems[i];
                  final badge = _statusBadge(it);
                  final canRecord = it['can_record'] == true;
                  final isRecorded = it['status'] != null;

                  return Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: cardBg,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: cardBorder),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 9, vertical: 3.5),
                              decoration: BoxDecoration(
                                color: cs.primary
                                    .withValues(alpha: isDark ? 0.18 : 0.10),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                'Kelas ${it['kelas_label']}',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                  color: cs.primary,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 3),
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
                        const SizedBox(height: 8),
                        Text(
                          it['mapel_nama']?.toString() ?? '-',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          it['teacher_nama']?.toString() ?? '-',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: isDark
                                ? Colors.grey.shade400
                                : Colors.grey.shade600,
                          ),
                        ),
                        const SizedBox(height: 10),
                        if (canRecord)
                          SizedBox(
                            width: double.infinity,
                            height: 38,
                            child: isRecorded
                                ? OutlinedButton.icon(
                                    onPressed: () => _openRecordSheet(it),
                                    icon: const Icon(Icons.edit_rounded,
                                        size: 16),
                                    label: const Text('Ubah Absensi',
                                        style: TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w700)),
                                  )
                                : FilledButton.icon(
                                    onPressed: () => _openRecordSheet(it),
                                    icon: const Icon(
                                        Icons.check_circle_outline_rounded,
                                        size: 16),
                                    label: const Text('Catat Absensi',
                                        style: TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w700)),
                                  ),
                          )
                        else
                          Text(
                            it['is_assigned_session'] == true
                                ? 'Menunggu jam pelajaran berlangsung'
                                : 'Di luar sesi piket Anda',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontStyle: FontStyle.italic,
                              color: isDark
                                  ? Colors.grey.shade500
                                  : Colors.grey.shade600,
                            ),
                          ),
                      ],
                    ),
                  );
                },
              ),
            );
          },
        ),
      ),
    );
  }
}
