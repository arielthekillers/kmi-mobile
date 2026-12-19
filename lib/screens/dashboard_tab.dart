import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../widgets/common_views.dart';
import 'kalender_akademik_page.dart';
import 'notifications_page.dart';
import 'berita_page.dart';
import 'perkembangan_santri_page.dart';
import 'piket_keliling_page.dart';

class _MenuFeature {
  final String id;
  final String label;
  final String category; // 'KMI', 'Pengasuhan', 'Lainnya'
  final List<String> extraCategories;
  final IconData icon;
  final Color color;
  final int? targetTab;
  final bool isComingSoon;

  const _MenuFeature({
    required this.id,
    required this.label,
    required this.category,
    this.extraCategories = const [],
    required this.icon,
    required this.color,
    this.targetTab,
    this.isComingSoon = false,
  });

  bool matchesCategory(String cat) =>
      category == cat || extraCategories.contains(cat);
}

const List<_MenuFeature> _allMenuFeatures = [
  _MenuFeature(
    id: 'presensi',
    label: 'Riwayat\nPresensi',
    category: 'Pengasuhan',
    extraCategories: ['KMI'],
    icon: Icons.fingerprint_rounded,
    color: Color(0xFF059669),
    targetTab: 1,
  ),
  _MenuFeature(
    id: 'jadwal',
    label: 'Jadwal\nMengajar',
    category: 'KMI',
    icon: Icons.calendar_month_rounded,
    color: Color(0xFF4F46E5),
    targetTab: 2,
  ),
  _MenuFeature(
    id: 'mengajar',
    label: 'Absensi\nMengajar',
    category: 'KMI',
    icon: Icons.fact_check_rounded,
    color: Color(0xFF0D9488),
    targetTab: 3,
  ),
  _MenuFeature(
    id: 'tanqih',
    label: 'Tanqih\nI\'dad',
    category: 'KMI',
    icon: Icons.verified_rounded,
    color: Color(0xFFD97706),
    targetTab: 4,
  ),
  _MenuFeature(
    id: 'perkembangan',
    label: 'Perkembangan\nSantri',
    category: 'KMI',
    icon: Icons.psychology_alt_rounded,
    color: Color(0xFF7C3AED),
  ),
  _MenuFeature(
    id: 'izin',
    label: 'Izin &\nSakit',
    category: 'Pengasuhan',
    icon: Icons.event_busy_rounded,
    color: Color(0xFFE11D48),
    isComingSoon: true,
  ),
  _MenuFeature(
    id: 'absen_santri',
    label: 'Absensi\nSantri',
    category: 'Pengasuhan',
    icon: Icons.groups_rounded,
    color: Color(0xFF0284C7),
    isComingSoon: true,
  ),
  _MenuFeature(
    id: 'olahraga',
    label: 'Olahraga &\nKebugaran',
    category: 'Lainnya',
    icon: Icons.directions_run_rounded,
    color: Color(0xFF16A34A),
    isComingSoon: true,
  ),
  _MenuFeature(
    id: 'piket',
    label: 'Piket\nKeliling',
    category: 'KMI',
    icon: Icons.assignment_ind_rounded,
    color: Color(0xFF7C3AED),
  ),
  _MenuFeature(
    id: 'muwajjah',
    label: 'Muwajjah\nMalam',
    category: 'Pengasuhan',
    icon: Icons.menu_book_rounded,
    color: Color(0xFF2563EB),
    isComingSoon: true,
  ),
  _MenuFeature(
    id: 'sholat',
    label: 'Jadwal\nSholat',
    category: 'Pengasuhan',
    icon: Icons.mosque_rounded,
    color: Color(0xFF059669),
    isComingSoon: true,
  ),
  _MenuFeature(
    id: 'rapor',
    label: 'Nilai &\nRapor',
    category: 'KMI',
    icon: Icons.workspace_premium_rounded,
    color: Color(0xFFEA580C),
    isComingSoon: true,
  ),
  _MenuFeature(
    id: 'kalender',
    label: 'Kalender\nAkademik',
    category: 'Lainnya',
    icon: Icons.event_note_rounded,
    color: Color(0xFF2563EB),
  ),
];


class DashboardTab extends StatefulWidget {
  final ApiService api;
  final ThemeController themeController;
  final ValueChanged<int> onNavigateTab;

  const DashboardTab({
    required this.api,
    required this.themeController,
    required this.onNavigateTab,
  });

  @override
  State<DashboardTab> createState() => DashboardTabState();
}

