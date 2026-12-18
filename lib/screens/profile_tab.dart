import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../widgets/common_views.dart';

class ProfileTab extends StatefulWidget {
  final ApiService api;
  final ThemeController themeController;
  final VoidCallback onOpenTheme;
  final VoidCallback onLogout;
  final VoidCallback onUserUpdated;
  final VoidCallback? onBack;

  const ProfileTab({
    required this.api,
    required this.themeController,
    required this.onOpenTheme,
    required this.onLogout,
    required this.onUserUpdated,
    this.onBack,
  });

  @override
  State<ProfileTab> createState() => ProfileTabState();
}

class ProfileTabState extends State<ProfileTab> {
  bool _uploadingPhoto = false;
  bool _refreshing = false;

  @override
  void initState() {
    super.initState();
    _refreshProfile(notify: false);
  }

  Future<void> _refreshProfile({bool notify = true}) async {
    if (_refreshing) return;
    setState(() => _refreshing = true);
    try {
      final res = await widget.api.fetchProfile();
      if (!mounted) return;
      if (res['user'] != null) {
        setState(() {});
        widget.onUserUpdated();
      }
      if (notify) {
        showRefreshNotice(context, 'Data profil berhasil diperbarui.');
      }
    } catch (_) {
      if (notify && mounted) {
        showRefreshNotice(
          context,
          'Gagal memperbarui data profil.',
          isError: true,
        );
      }
    } finally {
      if (mounted) setState(() => _refreshing = false);
    }
  }

