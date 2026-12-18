import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../widgets/common_views.dart';

class BeritaListPage extends StatefulWidget {
  final ApiService api;
  final ThemeController? themeController;

  const BeritaListPage({super.key, required this.api, this.themeController});

  @override
  State<BeritaListPage> createState() => _BeritaListPageState();
}

class _BeritaListPageState extends State<BeritaListPage> {
  static const int _pageSize = 5;
  final List<Map<String, dynamic>> _items = [];
  int _page = 1;
  bool _loading = true;
  bool _loadingMore = false;
  bool _hasMore = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadInitial();
  }

  Future<void> _loadInitial({bool refresh = false}) async {
    setState(() {
      _loading = true;
      _error = null;
      _page = 1;
    });
    try {
      final res = await widget.api
          .getBerita(limit: _pageSize, page: 1, refresh: refresh);
      final list =
          (res['items'] as List? ?? []).cast<Map<String, dynamic>>();
      if (!mounted) return;
      setState(() {
        _items
          ..clear()
          ..addAll(list);
        _hasMore = res['has_more'] == true || list.length >= _pageSize;
        _loading = false;
      });
      if (refresh) {
        showRefreshNotice(context, 'Daftar berita berhasil diperbarui.');
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
      if (refresh) {
        showRefreshNotice(
          context,
          'Gagal memperbarui berita.',
          isError: true,
        );
      }
    }
  }

  Future<void> _loadMore() async {
    if (_loadingMore || !_hasMore) return;
    setState(() => _loadingMore = true);
    final nextPage = _page + 1;
    try {
      final res = await widget.api.getBerita(limit: _pageSize, page: nextPage);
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
          content: Text('Gagal memuat berita lebih lama.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _refresh() => _loadInitial(refresh: true);

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final headerColors = widget.themeController != null
        ? [
            widget.themeController!.currentPreset.headerStart(isDark),
            widget.themeController!.currentPreset.headerEnd(isDark),
          ]
        : [
            cs.primary,
            Color.lerp(cs.primary, Colors.black, isDark ? 0.45 : 0.25)!,
          ];
    final sheetBg = isDark ? const Color(0xFF0D1117) : Colors.white;
    final cardBg = isDark ? const Color(0xFF161B22) : const Color(0xFFF8FAFC);
    final cardBorder =
        isDark ? Colors.white.withValues(alpha: 0.08) : Colors.grey.shade200;

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: headerColors,
          ),
        ),
        child: CustomPaint(
          painter: HeaderTexturePainter(isDark: isDark),
          child: Column(
            children: [
              SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(8, 6, 8, 16),
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.arrow_back_ios_new_rounded,
                            color: Colors.white, size: 20),
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                      const Expanded(
                        child: Text(
                          'Berita Pondok',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.refresh_rounded,
                            color: Colors.white, size: 22),
                        onPressed: _refresh,
                      ),
                    ],
                  ),
                ),
              ),
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: sheetBg,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(28)),
              ),
              child: ClipRRect(
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(28)),
                child: Builder(
                  builder: (context) {
                    if (_loading) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (_error != null && _items.isEmpty) {
                      return ErrorView(
                        message: _error!,
                        onRetry: _refresh,
                      );
                    }
                    if (_items.isEmpty) {
                      return const EmptyView(
                        icon: Icons.newspaper_rounded,
                        message: 'Belum ada berita tersedia.',
                      );
                    }

                    return RefreshIndicator(
                      onRefresh: _refresh,
                      child: ListView.separated(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
                        itemCount: _items.length + (_hasMore ? 1 : 0),
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder: (context, i) {
                          if (i >= _items.length) {
                            return Padding(
                              padding: const EdgeInsets.only(top: 6, bottom: 8),
                              child: Center(
                                child: _loadingMore
                                    ? const Padding(
                                        padding: EdgeInsets.all(10),
                                        child: SizedBox(
                                          width: 22,
                                          height: 22,
                                          child: CircularProgressIndicator(
                                              strokeWidth: 2.2),
                                        ),
                                      )
                                    : TextButton.icon(
                                        onPressed: _loadMore,
                                        icon: const Icon(
                                          Icons.expand_more_rounded,
                                          size: 20,
                                        ),
                                        label: const Text(
                                          'Muat berita lebih lama',
                                          style: TextStyle(
                                            fontSize: 13.5,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                              ),
                            );
                          }

                          final item = _items[i];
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
                              decoration: BoxDecoration(
                                color: cardBg,
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(color: cardBorder),
                              ),
                              padding: const EdgeInsets.all(12),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(12),
                                    child: SizedBox(
                                      width: 92,
                                      height: 92,
                                      child: (imageUrl != null &&
                                              imageUrl.isNotEmpty)
                                          ? Image.network(
                                              imageUrl,
                                              fit: BoxFit.cover,
                                              errorBuilder: (_, _, _) =>
                                                  _NewsImagePlaceholder(
                                                      cs: cs, isDark: isDark),
                                            )
                                          : _NewsImagePlaceholder(
                                              cs: cs, isDark: isDark),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          item['date_label']?.toString() ?? '',
                                          style: TextStyle(
                                            fontSize: 11,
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
                                            fontSize: 13.5,
                                            fontWeight: FontWeight.w700,
                                            height: 1.3,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          item['excerpt']?.toString() ?? '',
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            height: 1.35,
                                            color: isDark
                                                ? Colors.grey.shade400
                                                : Colors.grey.shade600,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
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
      ),
    );
  }
}

class BeritaDetailPage extends StatelessWidget {
  final Map<String, dynamic> item;
  final ApiService? api;
  final ThemeController? themeController;

  const BeritaDetailPage({
    super.key,
    required this.item,
    this.api,
    this.themeController,
  });

  String? _resolveImageUrl(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    if (raw.startsWith('/') && api != null) {
      return '${api!.baseUrl}$raw';
    }
    return raw;
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final headerColors = themeController != null
        ? [
            themeController!.currentPreset.headerStart(isDark),
            themeController!.currentPreset.headerEnd(isDark),
          ]
        : [
            cs.primary,
            Color.lerp(cs.primary, Colors.black, isDark ? 0.45 : 0.25)!,
          ];
    final sheetBg = isDark ? const Color(0xFF0D1117) : Colors.white;
    final imageUrl = _resolveImageUrl(item['image']?.toString());
    final rawBlocks = (item['blocks'] as List? ?? []);
    final blocks = rawBlocks
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: headerColors,
          ),
        ),
        child: CustomPaint(
          painter: HeaderTexturePainter(isDark: isDark),
          child: Column(
            children: [
              SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(8, 6, 8, 16),
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.arrow_back_ios_new_rounded,
                            color: Colors.white, size: 20),
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                      const Expanded(
                        child: Text(
                          'Baca Berita',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const SizedBox(width: 48),
                    ],
                  ),
                ),
              ),
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: sheetBg,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(28)),
              ),
              child: ClipRRect(
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(28)),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 22, 20, 40),
                  children: [
                    if (imageUrl != null && imageUrl.isNotEmpty) ...[
                      ClipRRect(
                        borderRadius: BorderRadius.circular(18),
                        child: AspectRatio(
                          aspectRatio: 16 / 9,
                          child: Image.network(
                            imageUrl,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => _NewsImagePlaceholder(
                                cs: cs, isDark: isDark),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: cs.primary
                                .withValues(alpha: isDark ? 0.18 : 0.10),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            item['date_label']?.toString() ?? '',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: cs.primary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            item['author']?.toString() ?? 'Tim Redaksi',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: isDark
                                  ? Colors.grey.shade400
                                  : Colors.grey.shade600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      item['title']?.toString() ?? '-',
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        height: 1.32,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Divider(
                      height: 1,
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.08)
                          : Colors.grey.shade200,
                    ),
                    const SizedBox(height: 16),
                    if (blocks.isEmpty)
                      Text(
                        item['excerpt']?.toString() ?? '',
                        style: TextStyle(
                          fontSize: 14.5,
                          height: 1.65,
                          color: isDark
                              ? Colors.grey.shade200
                              : Colors.grey.shade800,
                        ),
                      )
                    else
                      ...blocks.map((b) => _buildBlock(context, b, cs, isDark)),
                  ],
                ),
              ),
            ),
          ),
        ],
          ),
        ),
      ),
    );
  }

  Widget _buildBlock(
    BuildContext context,
    Map<String, dynamic> b,
    ColorScheme cs,
    bool isDark,
  ) {
    final type = b['type']?.toString() ?? 'paragraph';
    if (type == 'image') {
      final url = _resolveImageUrl(b['url']?.toString());
      if (url == null || url.isEmpty) return const SizedBox.shrink();
      return Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: Image.network(
            url,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => const SizedBox.shrink(),
          ),
        ),
      );
    }

    final text = b['text']?.toString() ?? '';
    if (text.isEmpty) return const SizedBox.shrink();

    if (type == 'heading') {
      return Padding(
        padding: const EdgeInsets.only(top: 6, bottom: 10),
        child: Text(
          text,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            height: 1.35,
          ),
        ),
      );
    }

    if (type == 'quote') {
      return Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
        decoration: BoxDecoration(
          color: cs.primary.withValues(alpha: isDark ? 0.10 : 0.06),
          borderRadius: const BorderRadius.horizontal(
            right: Radius.circular(12),
          ),
          border: Border(
            left: BorderSide(color: cs.primary, width: 3.5),
          ),
        ),
        child: Text(
          text,
          style: TextStyle(
            fontSize: 14,
            fontStyle: FontStyle.italic,
            height: 1.55,
            color: isDark ? Colors.grey.shade200 : Colors.grey.shade800,
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 14.5,
          height: 1.68,
          color: isDark ? Colors.grey.shade200 : Colors.grey.shade800,
        ),
      ),
    );
  }
}

class _NewsImagePlaceholder extends StatelessWidget {
  final ColorScheme cs;
  final bool isDark;

  const _NewsImagePlaceholder({required this.cs, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: cs.primary.withValues(alpha: isDark ? 0.16 : 0.08),
      alignment: Alignment.center,
      child: Icon(
        Icons.newspaper_rounded,
        size: 32,
        color: cs.primary.withValues(alpha: 0.7),
      ),
    );
  }
}
