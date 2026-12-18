import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/api_service.dart';
import '../widgets/common_views.dart';

class NotificationBellButton extends StatelessWidget {
  final int unreadCount;
  final VoidCallback onTap;

  const NotificationBellButton({
    required this.unreadCount,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Notifikasi',
      child: Material(
        color: Colors.white.withValues(alpha: 0.16),
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 38,
            height: 38,
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                Icon(
                  unreadCount > 0
                      ? Icons.notifications_active_rounded
                      : Icons.notifications_none_rounded,
                  color: Colors.white,
                  size: 21,
                ),
                if (unreadCount > 0)
                  Positioned(
                    top: -2,
                    right: -2,
                    child: Container(
                      constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1.5),
                      decoration: BoxDecoration(
                        color: Colors.redAccent,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.white, width: 1.4),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        unreadCount > 99 ? '99+' : '$unreadCount',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9.5,
                          fontWeight: FontWeight.w800,
                          height: 1.0,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class NotificationsPage extends StatefulWidget {
  final ApiService api;
  const NotificationsPage({required this.api});

  @override
  State<NotificationsPage> createState() => NotificationsPageState();
}

class NotificationsPageState extends State<NotificationsPage> {
  late Future<Map<String, dynamic>> _future;
  bool _markingAll = false;

  @override
  void initState() {
    super.initState();
    _future = widget.api.fetchNotifications();
  }

  Future<void> _refresh() async {
    setState(() {
      _future = widget.api.fetchNotifications();
    });
    await _future;
  }

  Future<void> _markAllRead() async {
    HapticFeedback.selectionClick();
    setState(() => _markingAll = true);
    try {
      await widget.api.markNotificationRead(all: true);
      await _refresh();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menandai notifikasi: $e')),
      );
    } finally {
      if (mounted) setState(() => _markingAll = false);
    }
  }

  Future<void> _markOneRead(int id) async {
    HapticFeedback.selectionClick();
    try {
      await widget.api.markNotificationRead(id: id);
      await _refresh();
    } catch (_) {}
  }

  (IconData, Color) _categoryStyle(String category) {
    return switch (category) {
      'presensi' => (Icons.fingerprint_rounded, const Color(0xFF059669)),
      'jadwal' => (Icons.calendar_month_rounded, const Color(0xFF4F46E5)),
      'tanqih' => (Icons.verified_rounded, const Color(0xFFD97706)),
      'profil' => (Icons.person_rounded, const Color(0xFF0EA5E9)),
      _ => (Icons.notifications_rounded, const Color(0xFF0D9488)),
    };
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Notifikasi',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          IconButton(
            tooltip: 'Kirim Tes Notifikasi',
            icon: const Icon(Icons.send_to_mobile_rounded, size: 20),
            onPressed: () async {
              HapticFeedback.selectionClick();
              try {
                final res = await widget.api.sendTestNotification();
                await _refresh();
                if (!context.mounted) return;
                final r = res['result'] as Map<String, dynamic>? ?? {};
                final sent = r['sent'] ?? 0;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      sent > 0
                          ? 'Tes push notification dikirim ke $sent perangkat.'
                          : 'Notifikasi tersimpan di daftar (${r['reason'] ?? 'belum ada token HP'}).',
                    ),
                  ),
                );
              } catch (e) {
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Gagal: $e')),
                );
              }
            },
          ),
          TextButton.icon(
            onPressed: _markingAll ? null : _markAllRead,
            icon: _markingAll
                ? const SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.done_all_rounded, size: 18),
            label: const Text('Tandai Dibaca', style: TextStyle(fontSize: 12.5)),
          ),
        ],
      ),
      body: RefreshIndicator(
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
            final items = List<Map<String, dynamic>>.from(data['items'] ?? []);
            if (items.isEmpty) {
              return const EmptyView(
                icon: Icons.notifications_off_outlined,
                message:
                    'Belum ada notifikasi.\nPemberitahuan terkait presensi, jadwal, tanqih, dan info KMI akan muncul di sini.',
              );
            }

            return ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, idx) {
                final item = items[idx];
                final id = int.tryParse(item['id']?.toString() ?? '') ?? 0;
                final isRead = (item['is_read'] == 1 || item['is_read'] == true || item['is_read']?.toString() == '1');
                final category = item['category']?.toString() ?? 'info';
                final (icon, color) = _categoryStyle(category);

                return Card(
                  color: isRead ? null : cs.primary.withValues(alpha: 0.06),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: (!isRead && id > 0) ? () => _markOneRead(id) : null,
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          CircleAvatar(
                            radius: 20,
                            backgroundColor: color.withValues(alpha: 0.14),
                            child: Icon(icon, color: color, size: 20),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        item['title']?.toString() ?? 'Notifikasi',
                                        style: TextStyle(
                                          fontWeight: isRead ? FontWeight.w600 : FontWeight.w800,
                                          fontSize: 14,
                                        ),
                                      ),
                                    ),
                                    if (!isRead)
                                      Container(
                                        width: 8,
                                        height: 8,
                                        margin: const EdgeInsets.only(left: 6),
                                        decoration: BoxDecoration(
                                          color: cs.primary,
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  item['body']?.toString() ?? '',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: Colors.grey.shade600,
                                    height: 1.35,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  item['created_at']?.toString() ?? '',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: Colors.grey.shade500,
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
            );
          },
        ),
      ),
    );
  }
}