  Future<void> _openEditProfile() async {
    HapticFeedback.selectionClick();
    final updated = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => EditProfilePage(
          api: widget.api,
          themeController: widget.themeController,
        ),
      ),
    );
    if (updated == true && mounted) {
      setState(() {});
      widget.onUserUpdated();
    }
  }

  Future<void> _pickAndUploadPhoto() async {
    HapticFeedback.selectionClick();
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 900,
      maxHeight: 900,
      imageQuality: 82,
    );
    if (picked == null) return;

    setState(() => _uploadingPhoto = true);
    try {
      final bytes = await picked.readAsBytes();
      await widget.api.uploadProfilePhoto(bytes, picked.name);
      widget.onUserUpdated();
      if (!mounted) return;
      setState(() {});
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Foto profil berhasil diperbarui.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal mengunggah foto: $e'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _uploadingPhoto = false);
    }
  }

  void _openChangePasswordSheet() {
    HapticFeedback.selectionClick();
    final curCtrl = TextEditingController();
    final newCtrl = TextEditingController();
    final confCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();
    bool saving = false;
    String? errMsg;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) {
        final isDark = Theme.of(ctx).brightness == Brightness.dark;
        final fieldFill =
            isDark ? const Color(0xFF1F242D) : const Color(0xFFF3F4F6);
        final muted = isDark ? Colors.grey.shade400 : Colors.grey.shade600;

        return StatefulBuilder(
          builder: (ctx, setModalState) => Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              4,
              20,
              MediaQuery.of(ctx).viewInsets.bottom + 24,
            ),
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Ubah Password',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 12),
                  if (errMsg != null) ...[
                    Text(errMsg!,
                        style: const TextStyle(
                            color: Colors.redAccent, fontSize: 12)),
                    const SizedBox(height: 10),
                  ],
                  TextFormField(
                    controller: curCtrl,
                    obscureText: true,
                    style: const TextStyle(fontSize: 13),
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: fieldFill,
                      hintText: 'Password saat ini',
                      hintStyle: TextStyle(fontSize: 12.5, color: muted),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(13),
                        borderSide: BorderSide.none,
                      ),
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 13),
                    ),
                    validator: (v) =>
                        (v == null || v.isEmpty) ? 'Wajib diisi' : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: newCtrl,
                    obscureText: true,
                    style: const TextStyle(fontSize: 13),
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: fieldFill,
                      hintText: 'Password baru (min. 6 karakter)',
                      hintStyle: TextStyle(fontSize: 12.5, color: muted),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(13),
                        borderSide: BorderSide.none,
                      ),
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 13),
                    ),
                    validator: (v) => (v == null || v.length < 6)
                        ? 'Minimal 6 karakter'
                        : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: confCtrl,
                    obscureText: true,
                    style: const TextStyle(fontSize: 13),
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: fieldFill,
                      hintText: 'Konfirmasi password baru',
                      hintStyle: TextStyle(fontSize: 12.5, color: muted),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(13),
                        borderSide: BorderSide.none,
                      ),
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 13),
                    ),
                    validator: (v) =>
                        (v != newCtrl.text) ? 'Password tidak sama' : null,
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: saving
                        ? null
                        : () async {
                            if (!formKey.currentState!.validate()) return;
                            setModalState(() {
                              saving = true;
                              errMsg = null;
                            });
                            try {
                              await widget.api.updatePassword(
                                currentPassword: curCtrl.text,
                                newPassword: newCtrl.text,
                              );
                              if (ctx.mounted) Navigator.pop(ctx);
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content:
                                        Text('Password berhasil diperbarui.'),
                                    behavior: SnackBarBehavior.floating,
                                  ),
                                );
                              }
                            } catch (e) {
                              setModalState(() {
                                saving = false;
                                errMsg = e
                                    .toString()
                                    .replaceFirst('Exception: ', '');
                              });
                            }
                          },
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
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
                        : const Text('Simpan Password',
                            style: TextStyle(
                                fontSize: 13.5, fontWeight: FontWeight.w700)),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? const Color(0xFF161B22) : const Color(0xFFF8FAFC);
    final cardBorder =
        isDark ? Colors.white.withValues(alpha: 0.08) : Colors.grey.shade200;
    final dividerColor =
        isDark ? Colors.white.withValues(alpha: 0.06) : Colors.grey.shade200;

    final user = widget.api.user ?? {};
    final nama = user['nama']?.toString() ?? 'Pengajar';
    final username = user['username']?.toString() ?? '-';
    final role = (user['role']?.toString() ?? 'pengajar').toUpperCase();
    final profileScore = (user['profile_score'] is int)
        ? user['profile_score'] as int
        : (int.tryParse(user['profile_score']?.toString() ?? '') ?? 0);
    final profileFilled = (user['profile_filled'] is int)
        ? user['profile_filled'] as int
        : (int.tryParse(user['profile_filled']?.toString() ?? '') ?? 0);
    final profileTotal = (user['profile_total'] is int)
        ? user['profile_total'] as int
        : (int.tryParse(user['profile_total']?.toString() ?? '') ?? 11);
    final rawPhoto = user['photo_url']?.toString();
    final photoUrl = (rawPhoto != null && rawPhoto.isNotEmpty)
        ? (rawPhoto.startsWith('http')
            ? rawPhoto
            : '${widget.api.baseUrl}/${rawPhoto.replaceFirst(RegExp(r'^/+'), '')}')
        : null;

    final initialAvatar = Center(
      child: Text(
        nama.isNotEmpty ? nama[0].toUpperCase() : 'G',
        style: TextStyle(
          color: cs.primary,
          fontWeight: FontWeight.w800,
          fontSize: 30,
        ),
      ),
    );

    return ThemedTabScaffold(
      themeController: widget.themeController,
      title: 'Profil Saya',
      onBack: widget.onBack ?? () {},
      onRefresh: () => _refreshProfile(notify: true),
      refreshing: _refreshing,
      body: RefreshIndicator(
        onRefresh: () => _refreshProfile(notify: true),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 108),
          children: [
          // Profile Summary Card
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: cardBorder),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Stack(
                      children: [
                        Container(
                          width: 68,
                          height: 68,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: cs.primary.withValues(alpha: 0.12),
                            border: Border.all(
                              color: cs.primary.withValues(alpha: 0.3),
                              width: 2,
                            ),
                          ),
                          child: ClipOval(
                            child: _uploadingPhoto
                                ? const Center(
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2))
                                : (photoUrl != null
                                    ? Image.network(
                                        photoUrl,
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, _, _) =>
                                            initialAvatar,
                                      )
                                    : initialAvatar),
                          ),
                        ),
                        Positioned(
                          right: 0,
                          bottom: 0,
                          child: GestureDetector(
                            onTap: _uploadingPhoto ? null : _pickAndUploadPhoto,
                            child: Container(
                              padding: const EdgeInsets.all(5),
                              decoration: BoxDecoration(
                                color: cs.primary,
                                shape: BoxShape.circle,
                                border: Border.all(color: cardBg, width: 1.8),
                              ),
                              child: const Icon(Icons.camera_alt_rounded,
                                  color: Colors.white, size: 12),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            nama,
                            style: const TextStyle(
                                fontWeight: FontWeight.w800, fontSize: 16),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '@$username • $role',
                            style: TextStyle(
                              fontSize: 12,
                              color: isDark
                                  ? Colors.grey.shade400
                                  : Colors.grey.shade600,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 9, vertical: 3.5),
                            decoration: BoxDecoration(
                              color: (profileScore >= 100
                                      ? const Color(0xFF10B981)
                                      : cs.primary)
                                  .withValues(alpha: isDark ? 0.18 : 0.10),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  profileScore >= 100
                                      ? Icons.verified_rounded
                                      : Icons.pie_chart_rounded,
                                  size: 13,
                                  color: profileScore >= 100
                                      ? const Color(0xFF10B981)
                                      : cs.primary,
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  profileScore >= 100
                                      ? 'Profil Lengkap (100%)'
                                      : 'Profil $profileScore% ($profileFilled/$profileTotal)',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: profileScore >= 100
                                        ? const Color(0xFF10B981)
                                        : cs.primary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 8),
            child: Text(
              'Akun & Biodata',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: isDark ? Colors.grey.shade400 : Colors.grey.shade600,
              ),
            ),
          ),
          Material(
            color: cardBg,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: BorderSide(color: cardBorder),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                _ProfileMenuTile(
                  icon: Icons.person_outline_rounded,
                  iconColor: cs.primary,
                  title: 'Edit Profil & Biodata',
                  subtitle: profileScore < 100
                      ? 'Lengkapi biodata untuk mencapai 100%'
                      : 'Data pribadi, pendidikan, dan alamat',
                  onTap: _openEditProfile,
                ),
                Divider(height: 1, indent: 60, color: dividerColor),
                _ProfileMenuTile(
                  icon: Icons.photo_camera_outlined,
                  iconColor: Colors.teal,
                  title: 'Ganti Foto Profil',
                  subtitle: 'Unggah foto terbaru dari galeri',
                  onTap: _uploadingPhoto ? null : _pickAndUploadPhoto,
                ),
                Divider(height: 1, indent: 60, color: dividerColor),
                _ProfileMenuTile(
                  icon: Icons.lock_reset_rounded,
                  iconColor: Colors.indigo,
                  title: 'Ubah Password',
                  subtitle: 'Perbarui kata sandi akun Anda',
                  onTap: _openChangePasswordSheet,
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 8),
            child: Text(
              'Preferensi & Lainnya',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: isDark ? Colors.grey.shade400 : Colors.grey.shade600,
              ),
            ),
          ),
          Material(
            color: cardBg,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: BorderSide(color: cardBorder),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                _ProfileMenuTile(
                  icon: Icons.palette_outlined,
                  iconColor: Colors.purple,
                  title: 'Tema & Mode Gelap',
                  subtitle:
                      '${widget.themeController.currentPreset.name} • ${switch (widget.themeController.themeMode) { ThemeMode.system => 'Ikuti Perangkat', ThemeMode.dark => 'Gelap', ThemeMode.light => 'Terang' }}',
                  onTap: widget.onOpenTheme,
                ),
                Divider(height: 1, indent: 60, color: dividerColor),
                const ListTile(
                  contentPadding:
                      EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  leading: CircleAvatar(
                    radius: 18,
                    backgroundColor: Color(0x1F64748B),
                    child: Icon(Icons.info_outline_rounded,
                        color: Colors.blueGrey, size: 18),
                  ),
                  title: Text('Versi Aplikasi',
                      style:
                          TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5)),
                  trailing: Text('1.0.0-beta',
                      style:
                          TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          SizedBox(
            height: 46,
            child: OutlinedButton.icon(
              onPressed: widget.onLogout,
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.redAccent,
                side: BorderSide(color: Colors.redAccent.withValues(alpha: 0.35)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: const Icon(Icons.power_settings_new_rounded, size: 18),
              label: const Text('Keluar Akun',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
            ),
          ),
        ],
      ),
      ),
    );
  }
}

