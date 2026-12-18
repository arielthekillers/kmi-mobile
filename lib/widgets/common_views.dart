import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_theme.dart';

String monthKeyOffset(int monthsBack) {
  final now = DateTime.now();
  final target = DateTime(now.year, now.month - monthsBack, 1);
  return '${target.year}-${target.month.toString().padLeft(2, '0')}';
}

class MonthFilterBar extends StatelessWidget {
  final String? selectedMonth;
  final ValueChanged<String?> onChanged;

  const MonthFilterBar({required this.selectedMonth, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final dividerColor = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : Colors.grey.shade200;
    final thisMonth = monthKeyOffset(0);
    final lastMonth = monthKeyOffset(1);
    final options = <(String, String?)>[
      ('Bulan Ini', thisMonth),
      ('Bulan Lalu', lastMonth),
      ('Semua', null),
    ];

    return Container(
      height: 46,
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: dividerColor)),
      ),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: options.length,
        separatorBuilder: (_, _) => const SizedBox(width: 24),
        itemBuilder: (context, i) {
          final opt = options[i];
          final active = selectedMonth == opt.$2;
          return InkWell(
            onTap: () {
              HapticFeedback.selectionClick();
              onChanged(opt.$2);
            },
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Text(
                    opt.$1,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: active ? FontWeight.w800 : FontWeight.w500,
                      color: active
                          ? cs.primary
                          : (isDark ? Colors.grey.shade400 : Colors.grey.shade600),
                    ),
                  ),
                ),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  height: 2.5,
                  width: active ? 28 : 0,
                  decoration: BoxDecoration(
                    color: cs.primary,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}


class AccentCard extends StatelessWidget {
  final Color accentColor;
  final String title;
  final String subtitle;
  final String pillLabel;

  const AccentCard({
    required this.accentColor,
    required this.title,
    required this.subtitle,
    required this.pillLabel,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              width: 2.5,
              margin: const EdgeInsets.symmetric(vertical: 2),
              decoration: BoxDecoration(
                color: accentColor,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 15.5,
                            letterSpacing: -0.2,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 7,
                            height: 7,
                            decoration: BoxDecoration(
                              color: accentColor,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            pillLabel,
                            style: TextStyle(
                              color: accentColor,
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 13,
                      color: isDark ? Colors.grey.shade400 : Colors.grey.shade600,
                      height: 1.45,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class EmptyView extends StatelessWidget {
  final IconData icon;
  final String message;

  const EmptyView({required this.icon, required this.message});

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 24),
      children: [
        const SizedBox(height: 80),
        Icon(icon, size: 52, color: Colors.grey.shade400),
        const SizedBox(height: 12),
        Text(
          message,
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
        ),
      ],
    );
  }
}

class ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const ErrorView({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const SizedBox(height: 60),
        const Icon(Icons.cloud_off_rounded, size: 48, color: Colors.redAccent),
        const SizedBox(height: 12),
        Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 13),
        ),
        const SizedBox(height: 14),
        Center(
          child: FilledButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Coba Lagi'),
          ),
        ),
      ],
    );
  }
}


class HeaderTexturePainter extends CustomPainter {
  final bool isDark;

  const HeaderTexturePainter({required this.isDark});

