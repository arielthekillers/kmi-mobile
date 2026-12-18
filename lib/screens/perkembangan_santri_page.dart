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

  Future<void> _loadInitial() async {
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
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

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
        onRefresh: _loadInitial,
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
              onRefresh: _loadInitial,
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

                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: cardBg,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: cardBorder),
                        ),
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
  final _studentSearchCtrl = TextEditingController();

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
    _studentSearchCtrl.dispose();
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

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final q = _studentSearchCtrl.text.trim().toLowerCase();
    final filteredStudents = q.isEmpty
        ? _students.take(25).toList()
        : _students
            .where((s) =>
                (s['nama']?.toString().toLowerCase().contains(q) ?? false) ||
                (s['kelas_label']?.toString().toLowerCase().contains(q) ??
                    false))
            .take(30)
            .toList();

    return Scaffold(
      body: ThemedTabScaffold(
        themeController: widget.themeController,
        title: 'Catat Observasi Baru',
        onBack: () => Navigator.of(context).pop(false),
        body: _loadingOptions
            ? const Center(child: CircularProgressIndicator())
            : _loadError != null
                ? ErrorView(message: _loadError!, onRetry: _loadOptions)
                : ListView(
                    padding: const EdgeInsets.fromLTRB(18, 20, 18, 36),
                    children: [
                      const Text(
                        'Target Observasi',
                        style: TextStyle(
                            fontSize: 13.5, fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 8),
                      SegmentedButton<String>(
                        segments: const [
                          ButtonSegment(
                            value: 'student',
                            icon: Icon(Icons.person_rounded, size: 18),
                            label: Text('Personal (Santri)'),
                          ),
                          ButtonSegment(
                            value: 'class',
                            icon: Icon(Icons.groups_rounded, size: 18),
                            label: Text('Kolektif (Kelas)'),
                          ),
                        ],
                        selected: {_targetType},
                        onSelectionChanged: (v) {
                          setState(() => _targetType = v.first);
                        },
                      ),
                      const SizedBox(height: 16),
                      if (_targetType == 'student') ...[
                        TextField(
                          controller: _studentSearchCtrl,
                          onChanged: (_) => setState(() {}),
                          decoration: InputDecoration(
                            hintText: 'Cari nama santri atau kelas...',
                            prefixIcon: const Icon(Icons.search_rounded),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            isDense: true,
                          ),
                        ),
                        if (_selectedStudentIds.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: _selectedStudentIds.map((id) {
                              final st = _students.firstWhere(
                                (e) => e['id'] == id,
                                orElse: () => {'nama': 'Santri #$id'},
                              );
                              return Chip(
                                label: Text(
                                  st['nama']?.toString() ?? '',
                                  style: const TextStyle(fontSize: 12),
                                ),
                                onDeleted: () => setState(
                                    () => _selectedStudentIds.remove(id)),
                              );
                            }).toList(),
                          ),
                        ],
                        const SizedBox(height: 8),
                        Container(
                          constraints: const BoxConstraints(maxHeight: 190),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: isDark
                                  ? Colors.white.withValues(alpha: 0.1)
                                  : Colors.grey.shade300,
                            ),
                          ),
                          child: ListView.builder(
                            shrinkWrap: true,
                            itemCount: filteredStudents.length,
                            itemBuilder: (_, i) {
                              final s = filteredStudents[i];
                              final id = s['id'] as int;
                              final checked =
                                  _selectedStudentIds.contains(id);
                              return CheckboxListTile(
                                dense: true,
                                value: checked,
                                title: Text(
                                  s['nama']?.toString() ?? '',
                                  style: const TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w600),
                                ),
                                subtitle: Text(
                                  'Kelas ${s['kelas_label'] ?? '-'}',
                                  style: const TextStyle(fontSize: 11.5),
                                ),
                                onChanged: (val) {
                                  setState(() {
                                    if (val == true) {
                                      _selectedStudentIds.add(id);
                                    } else {
                                      _selectedStudentIds.remove(id);
                                    }
                                  });
                                },
                              );
                            },
                          ),
                        ),
                      ] else ...[
                        DropdownButtonFormField<int>(
                          initialValue: _selectedKelasId,
                          decoration: InputDecoration(
                            labelText: 'Pilih Kelas',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          items: _classes
                              .map((k) => DropdownMenuItem<int>(
                                    value: k['id'] as int,
                                    child: Text('Kelas ${k['label']}'),
                                  ))
                              .toList(),
                          onChanged: (v) =>
                              setState(() => _selectedKelasId = v),
                        ),
                      ],
                      const SizedBox(height: 16),
                      const Text(
                        'Tipe Perkembangan',
                        style: TextStyle(
                            fontSize: 13.5, fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        children: ['Positif', 'Perhatian', 'Informasi'].map((t) {
                          final selected = _selectedType == t;
                          return ChoiceChip(
                            selected: selected,
                            label: Text(t),
                            onSelected: (_) =>
                                setState(() => _selectedType = t),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Kategori',
                        style: TextStyle(
                            fontSize: 13.5, fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: _categories.map((c) {
                          final id = int.tryParse(c['id'].toString()) ?? 0;
                          final selected = _selectedCategoryId == id;
                          return ChoiceChip(
                            selected: selected,
                            label: Text(c['name']?.toString() ?? ''),
                            onSelected: (_) =>
                                setState(() => _selectedCategoryId = id),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<int?>(
                              initialValue: _selectedSubjectId,
                              isExpanded: true,
                              decoration: InputDecoration(
                                labelText: 'Mata Pelajaran (Opsional)',
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              items: [
                                const DropdownMenuItem<int?>(
                                  value: null,
                                  child: Text('Umum / Di luar KBM'),
                                ),
                                ..._subjects.map((sub) => DropdownMenuItem<int?>(
                                      value: sub['id'] as int,
                                      child: Text(
                                        sub['nama']?.toString() ?? '',
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    )),
                              ],
                              onChanged: (v) =>
                                  setState(() => _selectedSubjectId = v),
                            ),
                          ),
                          const SizedBox(width: 10),
                          OutlinedButton.icon(
                            onPressed: _pickDate,
                            icon: const Icon(Icons.calendar_today_rounded,
                                size: 16),
                            label: Text(
                              '${_date.day.toString().padLeft(2, '0')}/${_date.month.toString().padLeft(2, '0')}/${_date.year}',
                            ),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 16),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: _contentCtrl,
                        maxLines: 4,
                        decoration: InputDecoration(
                          labelText: 'Catatan Observasi *',
                          hintText:
                              'Tuliskan perilaku, pencapaian, atau hal yang perlu diperhatikan...',
                          alignLabelWithHint: true,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _contextCtrl,
                        maxLines: 2,
                        decoration: InputDecoration(
                          labelText: 'Konteks / Tindak Lanjut (Opsional)',
                          alignLabelWithHint: true,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: FilledButton.icon(
                          onPressed: _submitting ? null : _submit,
                          icon: _submitting
                              ? SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: cs.onPrimary,
                                  ),
                                )
                              : const Icon(Icons.check_rounded),
                          label: Text(
                            _submitting
                                ? 'Menyimpan...'
                                : 'Simpan Observasi',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                    ],
                  ),
      ),
    );
  }
}