class _ProfileMenuTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  const _ProfileMenuTile({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      leading: CircleAvatar(
        radius: 18,
        backgroundColor: iconColor.withValues(alpha: 0.12),
        child: Icon(icon, color: iconColor, size: 18),
      ),
      title: Text(
        title,
        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
      ),
      subtitle: Text(
        subtitle,
        style: const TextStyle(fontSize: 11.5),
      ),
      trailing: const Icon(Icons.chevron_right_rounded, size: 20),
    );
  }
}

class EditProfilePage extends StatefulWidget {
  final ApiService api;
  final ThemeController themeController;

  const EditProfilePage({
    super.key,
    required this.api,
    required this.themeController,
  });

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  final _formKey = GlobalKey<FormState>();
  bool _saving = false;

  late final TextEditingController _namaCtrl;
  late final TextEditingController _tempatLahirCtrl;
  late final TextEditingController _nikCtrl;
  late final TextEditingController _hpCtrl;
  late final TextEditingController _tahunLulusCtrl;
  late final TextEditingController _namaAyahCtrl;
  late final TextEditingController _namaIbuCtrl;
  late final TextEditingController _alamatCtrl;

  String _jenisKelamin = '';
  String _pendidikanTerakhir = '';
  String _birthDateIso = '';

  static const _genderOptions = ['Laki-laki', 'Perempuan'];
  static const _pendidikanOptions = ['SMA/MA', 'D3', 'S1', 'S2', 'S3'];