  @override
  void paint(Canvas canvas, Size size) {
    final orbPaint = Paint()
      ..color = Colors.white.withValues(alpha: isDark ? 0.05 : 0.09)
      ..style = PaintingStyle.fill;

    canvas.drawCircle(
      Offset(size.width * 0.92, size.height * 0.06),
      110,
      orbPaint,
    );
    canvas.drawCircle(
      Offset(size.width * 0.10, size.height * 0.28),
      85,
      orbPaint,
    );

    final ringPaint = Paint()
      ..color = Colors.white.withValues(alpha: isDark ? 0.06 : 0.11)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1;

    for (final r in [75.0, 115.0, 155.0]) {
      canvas.drawCircle(
        Offset(size.width * 0.88, size.height * 0.04),
        r,
        ringPaint,
      );
    }

    final dotPaint = Paint()
      ..color = Colors.white.withValues(alpha: isDark ? 0.06 : 0.09)
      ..style = PaintingStyle.fill;

    const step = 22.0;
    final maxY = (size.height * 0.42).clamp(160.0, 320.0);
    for (double x = 14; x < size.width; x += step) {
      for (double y = 14; y < maxY; y += step) {
        canvas.drawCircle(Offset(x, y), 1.0, dotPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant HeaderTexturePainter oldDelegate) =>
      oldDelegate.isDark != isDark;
}

class ThemedTabScaffold extends StatelessWidget {
  final ThemeController themeController;
  final String title;
  final VoidCallback onBack;
  final VoidCallback? onRefresh;
  final bool refreshing;
  final Widget? headerBottom;
  final Widget body;

  const ThemedTabScaffold({
    super.key,
    required this.themeController,
    required this.title,
    required this.onBack,
    this.onRefresh,
    this.refreshing = false,
    this.headerBottom,
    required this.body,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final preset = themeController.currentPreset;
    final headerStart = preset.headerStart(isDark);
    final headerEnd = preset.headerEnd(isDark);
    final sheetBg = isDark ? const Color(0xFF0D1117) : Colors.white;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarIconBrightness:
            isDark ? Brightness.light : Brightness.dark,
      ),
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
          child: Column(
            children: [
              SafeArea(
                bottom: false,
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(8, 4, 8, 6),
                      child: Row(
                        children: [
                          IconButton(
                            tooltip: 'Kembali ke Beranda',
                            icon: const Icon(
                              Icons.arrow_back_ios_new_rounded,
                              size: 19,
                              color: Colors.white,
                            ),
                            onPressed: onBack,
                          ),
                          Expanded(
                            child: Text(
                              title,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.2,
                              ),
                            ),
                          ),
                          if (onRefresh != null)
                            IconButton(
                              tooltip: 'Muat ulang',
                              onPressed: refreshing ? null : onRefresh,
                              icon: refreshing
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
                                      color: Colors.white,
                                      size: 21,
                                    ),
                            )
                          else
                            const SizedBox(width: 48),
                        ],
                      ),
                    ),
                    if (headerBottom != null) headerBottom!,
                    const SizedBox(height: 14),
                  ],
                ),
              ),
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
                    child: body,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ThemedDailyNavigator extends StatelessWidget {
  final String dateLabel;
  final bool isToday;
  final VoidCallback onPrev;
  final VoidCallback? onNext;

  const ThemedDailyNavigator({
    super.key,
    required this.dateLabel,
    required this.isToday,
    required this.onPrev,
    required this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          IconButton(
            tooltip: 'Hari Sebelumnya',
            onPressed: onPrev,
            icon: const Icon(
              Icons.chevron_left_rounded,
              size: 26,
              color: Colors.white,
            ),
          ),
          const SizedBox(width: 4),
          Flexible(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  dateLabel,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.2,
                  ),
                ),
                if (isToday)
                  Container(
                    margin: const EdgeInsets.only(top: 3),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.20),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Text(
                      'Hari Ini',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 4),
          IconButton(
            tooltip: isToday ? null : 'Hari Berikutnya',
            onPressed: isToday ? null : onNext,
            icon: Icon(
              Icons.chevron_right_rounded,
              size: 26,
              color: isToday
                  ? Colors.white.withValues(alpha: 0.30)
                  : Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}

void showRefreshNotice(
  BuildContext context,
  String message, {
  bool isError = false,
}) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;
  final hasBottomBar = Scaffold.maybeOf(context)?.widget.bottomNavigationBar != null;
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(
    SnackBar(
      duration: const Duration(seconds: 2),
      behavior: SnackBarBehavior.floating,
      margin: EdgeInsets.fromLTRB(16, 0, 16, hasBottomBar ? 92 : 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      content: Row(
        children: [
          Icon(
            isError ? Icons.error_outline_rounded : Icons.check_circle_rounded,
            size: 18,
            color: isError ? Colors.redAccent : const Color(0xFF10B981),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    ),
  );
}