class DashboardTabState extends State<DashboardTab> {
  static const _categories = ['Sering Dibuka', 'KMI', 'Pengasuhan', 'Lainnya'];
  String _selectedCat = 'Sering Dibuka';
  Map<String, int> _usageCounts = {};
  late Future<Map<String, dynamic>> _future;
  late Future<Map<String, dynamic>> _beritaFuture;

  @override
  void initState() {
    super.initState();
    _future = widget.api.fetchDashboard();
    _beritaFuture = widget.api.getBerita(limit: 3);
    _loadUsageCounts();
  }

  Future<void> _loadUsageCounts() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('menu_usage_counts');
    if (raw != null && raw.isNotEmpty) {
      try {
        final map = jsonDecode(raw) as Map<String, dynamic>;
        if (mounted) {
          setState(() {
            _usageCounts = map.map((k, v) => MapEntry(k, (v as num).toInt()));
          });
        }
      } catch (_) {}
    }
  }

  Future<void> _recordMenuTap(String id) async {
    final next = Map<String, int>.from(_usageCounts);
    next[id] = (next[id] ?? 0) + 1;
    setState(() => _usageCounts = next);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('menu_usage_counts', jsonEncode(next));
  }

  List<_MenuFeature> _visibleFeatures() {
    if (_selectedCat == 'Sering Dibuka') {
      final sorted = List<_MenuFeature>.from(_allMenuFeatures);
      sorted.sort((a, b) {
        final diff = (_usageCounts[b.id] ?? 0).compareTo(_usageCounts[a.id] ?? 0);
        if (diff != 0) return diff;
        if (a.isComingSoon != b.isComingSoon) return a.isComingSoon ? 1 : -1;
        return 0;
      });
      return sorted.take(8).toList();
    }
    return _allMenuFeatures.where((f) => f.matchesCategory(_selectedCat)).toList();
  }

  void _onTapFeature(_MenuFeature f) {
    HapticFeedback.selectionClick();
    _recordMenuTap(f.id);
    if (f.targetTab != null) {
      widget.onNavigateTab(f.targetTab!);
      return;
    }
    if (f.id == 'kalender') {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => KalenderAkademikPage(
            api: widget.api,
            themeController: widget.themeController,
          ),
        ),
      );
      return;
    }
    if (f.id == 'perkembangan') {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => PerkembanganSantriPage(
            api: widget.api,
            themeController: widget.themeController,
          ),
        ),
      );
      return;
    }
    if (f.id == 'piket') {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => PiketKelilingPage(
            api: widget.api,
            themeController: widget.themeController,
            onOpenAbsensiMengajar: () {
              Navigator.of(context).pop();
              widget.onNavigateTab(3);
            },
          ),
        ),
      );
      return;
    }
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 6, 24, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              radius: 28,
              backgroundColor: f.color.withValues(alpha: 0.14),
              child: Icon(f.icon, color: f.color, size: 28),
            ),
            const SizedBox(height: 12),
            Text(
              f.label.replaceAll('\n', ' '),
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
            ),
            const SizedBox(height: 6),
            Text(
              'Modul ini masuk kategori ${f.category} dan sedang disiapkan untuk pembaruan berikutnya.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Mengerti'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _refresh() async {
    final nextDash = widget.api.fetchDashboard();
    final nextBerita = widget.api.getBerita(limit: 3, refresh: true);
    setState(() {
      _future = nextDash;
      _beritaFuture = nextBerita;
    });
    try {
      await nextDash;
      if (mounted) {
        showRefreshNotice(context, 'Data beranda berhasil diperbarui.');
      }
    } catch (_) {
      if (mounted) {
        showRefreshNotice(
          context,
          'Gagal memperbarui data beranda.',
          isError: true,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final sheetBg = isDark ? const Color(0xFF0F172A) : Colors.white;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarIconBrightness:
            isDark ? Brightness.light : Brightness.dark,
      ),
      child: RefreshIndicator(
      onRefresh: _refresh,
      child: FutureBuilder<Map<String, dynamic>>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return ErrorView(message: snap.error.toString(), onRetry: _refresh);
          }
          final data = snap.data ?? {};
          final user = (data['user'] as Map<String, dynamic>?) ?? widget.api.user ?? {};
          final summary = (data['summary'] as Map<String, dynamic>?) ?? {};
          final nama = user['nama']?.toString() ?? 'Pengajar';
          final username = user['username']?.toString() ?? '-';
          final profileScore = _computeProfileScore(user);
          final rawPhoto = user['photo_url']?.toString();
          final photoUrl = (rawPhoto != null && rawPhoto.isNotEmpty)
              ? (rawPhoto.startsWith('http')
                  ? rawPhoto
                  : '${widget.api.baseUrl}/${rawPhoto.replaceFirst(RegExp(r'^/+'), '')}')
              : null;

          final initialAvatar = Center(
            child: Text(
              nama.isNotEmpty ? nama[0].toUpperCase() : 'G',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 20,
              ),
            ),
          );

          final features = _visibleFeatures();
          final preset = widget.themeController.currentPreset;
          final headerStart = preset.headerStart(isDark);
          final headerEnd = preset.headerEnd(isDark);

          return CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              // Unified Top Hero Section with Wave Divider (matching Login)
              SliverToBoxAdapter(
                child: Container(
                  color: sheetBg,
                  child: ClipPath(
                    clipper: _DashboardWaveClipper(),
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [headerStart, headerEnd],
                        ),
                      ),
                      child: CustomPaint(
                        painter: HeaderTexturePainter(isDark: isDark),
                        child: SafeArea(
                          bottom: false,
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(20, 12, 20, 62),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Top Bar: Logo + Notification Bell
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    SizedBox(
                                      width: 38,
                                      height: 38,
                                      child: Image.asset(
                                        'assets/images/logo_darussalam.png',
                                        fit: BoxFit.contain,
                                      ),
                                    ),
                                    NotificationBellButton(
                                      unreadCount: _toInt(summary['unread_notifications']),
                                      onTap: () async {
                                        HapticFeedback.selectionClick();
                                        await Navigator.of(context).push(
                                          MaterialPageRoute(
                                            builder: (_) => NotificationsPage(api: widget.api),
                                          ),
                                        );
                                        if (mounted) _refresh();
                                      },
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 18),

                                // Editorial Hero Typography + Tagline
                                Text(
                                  'Portal Pengajar KMI',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: 0.4,
                                    color: Colors.white.withValues(alpha: 0.78),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                RichText(
                                  text: const TextSpan(
                                    style: TextStyle(
                                      fontSize: 27,
                                      height: 1.15,
                                      letterSpacing: -0.6,
                                      color: Colors.white,
                                    ),
                                    children: [
                                      TextSpan(
                                        text: 'Darussalam ',
                                        style: TextStyle(fontWeight: FontWeight.w300),
                                      ),
                                      TextSpan(
                                        text: 'Mobile',
                                        style: TextStyle(fontWeight: FontWeight.w800),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Mendidik dengan keteladanan & keikhlasan.',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w400,
                                    color: Colors.white.withValues(alpha: 0.84),
                                  ),
                                ),
                                const SizedBox(height: 22),

                              // Teacher Profile directly on unified background
                              Row(
                                children: [
                                  Container(
                                    width: 50,
                                    height: 50,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: Colors.white.withValues(alpha: 0.22),
                                      border: Border.all(
                                        color: Colors.white.withValues(alpha: 0.45),
                                        width: 1.8,
                                      ),
                                    ),
                                    child: ClipOval(
                                      child: photoUrl != null
                                          ? Image.network(
                                              photoUrl,
                                              fit: BoxFit.cover,
                                              errorBuilder: (_, _, _) => initialAvatar,
                                            )
                                          : initialAvatar,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          nama,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.w800,
                                            fontSize: 16.5,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          '@$username • ${data['month_label'] ?? ''}',
                                          style: TextStyle(
                                            color: Colors.white.withValues(alpha: 0.85),
                                            fontSize: 12,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  InkWell(
                                    borderRadius: BorderRadius.circular(20),
                                    onTap: () {
                                      HapticFeedback.selectionClick();
                                      widget.onNavigateTab(5);
                                    },
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 10, vertical: 6),
                                      decoration: BoxDecoration(
                                        color: Colors.white.withValues(alpha: 0.16),
                                        borderRadius: BorderRadius.circular(20),
                                        border: Border.all(
                                          color: Colors.white.withValues(alpha: 0.30),
                                        ),
                                      ),
                                      child: profileScore >= 100
                                          ? const Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(
                                                  Icons.verified_rounded,
                                                  color: Color(0xFF86EFAC),
                                                  size: 18,
                                                ),
                                                SizedBox(width: 6),
                                                Text(
                                                  'Verified',
                                                  style: TextStyle(
                                                    color: Colors.white,
                                                    fontWeight: FontWeight.w800,
                                                    fontSize: 12.5,
                                                    height: 1.0,
                                                  ),
                                                ),
                                              ],
                                            )
                                          : Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                SizedBox(
                                                  width: 18,
                                                  height: 18,
                                                  child: CircularProgressIndicator(
                                                    value: (profileScore / 100).clamp(0.0, 1.0),
                                                    strokeWidth: 2.5,
                                                    backgroundColor:
                                                        Colors.white.withValues(alpha: 0.25),
                                                    valueColor:
                                                        const AlwaysStoppedAnimation<Color>(
                                                      Colors.amberAccent,
                                                    ),
                                                  ),
                                                ),
                                                const SizedBox(width: 7),
                                                Column(
                                                  crossAxisAlignment: CrossAxisAlignment.start,
                                                  mainAxisSize: MainAxisSize.min,
                                                  children: [
                                                    Text(
                                                      '$profileScore%',
                                                      style: const TextStyle(
                                                        color: Colors.white,
                                                        fontWeight: FontWeight.w800,
                                                        fontSize: 12.5,
                                                        height: 1.0,
                                                      ),
                                                    ),
                                                    const SizedBox(height: 1.5),
                                                    Text(
                                                      'Skor Profil',
                                                      style: TextStyle(
                                                        color:
                                                            Colors.white.withValues(alpha: 0.88),
                                                        fontSize: 9.5,
                                                        fontWeight: FontWeight.w600,
                                                        height: 1.0,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ],
                                            ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                ),
              ),

              // Menu Icon Section + Today's Timeline
              SliverToBoxAdapter(
                child: Container(
                  color: sheetBg,
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 104),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Category Pills (Sering Dibuka | KMI | Pengasuhan | Lainnya)
                      SizedBox(
                        height: 38,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: _categories.length,
                          separatorBuilder: (_, _) => const SizedBox(width: 8),
                          itemBuilder: (context, idx) {
                            final cat = _categories[idx];
                            final active = _selectedCat == cat;
                            return ChoiceChip(
                              selected: active,
                              showCheckmark: false,
                              label: Text(
                                cat,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: active ? FontWeight.w700 : FontWeight.w600,
                                ),
                              ),
                              onSelected: (_) {
                                HapticFeedback.selectionClick();
                                setState(() => _selectedCat = cat);
                              },
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 18),

                      // 4-Column OVO/Livin'-style Icon Grid
                      GridView.builder(
                        padding: EdgeInsets.zero,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: features.length,
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 4,
                          mainAxisSpacing: 10,
                          crossAxisSpacing: 8,
                          childAspectRatio: 0.90,
                        ),
                        itemBuilder: (context, i) {
                          final f = features[i];
                          final badgeCount = _featureBadgeCount(f.id, summary);
                          return InkWell(
                            borderRadius: BorderRadius.circular(16),
                            onTap: () => _onTapFeature(f),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.start,
                              children: [
                                Stack(
                                  clipBehavior: Clip.none,
                                  children: [
                                    Container(
                                      width: 54,
                                      height: 54,
                                      decoration: BoxDecoration(
                                        color: f.color.withValues(alpha: 0.13),
                                        shape: BoxShape.circle,
                                      ),
                                      child: Icon(f.icon, color: f.color, size: 26),
                                    ),
                                    if (f.isComingSoon)
                                      Positioned(
                                        top: -4,
                                        right: -6,
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 5, vertical: 1.5),
                                          decoration: BoxDecoration(
                                            color: Colors.grey.shade700,
                                            borderRadius: BorderRadius.circular(8),
                                          ),
                                          child: const Text(
                                            'Soon',
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontSize: 8.5,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                      )
                                    else if (badgeCount > 0)
                                      Positioned(
                                        top: -4,
                                        right: -6,
                                        child: Container(
                                          constraints: const BoxConstraints(
                                              minWidth: 20, minHeight: 20),
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 5.5, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: f.color,
                                            borderRadius: BorderRadius.circular(10),
                                            border: Border.all(
                                              color: sheetBg,
                                              width: 1.8,
                                            ),
                                          ),
                                          alignment: Alignment.center,
                                          child: Text(
                                            badgeCount > 99 ? '99+' : '$badgeCount',
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 10,
                                              fontWeight: FontWeight.w800,
                                              height: 1.0,
                                            ),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 7),
                                Text(
                                  f.label,
                                  textAlign: TextAlign.center,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    height: 1.2,
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 12),
                      _buildBeritaSection(
                          context, Theme.of(context).colorScheme, isDark),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
      ),
    );
  }

  Widget _buildBeritaSection(BuildContext context, ColorScheme cs, bool isDark) {
    final cardBg = isDark ? const Color(0xFF161B22) : const Color(0xFFF8FAFC);
    final cardBorder =
        isDark ? Colors.white.withValues(alpha: 0.08) : Colors.grey.shade200;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Berita Pondok',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.2,
              ),
            ),
            TextButton(
              onPressed: () {
                HapticFeedback.selectionClick();
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => BeritaListPage(
                      api: widget.api,
                      themeController: widget.themeController,
                    ),
                  ),
                );
              },
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                'Lihat Semua',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: cs.primary,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        FutureBuilder<Map<String, dynamic>>(
          future: _beritaFuture,
          builder: (context, snap) {
            if (snap.connectionState == ConnectionState.waiting) {
              return SizedBox(
                height: 205,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: 3,
                  separatorBuilder: (_, _) => const SizedBox(width: 12),
                  itemBuilder: (_, _) => Container(
                    width: 240,
                    decoration: BoxDecoration(
                      color: cardBg,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: cardBorder),
                    ),
                    alignment: Alignment.center,
                    child: const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  ),
                ),
              );
            }
            if (snap.hasError) {
              return Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: cardBorder),
                ),
                child: Row(
                  children: [
                    Icon(Icons.wifi_off_rounded,
                        size: 20, color: Colors.grey.shade500),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Berita belum dapat dimuat.',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: isDark
                              ? Colors.grey.shade400
                              : Colors.grey.shade600,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        setState(() {
                          _beritaFuture =
                              widget.api.getBerita(limit: 3, refresh: true);
                        });
                      },
                      child: const Text('Coba Lagi'),
                    ),
                  ],
                ),
              );
            }
            final items =
                (snap.data?['items'] as List? ?? []).cast<Map<String, dynamic>>();
            if (items.isEmpty) {
              return const SizedBox.shrink();
            }

            return SizedBox(
              height: 215,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: items.length,
                separatorBuilder: (_, _) => const SizedBox(width: 12),
                itemBuilder: (context, i) {
                  final item = items[i];
                  final rawImg = item['image']?.toString();
                  final imageUrl = (rawImg != null && rawImg.isNotEmpty)
                      ? (rawImg.startsWith('/')
                          ? '${widget.api.baseUrl}$rawImg'
                          : rawImg)
                      : null;
                  return InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: () {
                      HapticFeedback.selectionClick();
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => BeritaDetailPage(
                            item: item,
                            api: widget.api,
                            themeController: widget.themeController,
                          ),
                        ),
                      );
                    },
                    child: Container(
                      width: 245,
                      decoration: BoxDecoration(
                        color: cardBg,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: cardBorder),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SizedBox(
                              height: 118,
                              width: double.infinity,
                              child: (imageUrl != null && imageUrl.isNotEmpty)
                                  ? Image.network(
                                      imageUrl,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, _, _) => Container(
                                        color: cs.primary.withValues(
                                            alpha: isDark ? 0.16 : 0.08),
                                        alignment: Alignment.center,
                                        child: Icon(
                                          Icons.newspaper_rounded,
                                          size: 32,
                                          color: cs.primary,
                                        ),
                                      ),
                                    )
                                  : Container(
                                      color: cs.primary.withValues(
                                          alpha: isDark ? 0.16 : 0.08),
                                      alignment: Alignment.center,
                                      child: Icon(
                                        Icons.newspaper_rounded,
                                        size: 32,
                                        color: cs.primary,
                                      ),
                                    ),
                            ),
                            Padding(
                              padding:
                                  const EdgeInsets.fromLTRB(12, 10, 12, 10),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item['date_label']?.toString() ?? '',
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                      color: cs.primary,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    item['title']?.toString() ?? '-',
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      height: 1.3,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            );
          },
        ),
      ],
    );
  }

  int _toInt(dynamic v) {
    if (v is int) return v;
    return int.tryParse(v?.toString() ?? '') ?? 0;
  }

  int _computeProfileScore(Map<String, dynamic> user) {
    final raw = user['profile_score'];
    if (raw is int) return raw;
    final parsed = int.tryParse(raw?.toString() ?? '');
    if (parsed != null) return parsed;
    return 0;
  }

  int _featureBadgeCount(String id, Map<String, dynamic> summary) {
    final dynamic raw = switch (id) {
      'presensi' => summary['presensi_total'],
      'jadwal' => summary['jadwal_hari_ini'],
      'mengajar' => summary['mengajar_hadir'],
      'tanqih' => summary['tanqih_verified'],
      _ => null,
    };
    if (raw is int) return raw;
    return int.tryParse(raw?.toString() ?? '') ?? 0;
  }
}

class _DashboardWaveClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    path.lineTo(0, size.height - 22);
    path.cubicTo(
      size.width * 0.28,
      size.height - 46,
      size.width * 0.68,
      size.height + 6,
      size.width,
      size.height - 26,
    );
    path.lineTo(size.width, 0);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