  @override
  void initState() {
    super.initState();
    _namaCtrl = TextEditingController();
    _tempatLahirCtrl = TextEditingController();
    _nikCtrl = TextEditingController();
    _hpCtrl = TextEditingController();
    _tahunLulusCtrl = TextEditingController();
    _namaAyahCtrl = TextEditingController();
    _namaIbuCtrl = TextEditingController();
    _alamatCtrl = TextEditingController();
    _populateFromUser(widget.api.user ?? {});
  }

  @override
  void dispose() {
    _namaCtrl.dispose();
    _tempatLahirCtrl.dispose();
    _nikCtrl.dispose();
    _hpCtrl.dispose();
    _tahunLulusCtrl.dispose();
    _namaAyahCtrl.dispose();
    _namaIbuCtrl.dispose();
    _alamatCtrl.dispose();
    super.dispose();
  }

  void _populateFromUser(Map<String, dynamic> u) {
    _namaCtrl.text = u['nama']?.toString() ?? '';
    _tempatLahirCtrl.text = u['tempat_lahir']?.toString() ?? '';
    _nikCtrl.text = u['nik']?.toString() ?? '';
    _hpCtrl.text = u['hp']?.toString() ?? '';
    _tahunLulusCtrl.text = u['tahun_lulus']?.toString() ?? '';
    _namaAyahCtrl.text = u['nama_ayah']?.toString() ?? '';
    _namaIbuCtrl.text = u['nama_ibu']?.toString() ?? '';
    _alamatCtrl.text = u['alamat']?.toString() ?? '';

    final g = u['jenis_kelamin']?.toString() ?? '';
    _jenisKelamin = _genderOptions.contains(g) ? g : '';

    final p = u['pendidikan_terakhir']?.toString() ?? '';
    _pendidikanTerakhir = _pendidikanOptions.contains(p) ? p : '';

    final rawDate = u['tanggal_lahir']?.toString() ?? '';
    _birthDateIso =
        (rawDate.isNotEmpty && rawDate != '0000-00-00') ? rawDate : '';
  }

