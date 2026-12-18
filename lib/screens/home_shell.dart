import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/api_service.dart';
import '../services/push_notification_service.dart';
import '../theme/app_theme.dart';
import 'absensi_mengajar_tab.dart';
import 'dashboard_tab.dart';
import 'jadwal_tab.dart';
import 'notifications_page.dart';
import 'presensi_tab.dart';
import 'profile_tab.dart';
import 'tanqih_tab.dart';

class HomeShell extends StatefulWidget {
  final ApiService api;
  final ThemeController themeController;
  final VoidCallback onLogout;

  const HomeShell({
    super.key,
    required this.api,
    required this.themeController,
    required this.onLogout,
  });

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tabIndex = 0;
  final Set<int> _visitedTabs = {0};

  void _selectTab(int idx) {
    HapticFeedback.selectionClick();
    setState(() {
      _tabIndex = idx;
      _visitedTabs.add(idx);
    });
  }

  @override
  void initState() {
    super.initState();
    widget.api.onSessionExpired = () {
      if (mounted) {
        widget.onLogout();
      }
    };
    PushNotificationService.instance.syncTokenWithServer(widget.api);
    PushNotificationService.instance.onNotificationOpened = () {
      if (!mounted) return;
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => NotificationsPage(api: widget.api)),
      );
    };
  }

  @override
  void dispose() {
    widget.api.onSessionExpired = null;
    PushNotificationService.instance.onNotificationOpened = null;
    super.dispose();
  }

  void _openThemeSheet() {
    HapticFeedback.selectionClick();
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) {
        return ListenableBuilder(
          listenable: widget.themeController,
          builder: (context, _) {
            final tc = widget.themeController;
            return Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Personalisasi Tema',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Ubah palet warna & mode tampilan secara instan.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Colors.grey.shade600,
                        ),
                  ),
                  const SizedBox(height: 14),
                  const Text('Mode Layar',
                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<ThemeMode>(
                      segments: const [
                        ButtonSegment(
                          value: ThemeMode.system,
                          label: Text('Perangkat', style: TextStyle(fontSize: 12)),
                          icon: Icon(Icons.phone_android_rounded, size: 16),
                        ),
                        ButtonSegment(
                          value: ThemeMode.light,
                          label: Text('Terang', style: TextStyle(fontSize: 12)),
                          icon: Icon(Icons.light_mode_rounded, size: 16),
                        ),
                        ButtonSegment(
                          value: ThemeMode.dark,
                          label: Text('Gelap', style: TextStyle(fontSize: 12)),
                          icon: Icon(Icons.dark_mode_rounded, size: 16),
                        ),
                      ],
                      selected: {tc.themeMode},
                      onSelectionChanged: (s) {
                        HapticFeedback.selectionClick();
                        tc.setThemeMode(s.first);
                      },
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text('Palet Warna',
                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: ThemeController.presets.map((p) {
                      final active = tc.presetId == p.id;
                      return ChoiceChip(
                        selected: active,
                        onSelected: (_) {
                          HapticFeedback.selectionClick();
                          tc.setPreset(p.id);
                        },
                        avatar: CircleAvatar(backgroundColor: p.seedColor, radius: 9),
                        label: Text(p.name),
                      );
                    }).toList(),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _confirmLogout() async {
    HapticFeedback.selectionClick();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Keluar Akun?'),
        content: const Text('Anda perlu login ulang untuk melihat progres guru.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Keluar')),
        ],
      ),
    );
    if (ok == true) {
      final fcmToken = await PushNotificationService.instance.getCurrentToken();
      await widget.api.logout(fcmToken: fcmToken);
      if (mounted) widget.onLogout();
    }
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      DashboardTab(
        api: widget.api,
        themeController: widget.themeController,
        onNavigateTab: _selectTab,
      ),
      _visitedTabs.contains(1)
          ? PresensiTab(
              api: widget.api,
              themeController: widget.themeController,
              onBack: () => _selectTab(0),
            )
          : const SizedBox.shrink(),
      _visitedTabs.contains(2)
          ? JadwalTab(
              api: widget.api,
              themeController: widget.themeController,
              onBack: () => _selectTab(0),
            )
          : const SizedBox.shrink(),
      _visitedTabs.contains(3)
          ? AbsensiMengajarTab(
              api: widget.api,
              themeController: widget.themeController,
              onBack: () => _selectTab(0),
            )
          : const SizedBox.shrink(),
      _visitedTabs.contains(4)
          ? TanqihTab(
              api: widget.api,
              themeController: widget.themeController,
              onBack: () => _selectTab(0),
            )
          : const SizedBox.shrink(),
      _visitedTabs.contains(5)
          ? ProfileTab(
              api: widget.api,
              themeController: widget.themeController,
              onOpenTheme: _openThemeSheet,
              onLogout: _confirmLogout,
              onUserUpdated: () => setState(() {}),
              onBack: () => _selectTab(0),
            )
          : const SizedBox.shrink(),
    ];

    // Floating dock shows 5 main destinations: Beranda(0), Presensi(1), Jadwal(2), Mengajar(3), Profil(5)
    // When Tanqih(4) is open, Beranda or no dock item is highlighted cleanly.
    final dockIndex = switch (_tabIndex) {
      0 => 0,
      1 => 1,
      2 => 2,
      3 => 3,
      5 => 4,
      _ => -1,
    };

    return PopScope(
      canPop: _tabIndex == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _tabIndex != 0) {
          setState(() => _tabIndex = 0);
        }
      },
      child: Scaffold(
        extendBody: true,
        body: IndexedStack(index: _tabIndex, children: pages),
        bottomNavigationBar: _FloatingBottomDock(
          selectedIndex: dockIndex,
          onSelect: (dockPos) {
            const mapToPage = [0, 1, 2, 3, 5];
            _selectTab(mapToPage[dockPos]);
          },
        ),
      ),
    );
  }
}


class _FloatingBottomDock extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onSelect;

  const _FloatingBottomDock({
    required this.selectedIndex,
    required this.onSelect,
  });

  static const _items = [
    (Icons.home_outlined, Icons.home_rounded, 'Beranda'),
    (Icons.fingerprint_outlined, Icons.fingerprint_rounded, 'Presensi'),
    (Icons.calendar_month_outlined, Icons.calendar_month_rounded, 'Jadwal'),
    (Icons.fact_check_outlined, Icons.fact_check_rounded, 'Mengajar'),
    (Icons.person_outline_rounded, Icons.person_rounded, 'Profil'),
  ];

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final dockBg = isDark ? const Color(0xFF1E293B) : Colors.white;

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
        child: Container(
          height: 66,
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
          decoration: BoxDecoration(
            color: dockBg,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.08)
                  : Colors.grey.shade200,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.36 : 0.10),
                blurRadius: 24,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Row(
            children: List.generate(_items.length, (i) {
              final active = selectedIndex == i;
              final item = _items[i];
              return Expanded(
                child: InkWell(
                  borderRadius: BorderRadius.circular(22),
                  onTap: () => onSelect(i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    decoration: BoxDecoration(
                      color: active
                          ? cs.primary.withValues(alpha: isDark ? 0.22 : 0.12)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          active ? item.$2 : item.$1,
                          size: 22,
                          color: active
                              ? cs.primary
                              : (isDark ? Colors.grey.shade400 : Colors.grey.shade600),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          item.$3,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                            color: active
                                ? cs.primary
                                : (isDark ? Colors.grey.shade400 : Colors.grey.shade600),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

