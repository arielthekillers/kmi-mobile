import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../widgets/common_views.dart';

class PerkembanganSantriPage extends StatefulWidget {
  final ApiService api;
  final ThemeController themeController;

  const PerkembanganSantriPage({
    super.key,
    required this.api,
    required this.themeController,
  });

  @override
  State<PerkembanganSantriPage> createState() => _PerkembanganSantriPageState();
}

class _PerkembanganSantriPageState extends State<PerkembanganSantriPage> {
  static const int _pageSize = 15;
  final List<Map<String, dynamic>> _items = [];
  int _page = 1;
  bool _loading = true;
  bool _loadingMore = false;
  bool _hasMore = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadInitial();
  }

  Future<void> _loadInitial({bool notify = false}) async {
    setState(() {
      _loading = true;
      _error = null;
      _page = 1;
    });
    try {
      final res = await widget.api.getStudentDevelopment(
        page: 1,
        limit: _pageSize,
      );
      final list =
          (res['items'] as List? ?? []).cast<Map<String, dynamic>>();
      if (!mounted) return;
      setState(() {
        _items
          ..clear()
          ..addAll(list);
        _hasMore = res['has_more'] == true;
        _loading = false;
      });
      if (notify) {
        showRefreshNotice(context, 'Data perkembangan santri diperbarui.');
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
      if (notify) {
        showRefreshNotice(
          context,
          'Gagal memperbarui data perkembangan santri.',
          isError: true,
        );
      }
    }
  }

  Future<void> _refresh() => _loadInitial(notify: true);

  Future<void> _loadMore() async {
    if (_loadingMore || !_hasMore) return;
    setState(() => _loadingMore = true);
    final nextPage = _page + 1;
    try {
      final res = await widget.api.getStudentDevelopment(
        page: nextPage,
        limit: _pageSize,
      );
      final list =
          (res['items'] as List? ?? []).cast<Map<String, dynamic>>();
      if (!mounted) return;
      setState(() {
        _page = nextPage;
        _items.addAll(list);
        _hasMore = res['has_more'] == true && list.isNotEmpty;
        _loadingMore = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingMore = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Gagal memuat observasi lebih lama.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _openCreate() async {
    HapticFeedback.selectionClick();
    final created = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => CatatObservasiPage(
          api: widget.api,
          themeController: widget.themeController,
        ),
      ),
    );
    if (created == true && mounted) {
      _loadInitial();
    }
  }

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty).toList();
    if (parts.isEmpty) return 'S';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts[0].substring(0, 1) + parts[1].substring(0, 1)).toUpperCase();
  }

  Color _typeColor(String type) {
    return switch (type) {
      'Positif' => const Color(0xFF059669),
      'Perhatian' => const Color(0xFFD97706),
      _ => const Color(0xFF2563EB),
    };
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? const Color(0xFF161B22) : const Color(0xFFF8FAFC);
    final cardBorder =
        isDark ? Colors.white.withValues(alpha: 0.08) : Colors.grey.shade200;

    return Scaffold(
      body: ThemedTabScaffold(
        themeController: widget.themeController,
        title: 'Perkembangan Santri',
        onBack: () => Navigator.of(context).pop(),
        onRefresh: _refresh,
        refreshing: _loading,
        body: Builder(
          builder: (context) {
            if (_loading && _items.isEmpty) {
              return const Center(child: CircularProgressIndicator());
            }
            if (_error != null && _items.isEmpty) {
              return ErrorView(message: _error!, onRetry: _loadInitial);
            }

            return RefreshIndicator(
              onRefresh: _refresh,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 18, 16, 90),
                children: [
                  // Action banner
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: cs.primary.withValues(alpha: isDark ? 0.14 : 0.08),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: cs.primary.withValues(alpha: 0.22),
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Catat Observasi Baru',
                                style: TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Dokumentasikan perkembangan personal santri atau kolektif kelas.',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: isDark
                                      ? Colors.grey.shade300
                                      : Colors.grey.shade700,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        FilledButton.icon(
                          onPressed: _openCreate,
                          icon: const Icon(Icons.add_rounded, size: 18),
                          label: const Text(
                            'Catat',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                          style: FilledButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 10),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Observasi yang Saya Catat',
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        '${_items.length} catatan',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: isDark
                              ? Colors.grey.shade400
                              : Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (_items.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 32),
                      child: EmptyView(
                        icon: Icons.psychology_alt_rounded,
                        message: 'Belum ada catatan observasi yang dibuat.',
                      ),
                    )
                  else ...[
                    ..._items.map((it) {
                      final isCollective = it['is_collective'] == true;
                      final type = it['type']?.toString() ?? 'Informasi';
                      final typeColor = _typeColor(type);
                      final categoryName =
                          it['category_name']?.toString() ?? 'Umum';
                      final targetLabel =
                          it['target_label']?.toString() ?? '-';
                      final dateLabel = it['date_label']?.toString() ?? '';
                      final content = it['content']?.toString() ?? '';
                      final subject = it['subject_name']?.toString() ?? '';

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Material(
                          color: cardBg,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18),
                            side: BorderSide(color: cardBorder),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            onTap: () {
                              HapticFeedback.selectionClick();
                              final id = int.tryParse(
                                      it['id']?.toString() ?? '') ??
                                  0;
                              if (id <= 0) return;
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => PerkembanganSantriDetailPage(
                                    api: widget.api,
                                    themeController: widget.themeController,
                                    observationId: id,
                                    initialItem: it,
                                  ),
                                ),
                              );
                            },
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            CircleAvatar(
                              radius: 20,
                              backgroundColor: (isCollective
                                      ? cs.primary
                                      : typeColor)
                                  .withValues(alpha: isDark ? 0.22 : 0.13),
                              child: isCollective
                                  ? Icon(Icons.groups_rounded,
                                      size: 20, color: cs.primary)
                                  : Text(
                                      _initials(targetLabel),
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w800,
                                        color: typeColor,
                                      ),
                                    ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Wrap(
                                    spacing: 6,
                                    runSpacing: 4,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    children: [
                                      _Pill(
                                        label: isCollective
                                            ? 'Kolektif'
                                            : 'Personal',
                                        color: const Color(0xFF6366F1),
                                        isDark: isDark,
                                      ),
                                      _Pill(
                                        label: type,
                                        color: typeColor,
                                        isDark: isDark,
                                      ),
                                      _Pill(
                                        label: categoryName,
                                        color: Colors.blueGrey,
                                        isDark: isDark,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    targetLabel,
                                    style: const TextStyle(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    content,
                                    style: TextStyle(
                                      fontSize: 13,
                                      height: 1.45,
                                      color: isDark
                                          ? Colors.grey.shade200
                                          : Colors.grey.shade800,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Row(
                                    children: [
                                      Icon(
                                        Icons.calendar_today_rounded,
                                        size: 12,
                                        color: isDark
                                            ? Colors.grey.shade400
                                            : Colors.grey.shade600,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        dateLabel,
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          color: isDark
                                              ? Colors.grey.shade400
                                              : Colors.grey.shade600,
                                        ),
                                      ),
                                      if (subject.isNotEmpty) ...[
                                        const SizedBox(width: 10),
                                        Flexible(
                                          child: Text(
                                            '• $subject',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w600,
                                              color: cs.primary,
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
                          ),
                        ),
                      );
                    }),
                    if (_hasMore)
                      Center(
                        child: _loadingMore
                            ? const Padding(
                                padding: EdgeInsets.all(12),
                                child: SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2.2),
                                ),
                              )
                            : TextButton.icon(
                                onPressed: _loadMore,
                                icon: const Icon(Icons.expand_more_rounded),
                                label: const Text(
                                  'Muat observasi lebih lama',
                                  style: TextStyle(fontWeight: FontWeight.w700),
                                ),
                              ),
                      ),
                  ],
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  final String label;
  final Color color;
  final bool isDark;

  const _Pill({
    required this.label,
    required this.color,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2.5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.22 : 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: isDark ? color.withValues(alpha: 0.95) : color,
        ),
      ),
    );
  }
}

class CatatObservasiPage extends StatefulWidget {
  final ApiService api;
  final ThemeController themeController;

  const CatatObservasiPage({
    super.key,
    required this.api,
    required this.themeController,
  });

  @override
  State<CatatObservasiPage> createState() => _CatatObservasiPageState();
}

class _CatatObservasiPageState extends State<CatatObservasiPage> {
  final _contentCtrl = TextEditingController();
  final _contextCtrl = TextEditingController();

  bool _loadingOptions = true;
  bool _submitting = false;
  String? _loadError;

  List<Map<String, dynamic>> _categories = [];
  List<Map<String, dynamic>> _classes = [];
  List<Map<String, dynamic>> _students = [];
  List<Map<String, dynamic>> _subjects = [];

  String _targetType = 'student'; // 'student' or 'class'
  final Set<int> _selectedStudentIds = {};
  int? _selectedKelasId;
  String _selectedType = 'Positif';
  int? _selectedCategoryId;
  int? _selectedSubjectId;
  DateTime _date = DateTime.now();

  @override
  void initState() {
    super.initState();
    _loadOptions();
  }

  @override
  void dispose() {
    _contentCtrl.dispose();
    _contextCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadOptions() async {
    setState(() {
      _loadingOptions = true;
      _loadError = null;
    });
    try {
      final res = await widget.api.getStudentDevelopmentOptions();
      if (!mounted) return;
      final cats =
          (res['categories'] as List? ?? []).cast<Map<String, dynamic>>();
      setState(() {
        _categories = cats;
        _classes =
            (res['classes'] as List? ?? []).cast<Map<String, dynamic>>();
        _students =
            (res['students'] as List? ?? []).cast<Map<String, dynamic>>();
        _subjects =
            (res['subjects'] as List? ?? []).cast<Map<String, dynamic>>();
        if (cats.isNotEmpty) {
          _selectedCategoryId = int.tryParse(cats.first['id'].toString());
        }
        _loadingOptions = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadError = e.toString();
        _loadingOptions = false;
      });
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2024),
      lastDate: DateTime.now(),
    );
    if (picked != null && mounted) {
      setState(() => _date = picked);
    }
  }

  Future<void> _openStudentPicker() async {
    final searchCtrl = TextEditingController();
    final tempSelected = Set<int>.from(_selectedStudentIds);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        final isDark = Theme.of(ctx).brightness == Brightness.dark;
        final cs = Theme.of(ctx).colorScheme;
        final fieldFill =
            isDark ? const Color(0xFF1F242D) : const Color(0xFFF3F4F6);

        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final q = searchCtrl.text.trim().toLowerCase();
            final list = q.isEmpty
                ? _students.take(40).toList()
                : _students
                    .where((s) =>
                        (s['nama']?.toString().toLowerCase().contains(q) ??
                            false) ||
                        (s['kelas_label']
                                ?.toString()
                                .toLowerCase()
                                .contains(q) ??
                            false))
                    .take(40)
                    .toList();

            return DraggableScrollableSheet(
              expand: false,
              initialChildSize: 0.72,
              maxChildSize: 0.92,
              minChildSize: 0.45,
              builder: (_, scrollCtrl) => Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 0, 18, 10),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Pilih Santri (${tempSelected.length})',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        TextButton(
                          onPressed: () {
                            setState(() {
                              _selectedStudentIds
                                ..clear()
                                ..addAll(tempSelected);
                            });
                            Navigator.pop(ctx);
                          },
                          child: const Text(
                            'Selesai',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 0, 18, 10),
                    child: TextField(
                      controller: searchCtrl,
                      onChanged: (_) => setSheetState(() {}),
                      style: const TextStyle(fontSize: 13),
                      decoration: InputDecoration(
                        hintText: 'Cari nama atau kelas...',
                        hintStyle: const TextStyle(fontSize: 13),
                        prefixIcon: const Icon(Icons.search_rounded, size: 19),
                        filled: true,
                        fillColor: fieldFill,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 10),
                      ),
                    ),
                  ),
                  Expanded(
                    child: ListView.builder(
                      controller: scrollCtrl,
                      itemCount: list.length,
                      itemBuilder: (_, i) {
                        final s = list[i];
                        final id = s['id'] as int;
                        final checked = tempSelected.contains(id);
                        return ListTile(
                          dense: true,
                          onTap: () {
                            HapticFeedback.selectionClick();
                            setSheetState(() {
                              if (checked) {
                                tempSelected.remove(id);
                              } else {
                                tempSelected.add(id);
                              }
                            });
                          },
                          title: Text(
                            s['nama']?.toString() ?? '',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          subtitle: Text(
                            'Kelas ${s['kelas_label'] ?? '-'}',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: isDark
                                  ? Colors.grey.shade400
                                  : Colors.grey.shade600,
                            ),
                          ),
                          trailing: Icon(
                            checked
                                ? Icons.check_circle_rounded
                                : Icons.radio_button_unchecked_rounded,
                            color: checked ? cs.primary : Colors.grey.shade500,
                            size: 20,
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
    searchCtrl.dispose();
  }

  Future<void> _openSimplePicker({
    required String title,
    required List<Map<String, dynamic>> items,
    required String Function(Map<String, dynamic>) labelOf,
    required int? selectedId,
    bool allowNull = false,
    String nullLabel = 'Umum / Di luar KBM',
    required ValueChanged<int?> onSelect,
  }) async {
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        final cs = Theme.of(ctx).colorScheme;
        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(ctx).size.height * 0.55,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Flexible(
                  child: ListView(
                    shrinkWrap: true,
                    children: [
                      if (allowNull)
                        ListTile(
                          dense: true,
                          title: Text(nullLabel,
                              style: const TextStyle(fontSize: 13)),
                          trailing: selectedId == null
                              ? Icon(Icons.check_rounded,
                                  color: cs.primary, size: 19)
                              : null,
                          onTap: () {
                            onSelect(null);
                            Navigator.pop(ctx);
                          },
                        ),
                      ...items.map((it) {
                        final id = it['id'] as int;
                        final active = selectedId == id;
                        return ListTile(
                          dense: true,
                          title: Text(
                            labelOf(it),
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight:
                                  active ? FontWeight.w700 : FontWeight.w500,
                            ),
                          ),
                          trailing: active
                              ? Icon(Icons.check_rounded,
                                  color: cs.primary, size: 19)
                              : null,
                          onTap: () {
                            onSelect(id);
                            Navigator.pop(ctx);
                          },
                        );
                      }),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _submit() async {
    final content = _contentCtrl.text.trim();
    if (_targetType == 'student' && _selectedStudentIds.isEmpty) {
      _showSnack('Pilih minimal satu santri.');
      return;
    }
    if (_targetType == 'class' && _selectedKelasId == null) {
      _showSnack('Pilih kelas untuk observasi kolektif.');
      return;
    }
    if (_selectedCategoryId == null) {
      _showSnack('Pilih kategori observasi.');
      return;
    }
    if (content.isEmpty) {
      _showSnack('Catatan observasi wajib diisi.');
      return;
    }

    setState(() => _submitting = true);
    try {
      final dateStr =
          '${_date.year}-${_date.month.toString().padLeft(2, '0')}-${_date.day.toString().padLeft(2, '0')}';
      await widget.api.createStudentObservation({
        'target_type': _targetType,
        if (_targetType == 'student')
          'student_ids': _selectedStudentIds.toList(),
        if (_selectedKelasId != null) 'kelas_id': _selectedKelasId,
        'type': _selectedType,
        'category_id': _selectedCategoryId,
        if (_selectedSubjectId != null) 'subject_id': _selectedSubjectId,
        'observation_date': dateStr,
        'content': content,
        'context': _contextCtrl.text.trim(),
      });
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _submitting = false);
      _showSnack(e.toString().replaceFirst('Exception: ', ''));
    }
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating),
    );
  }

  Color _typeAccent(String type) {
    return switch (type) {
      'Positif' => const Color(0xFF10B981),
      'Perhatian' => const Color(0xFFF59E0B),
      _ => const Color(0xFF3B82F6),
    };
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fieldFill =
        isDark ? const Color(0xFF161B22) : const Color(0xFFF3F4F6);
    final muted = isDark ? Colors.grey.shade400 : Colors.grey.shade600;

    final selectedClassLabel = _selectedKelasId == null
        ? 'Pilih kelas'
        : 'Kelas ${_classes.firstWhere((k) => k['id'] == _selectedKelasId, orElse: () => {'label': '-'})['label']}';

    final selectedSubjectLabel = _selectedSubjectId == null
        ? 'Umum / Di luar KBM'
        : (_subjects
                .firstWhere(
                  (s) => s['id'] == _selectedSubjectId,
                  orElse: () => {'nama': 'Umum'},
                )['nama']
                ?.toString() ??
            'Umum');

    return Scaffold(
      body: ThemedTabScaffold(
        themeController: widget.themeController,
        title: 'Catat Observasi',
        onBack: () => Navigator.of(context).pop(false),
        body: _loadingOptions
            ? const Center(child: CircularProgressIndicator())
            : _loadError != null
                ? ErrorView(message: _loadError!, onRetry: _loadOptions)
                : ListView(
                    padding: const EdgeInsets.fromLTRB(18, 18, 18, 36),
                    children: [
                      // Minimalist Target Switcher
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: fieldFill,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            _SegmentPill(
                              label: 'Personal (Santri)',
                              icon: Icons.person_outline_rounded,
                              selected: _targetType == 'student',
                              activeColor: cs.primary,
                              isDark: isDark,
                              onTap: () =>
                                  setState(() => _targetType = 'student'),
                            ),
                            _SegmentPill(
                              label: 'Kolektif (Kelas)',
                              icon: Icons.groups_outlined,
                              selected: _targetType == 'class',
                              activeColor: cs.primary,
                              isDark: isDark,
                              onTap: () =>
                                  setState(() => _targetType = 'class'),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Target Picker Row
                      _FieldLabel(
                        text: _targetType == 'student' ? 'Santri' : 'Kelas',
                        color: muted,
                      ),
                      const SizedBox(height: 6),
                      InkWell(
                        borderRadius: BorderRadius.circular(13),
                        onTap: _targetType == 'student'
                            ? _openStudentPicker
                            : () => _openSimplePicker(
                                  title: 'Pilih Kelas',
                                  items: _classes,
                                  labelOf: (k) => 'Kelas ${k['label']}',
                                  selectedId: _selectedKelasId,
                                  onSelect: (id) =>
                                      setState(() => _selectedKelasId = id),
                                ),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 13),
                          decoration: BoxDecoration(
                            color: fieldFill,
                            borderRadius: BorderRadius.circular(13),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                _targetType == 'student'
                                    ? Icons.person_search_rounded
                                    : Icons.class_outlined,
                                size: 18,
                                color: cs.primary,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  _targetType == 'student'
                                      ? (_selectedStudentIds.isEmpty
                                          ? 'Pilih satu atau beberapa santri'
                                          : '${_selectedStudentIds.length} santri dipilih')
                                      : selectedClassLabel,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                    color: (_targetType == 'student' &&
                                                _selectedStudentIds.isEmpty) ||
                                            (_targetType == 'class' &&
                                                _selectedKelasId == null)
                                        ? muted
                                        : null,
                                  ),
                                ),
                              ),
                              Icon(Icons.chevron_right_rounded,
                                  size: 20, color: muted),
                            ],
                          ),
                        ),
                      ),
                      if (_targetType == 'student' &&
                          _selectedStudentIds.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: _selectedStudentIds.map((id) {
                            final st = _students.firstWhere(
                              (e) => e['id'] == id,
                              orElse: () => {'nama': 'Santri #$id'},
                            );
                            return Container(
                              padding: const EdgeInsets.fromLTRB(10, 4, 6, 4),
                              decoration: BoxDecoration(
                                color: cs.primary
                                    .withValues(alpha: isDark ? 0.16 : 0.10),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    st['nama']?.toString() ?? '',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                      color: cs.primary,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  GestureDetector(
                                    onTap: () => setState(
                                        () => _selectedStudentIds.remove(id)),
                                    child: Icon(Icons.close_rounded,
                                        size: 14, color: cs.primary),
                                  ),
                                ],
                              ),
                            );
                          }).toList(),
                        ),
                      ],
                      const SizedBox(height: 16),

                      // Tipe Perkembangan
                      _FieldLabel(text: 'Tipe Perkembangan', color: muted),
                      const SizedBox(height: 7),
                      Row(
                        children: ['Positif', 'Perhatian', 'Informasi'].map((t) {
                          final selected = _selectedType == t;
                          final accent = _typeAccent(t);
                          return Expanded(
                            child: Padding(
                              padding: EdgeInsets.only(
                                right: t == 'Informasi' ? 0 : 8,
                              ),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(11),
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  setState(() => _selectedType = t);
                                },
                                child: Container(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 9),
                                  decoration: BoxDecoration(
                                    color: selected
                                        ? accent.withValues(
                                            alpha: isDark ? 0.22 : 0.12)
                                        : fieldFill,
                                    borderRadius: BorderRadius.circular(11),
                                    border: Border.all(
                                      color: selected
                                          ? accent.withValues(alpha: 0.65)
                                          : Colors.transparent,
                                    ),
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    t,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: selected
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                      color: selected ? accent : muted,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 16),

                      // Kategori
                      _FieldLabel(text: 'Kategori', color: muted),
                      const SizedBox(height: 7),
                      Wrap(
                        spacing: 7,
                        runSpacing: 7,
                        children: _categories.map((c) {
                          final id = int.tryParse(c['id'].toString()) ?? 0;
                          final selected = _selectedCategoryId == id;
                          return InkWell(
                            borderRadius: BorderRadius.circular(10),
                            onTap: () {
                              HapticFeedback.selectionClick();
                              setState(() => _selectedCategoryId = id);
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 11, vertical: 7),
                              decoration: BoxDecoration(
                                color: selected
                                    ? cs.primary.withValues(
                                        alpha: isDark ? 0.22 : 0.12)
                                    : fieldFill,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: selected
                                      ? cs.primary.withValues(alpha: 0.6)
                                      : Colors.transparent,
                                ),
                              ),
                              child: Text(
                                c['name']?.toString() ?? '',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: selected
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: selected ? cs.primary : muted,
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 16),

                      // Mata Pelajaran & Tanggal
                      _FieldLabel(
                          text: 'Konteks Pelajaran & Tanggal', color: muted),
                      const SizedBox(height: 7),
                      Row(
                        children: [
                          Expanded(
                            child: InkWell(
                              borderRadius: BorderRadius.circular(13),
                              onTap: () => _openSimplePicker(
                                title: 'Pilih Mata Pelajaran',
                                items: _subjects,
                                labelOf: (s) => s['nama']?.toString() ?? '',
                                selectedId: _selectedSubjectId,
                                allowNull: true,
                                onSelect: (id) =>
                                    setState(() => _selectedSubjectId = id),
                              ),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 12),
                                decoration: BoxDecoration(
                                  color: fieldFill,
                                  borderRadius: BorderRadius.circular(13),
                                ),
                                child: Row(
                                  children: [
                                    Icon(Icons.menu_book_rounded,
                                        size: 16, color: muted),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        selectedSubjectLabel,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                    Icon(Icons.keyboard_arrow_down_rounded,
                                        size: 18, color: muted),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          InkWell(
                            borderRadius: BorderRadius.circular(13),
                            onTap: _pickDate,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 12),
                              decoration: BoxDecoration(
                                color: fieldFill,
                                borderRadius: BorderRadius.circular(13),
                              ),
                              child: Row(
                                children: [
                                  Icon(Icons.calendar_today_rounded,
                                      size: 15, color: cs.primary),
                                  const SizedBox(width: 7),
                                  Text(
                                    '${_date.day.toString().padLeft(2, '0')}/${_date.month.toString().padLeft(2, '0')}/${_date.year}',
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Catatan Observasi
                      _FieldLabel(text: 'Catatan Observasi', color: muted),
                      const SizedBox(height: 7),
                      TextField(
                        controller: _contentCtrl,
                        maxLines: 4,
                        style: const TextStyle(fontSize: 13, height: 1.45),
                        decoration: InputDecoration(
                          hintText:
                              'Tuliskan perilaku, pencapaian, atau catatan penting...',
                          hintStyle: TextStyle(fontSize: 12.5, color: muted),
                          filled: true,
                          fillColor: fieldFill,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide.none,
                          ),
                          contentPadding: const EdgeInsets.all(14),
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Tindak Lanjut
                      _FieldLabel(
                          text: 'Konteks / Tindak Lanjut (Opsional)',
                          color: muted),
                      const SizedBox(height: 7),
                      TextField(
                        controller: _contextCtrl,
                        maxLines: 2,
                        style: const TextStyle(fontSize: 13, height: 1.45),
                        decoration: InputDecoration(
                          hintText: 'Tambahkan keterangan situasi jika ada...',
                          hintStyle: TextStyle(fontSize: 12.5, color: muted),
                          filled: true,
                          fillColor: fieldFill,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide.none,
                          ),
                          contentPadding: const EdgeInsets.all(14),
                        ),
                      ),
                      const SizedBox(height: 22),

                      SizedBox(
                        width: double.infinity,
                        height: 46,
                        child: FilledButton(
                          onPressed: _submitting ? null : _submit,
                          style: FilledButton.styleFrom(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(13),
                            ),
                          ),
                          child: _submitting
                              ? SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: cs.onPrimary,
                                  ),
                                )
                              : const Text(
                                  'Simpan Observasi',
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                        ),
                      ),
                    ],
                  ),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  final String text;
  final Color color;

  const _FieldLabel({required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 11.5,
        fontWeight: FontWeight.w600,
        color: color,
        letterSpacing: 0.1,
      ),
    );
  }
}

class _SegmentPill extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final Color activeColor;
  final bool isDark;
  final VoidCallback onTap;

  const _SegmentPill({
    required this.label,
    required this.icon,
    required this.selected,
    required this.activeColor,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(9),
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color: selected
                ? (isDark ? const Color(0xFF0D1117) : Colors.white)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
            boxShadow: selected && !isDark
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 16,
                color: selected
                    ? activeColor
                    : (isDark ? Colors.grey.shade400 : Colors.grey.shade600),
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected
                      ? (isDark ? Colors.white : Colors.black87)
                      : (isDark ? Colors.grey.shade400 : Colors.grey.shade600),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class PerkembanganSantriDetailPage extends StatefulWidget {
  final ApiService api;
  final ThemeController themeController;
  final int observationId;
  final Map<String, dynamic> initialItem;

  const PerkembanganSantriDetailPage({
    super.key,
    required this.api,
    required this.themeController,
    required this.observationId,
    required this.initialItem,
  });

  @override
  State<PerkembanganSantriDetailPage> createState() =>
      _PerkembanganSantriDetailPageState();
}

class _PerkembanganSantriDetailPageState
    extends State<PerkembanganSantriDetailPage> {
  final _respCtrl = TextEditingController();
  late Map<String, dynamic> _obs;
  List<Map<String, dynamic>> _responses = [];
  bool _loading = true;
  bool _sending = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _obs = Map<String, dynamic>.from(widget.initialItem);
    _load();
  }

  @override
  void dispose() {
    _respCtrl.dispose();
    super.dispose();
  }

  Future<void> _load({bool notify = false}) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res =
          await widget.api.getStudentDevelopmentDetail(widget.observationId);
      if (!mounted) return;
      setState(() {
        if (res['observation'] is Map) {
          _obs = Map<String, dynamic>.from(res['observation'] as Map);
        }
        _responses = (res['responses'] as List? ?? [])
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
        _loading = false;
      });
      if (notify) {
        showRefreshNotice(context, 'Detail observasi diperbarui.');
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  Future<void> _sendResponse() async {
    final text = _respCtrl.text.trim();
    if (text.isEmpty || _sending) return;
    HapticFeedback.selectionClick();
    setState(() => _sending = true);
    try {
      await widget.api.addStudentObservationResponse(
        widget.observationId,
        text,
      );
      _respCtrl.clear();
      await _load();
      if (mounted) {
        showRefreshNotice(context, 'Tanggapan berhasil ditambahkan.');
      }
    } catch (e) {
      if (mounted) {
        showRefreshNotice(
          context,
          e.toString().replaceFirst('Exception: ', ''),
          isError: true,
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Color _typeColor(String type) {
    return switch (type) {
      'Positif' => const Color(0xFF059669),
      'Perhatian' => const Color(0xFFD97706),
      _ => const Color(0xFF2563EB),
    };
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? const Color(0xFF161B22) : const Color(0xFFF8FAFC);
    final cardBorder =
        isDark ? Colors.white.withValues(alpha: 0.08) : Colors.grey.shade200;
    final fieldFill =
        isDark ? const Color(0xFF161B22) : const Color(0xFFF3F4F6);
    final muted = isDark ? Colors.grey.shade400 : Colors.grey.shade600;

    final isCollective = _obs['is_collective'] == true;
    final type = _obs['type']?.toString() ?? 'Informasi';
    final typeColor = _typeColor(type);
    final categoryName = _obs['category_name']?.toString() ?? 'Umum';
    final targetLabel = _obs['target_label']?.toString() ?? '-';
    final dateLabel = _obs['date_label']?.toString() ?? '';
    final content = _obs['content']?.toString() ?? '';
    final ctxText = _obs['context']?.toString() ?? '';
    final subject = _obs['subject_name']?.toString() ?? '';

    return Scaffold(
      body: ThemedTabScaffold(
        themeController: widget.themeController,
        title: 'Detail Observasi',
        onBack: () => Navigator.of(context).pop(),
        onRefresh: () => _load(notify: true),
        refreshing: _loading,
        body: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(18, 20, 18, 24),
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: cardBg,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: cardBorder),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: [
                            _Pill(
                              label: isCollective ? 'Kolektif' : 'Personal',
                              color: const Color(0xFF6366F1),
                              isDark: isDark,
                            ),
                            _Pill(
                              label: type,
                              color: typeColor,
                              isDark: isDark,
                            ),
                            _Pill(
                              label: categoryName,
                              color: Colors.blueGrey,
                              isDark: isDark,
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          targetLabel,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          subject.isNotEmpty
                              ? '$dateLabel • $subject'
                              : dateLabel,
                          style: TextStyle(fontSize: 12, color: muted),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          content,
                          style: TextStyle(
                            fontSize: 13.5,
                            height: 1.55,
                            color: isDark
                                ? Colors.grey.shade200
                                : Colors.grey.shade800,
                          ),
                        ),
                        if (ctxText.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: cs.primary
                                  .withValues(alpha: isDark ? 0.12 : 0.06),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Konteks / Tindak Lanjut',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: cs.primary,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  ctxText,
                                  style: const TextStyle(
                                      fontSize: 12.5, height: 1.45),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Tanggapan & Catatan Lanjutan (${_responses.length})',
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (_loading && _responses.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(16),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (_error != null && _responses.isEmpty)
                    Text(
                      _error!,
                      style: const TextStyle(
                          fontSize: 12.5, color: Colors.redAccent),
                    )
                  else if (_responses.isEmpty)
                    Text(
                      'Belum ada tanggapan lanjutan.',
                      style: TextStyle(fontSize: 12.5, color: muted),
                    )
                  else
                    ..._responses.map((r) => Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: cardBg,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: cardBorder),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    r['user_name']?.toString() ?? 'Pengguna',
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  Text(
                                    r['date_label']?.toString() ?? '',
                                    style: TextStyle(fontSize: 11, color: muted),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                r['content']?.toString() ?? '',
                                style: const TextStyle(
                                    fontSize: 13, height: 1.45),
                              ),
                            ],
                          ),
                        )),
                ],
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  16,
                  8,
                  16,
                  MediaQuery.of(context).viewInsets.bottom + 12,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _respCtrl,
                        style: const TextStyle(fontSize: 13),
                        decoration: InputDecoration(
                          hintText: 'Tulis tanggapan...',
                          hintStyle: TextStyle(fontSize: 12.5, color: muted),
                          filled: true,
                          fillColor: fieldFill,
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 11),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(13),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filled(
                      onPressed: _sending ? null : _sendResponse,
                      icon: _sending
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.send_rounded, size: 18),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