  String _formatDisplayDate(String iso) {
    if (iso.isEmpty) return 'Pilih tanggal lahir';
    final dt = DateTime.tryParse(iso);
    if (dt == null) return iso;
    final dd = dt.day.toString().padLeft(2, '0');
    final mm = dt.month.toString().padLeft(2, '0');
    return '$dd / $mm / ${dt.year}';
  }

  Future<void> _pickBirthDate() async {
    HapticFeedback.selectionClick();
    final initial = DateTime.tryParse(_birthDateIso) ?? DateTime(1990, 1, 1);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(1940),
      lastDate: DateTime.now(),
    );
    if (picked == null) return;
    setState(() {
      _birthDateIso =
          '${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    HapticFeedback.selectionClick();
    setState(() => _saving = true);
    try {
      final res = await widget.api.updateProfile({
        'jenis_kelamin': _jenisKelamin,
        'tempat_lahir': _tempatLahirCtrl.text.trim(),
        'tanggal_lahir': _birthDateIso,
        'nik': _nikCtrl.text.trim(),
        'hp': _hpCtrl.text.trim(),
        'pendidikan_terakhir': _pendidikanTerakhir,
        'tahun_lulus': _tahunLulusCtrl.text.trim(),
        'nama_ayah': _namaAyahCtrl.text.trim(),
        'nama_ibu': _namaIbuCtrl.text.trim(),
        'alamat': _alamatCtrl.text.trim(),
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              res['message']?.toString() ?? 'Biodata berhasil disimpan.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  InputDecoration _cleanInput(String hint, Color fill, Color muted) {
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(fontSize: 12.5, color: muted),
      filled: true,
      fillColor: fill,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12.5),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: BorderSide.none,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fieldFill =
        isDark ? const Color(0xFF161B22) : const Color(0xFFF3F4F6);
    final muted = isDark ? Colors.grey.shade400 : Colors.grey.shade600;

    return Scaffold(
      body: ThemedTabScaffold(
        themeController: widget.themeController,
        title: 'Edit Profil',
        onBack: () => Navigator.of(context).pop(false),
        body: Form(
          key: _formKey,
          child: ListView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(18, 20, 18, 36),
            children: [
              _ProfileFieldLabel('Nama Lengkap', muted),
              const SizedBox(height: 6),
              TextFormField(
                controller: _namaCtrl,
                enabled: false,
                style: TextStyle(fontSize: 13, color: muted),
                decoration: _cleanInput('Nama lengkap', fieldFill, muted),
              ),
              const SizedBox(height: 14),

              _ProfileFieldLabel('Jenis Kelamin', muted),
              const SizedBox(height: 6),
              Row(
                children: _genderOptions.map((g) {
                  final selected = _jenisKelamin == g;
                  return Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(
                        right: g == _genderOptions.last ? 0 : 8,
                      ),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(11),
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(() => _jenisKelamin = g);
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(
                            color: selected
                                ? cs.primary
                                    .withValues(alpha: isDark ? 0.22 : 0.12)
                                : fieldFill,
                            borderRadius: BorderRadius.circular(11),
                            border: Border.all(
                              color: selected
                                  ? cs.primary.withValues(alpha: 0.6)
                                  : Colors.transparent,
                            ),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            g,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight:
                                  selected ? FontWeight.w700 : FontWeight.w500,
                              color: selected ? cs.primary : muted,
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),

              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _ProfileFieldLabel('Tempat Lahir', muted),
                        const SizedBox(height: 6),
                        TextFormField(
                          controller: _tempatLahirCtrl,
                          style: const TextStyle(fontSize: 13),
                          decoration:
                              _cleanInput('Kota lahir', fieldFill, muted),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _ProfileFieldLabel('Tanggal Lahir', muted),
                        const SizedBox(height: 6),
                        InkWell(
                          borderRadius: BorderRadius.circular(13),
                          onTap: _pickBirthDate,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 12.5),
                            decoration: BoxDecoration(
                              color: fieldFill,
                              borderRadius: BorderRadius.circular(13),
                            ),
                            child: Row(
                              children: [
                                Icon(Icons.calendar_today_rounded,
                                    size: 15, color: cs.primary),
                                const SizedBox(width: 7),
                                Expanded(
                                  child: Text(
                                    _formatDisplayDate(_birthDateIso),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: _birthDateIso.isEmpty
                                          ? muted
                                          : null,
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
                ],
              ),
              const SizedBox(height: 14),

              _ProfileFieldLabel('NIK (16 Digit)', muted),
              const SizedBox(height: 6),
              TextFormField(
                controller: _nikCtrl,
                keyboardType: TextInputType.number,
                maxLength: 16,
                style: const TextStyle(fontSize: 13),
                decoration: _cleanInput('Nomor Induk Kependudukan', fieldFill, muted)
                    .copyWith(counterText: ''),
              ),
              const SizedBox(height: 14),

              _ProfileFieldLabel('No. HP / WhatsApp', muted),
              const SizedBox(height: 6),
              TextFormField(
                controller: _hpCtrl,
                keyboardType: TextInputType.phone,
                style: const TextStyle(fontSize: 13),
                decoration: _cleanInput('08xxxxxxxxxx', fieldFill, muted),
              ),
              const SizedBox(height: 14),

              _ProfileFieldLabel('Pendidikan Terakhir', muted),
              const SizedBox(height: 6),
              Wrap(
                spacing: 7,
                runSpacing: 7,
                children: _pendidikanOptions.map((p) {
                  final selected = _pendidikanTerakhir == p;
                  return InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() => _pendidikanTerakhir = p);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 13, vertical: 8),
                      decoration: BoxDecoration(
                        color: selected
                            ? cs.primary.withValues(alpha: isDark ? 0.22 : 0.12)
                            : fieldFill,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: selected
                              ? cs.primary.withValues(alpha: 0.6)
                              : Colors.transparent,
                        ),
                      ),
                      child: Text(
                        p,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight:
                              selected ? FontWeight.w700 : FontWeight.w500,
                          color: selected ? cs.primary : muted,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),

              _ProfileFieldLabel('Tahun Lulus', muted),
              const SizedBox(height: 6),
              TextFormField(
                controller: _tahunLulusCtrl,
                keyboardType: TextInputType.number,
                maxLength: 4,
                style: const TextStyle(fontSize: 13),
                decoration: _cleanInput('Contoh: 2018', fieldFill, muted)
                    .copyWith(counterText: ''),
              ),
              const SizedBox(height: 14),

              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _ProfileFieldLabel('Nama Ayah', muted),
                        const SizedBox(height: 6),
                        TextFormField(
                          controller: _namaAyahCtrl,
                          style: const TextStyle(fontSize: 13),
                          decoration:
                              _cleanInput('Nama ayah', fieldFill, muted),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _ProfileFieldLabel('Nama Ibu', muted),
                        const SizedBox(height: 6),
                        TextFormField(
                          controller: _namaIbuCtrl,
                          style: const TextStyle(fontSize: 13),
                          decoration:
                              _cleanInput('Nama ibu', fieldFill, muted),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              _ProfileFieldLabel('Alamat Lengkap', muted),
              const SizedBox(height: 6),
              TextFormField(
                controller: _alamatCtrl,
                maxLines: 3,
                style: const TextStyle(fontSize: 13, height: 1.45),
                decoration:
                    _cleanInput('Alamat domisili saat ini', fieldFill, muted),
              ),
              const SizedBox(height: 22),

              SizedBox(
                width: double.infinity,
                height: 46,
                child: FilledButton(
                  onPressed: _saving ? null : _save,
                  style: FilledButton.styleFrom(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(13),
                    ),
                  ),
                  child: _saving
                      ? SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: cs.onPrimary,
                          ),
                        )
                      : const Text(
                          'Simpan Biodata',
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
      ),
    );
  }
}

class _ProfileFieldLabel extends StatelessWidget {
  final String text;
  final Color color;

  const _ProfileFieldLabel(this.text, this.color);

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
