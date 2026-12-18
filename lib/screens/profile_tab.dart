import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';

class ProfileTab extends StatefulWidget {
  final ApiService api;
  final ThemeController themeController;
  final VoidCallback onOpenTheme;
  final VoidCallback onLogout;
  final VoidCallback onUserUpdated;

  const ProfileTab({
    required this.api,
    required this.themeController,
    required this.onOpenTheme,
    required this.onLogout,
    required this.onUserUpdated,
  });

  @override
  State<ProfileTab> createState() => ProfileTabState();
}

class ProfileTabState extends State<ProfileTab> {
  final _formKey = GlobalKey<FormState>();
  bool _uploadingPhoto = false;
  bool _savingProfile = false;
  bool _loadingProfile = false;

  late final TextEditingController _namaCtrl;
  late final TextEditingController _tempatLahirCtrl;
  late final TextEditingController _tanggalLahirCtrl;
  late final TextEditingController _nikCtrl;
  late final TextEditingController _hpCtrl;
  late final TextEditingController _tahunLulusCtrl;
  late final TextEditingController _namaAyahCtrl;
  late final TextEditingController _namaIbuCtrl;
  late final TextEditingController _alamatCtrl;

  String _jenisKelamin = '';
  String _pendidikanTerakhir = '';
  String _birthDateIso = ''; // YYYY-MM-DD

  static const _genderOptions = ['Laki-laki', 'Perempuan'];
  static const _pendidikanOptions = ['SMA/MA', 'D3', 'S1', 'S2', 'S3'];

  @override
  void initState() {
    super.initState();
    _namaCtrl = TextEditingController();
    _tempatLahirCtrl = TextEditingController();
    _tanggalLahirCtrl = TextEditingController();
    _nikCtrl = TextEditingController();
    _hpCtrl = TextEditingController();
    _tahunLulusCtrl = TextEditingController();
    _namaAyahCtrl = TextEditingController();
    _namaIbuCtrl = TextEditingController();
    _alamatCtrl = TextEditingController();
    _populateFromUser(widget.api.user ?? {});
    _refreshProfile();
  }

  @override
  void dispose() {
    _namaCtrl.dispose();
    _tempatLahirCtrl.dispose();
    _tanggalLahirCtrl.dispose();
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
    if (rawDate.isNotEmpty && rawDate != '0000-00-00') {
      _birthDateIso = rawDate;
      _tanggalLahirCtrl.text = _formatDisplayDate(rawDate);
    } else {
      _birthDateIso = '';
      _tanggalLahirCtrl.text = '';
    }
  }

  String _formatDisplayDate(String iso) {
    final dt = DateTime.tryParse(iso);
    if (dt == null) return iso;
    final dd = dt.day.toString().padLeft(2, '0');
    final mm = dt.month.toString().padLeft(2, '0');
    return '$dd / $mm / ${dt.year}';
  }

  Future<void> _refreshProfile() async {
    setState(() => _loadingProfile = true);
    try {
      final res = await widget.api.fetchProfile();
      if (!mounted) return;
      final u = res['user'] as Map<String, dynamic>?;
      if (u != null) {
        setState(() => _populateFromUser(u));
        widget.onUserUpdated();
      }
    } catch (_) {
      // Keep cached user if offline
    } finally {
      if (mounted) setState(() => _loadingProfile = false);
    }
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
    final iso =
        '${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
    setState(() {
      _birthDateIso = iso;
      _tanggalLahirCtrl.text = _formatDisplayDate(iso);
    });
  }

  Future<void> _saveBiodata() async {
    if (!_formKey.currentState!.validate()) return;
    HapticFeedback.selectionClick();
    setState(() => _savingProfile = true);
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
      widget.onUserUpdated();
      if (!mounted) return;
      final u = res['user'] as Map<String, dynamic>?;
      if (u != null) {
        setState(() => _populateFromUser(u));
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(res['message']?.toString() ?? 'Biodata berhasil disimpan.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
    } finally {
      if (mounted) setState(() => _savingProfile = false);
    }
  }

  InputDecoration _fieldDecoration(String label, {IconData? icon, Widget? suffix}) {
    return InputDecoration(
      labelText: label,
      prefixIcon: icon != null ? Icon(icon, size: 19) : null,
      suffixIcon: suffix,
      filled: true,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
    );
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
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Foto profil berhasil diperbarui.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mengunggah foto: $e')),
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
                  Text(
                    'Ubah Password',
                    style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                  const SizedBox(height: 12),
                  if (errMsg != null) ...[
                    Text(errMsg!, style: const TextStyle(color: Colors.redAccent, fontSize: 12)),
                    const SizedBox(height: 10),
                  ],
                  TextFormField(
                    controller: curCtrl,
                    obscureText: true,
                    decoration: InputDecoration(
                      filled: true,
                      labelText: 'Password Saat Ini',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                    ),
                    validator: (v) => (v == null || v.isEmpty) ? 'Wajib diisi' : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: newCtrl,
                    obscureText: true,
                    decoration: InputDecoration(
                      filled: true,
                      labelText: 'Password Baru (min. 6 karakter)',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                    ),
                    validator: (v) => (v == null || v.length < 6) ? 'Minimal 6 karakter' : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: confCtrl,
                    obscureText: true,
                    decoration: InputDecoration(
                      filled: true,
                      labelText: 'Konfirmasi Password Baru',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                    ),
                    validator: (v) => (v != newCtrl.text) ? 'Password tidak sama' : null,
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
                                  const SnackBar(content: Text('Password berhasil diperbarui.')),
                                );
                              }
                            } catch (e) {
                              setModalState(() {
                                saving = false;
                                errMsg = e.toString().replaceFirst('Exception: ', '');
                              });
                            }
                          },
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: saving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                          )
                        : const Text('Simpan Password',
                            style: TextStyle(fontWeight: FontWeight.w700)),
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
          fontSize: 32,
        ),
      ),
    );

    return RefreshIndicator(
      onRefresh: _refreshProfile,
      child: ListView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 108),
        children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Stack(
                  children: [
                    Container(
                      width: 92,
                      height: 92,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: cs.primary.withValues(alpha: 0.12),
                        border: Border.all(
                          color: cs.primary.withValues(alpha: 0.3),
                          width: 2.5,
                        ),
                      ),
                      child: ClipOval(
                        child: _uploadingPhoto
                            ? const Center(child: CircularProgressIndicator(strokeWidth: 2.5))
                            : (photoUrl != null
                                ? Image.network(
                                    photoUrl,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, _, _) => initialAvatar,
                                  )
                                : initialAvatar),
                      ),
                    ),
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: Material(
                        color: cs.primary,
                        shape: const CircleBorder(),
                        elevation: 2,
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: _uploadingPhoto ? null : _pickAndUploadPhoto,
                          child: const Padding(
                            padding: EdgeInsets.all(8),
                            child: Icon(Icons.camera_alt_rounded,
                                color: Colors.white, size: 17),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  nama,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
                ),
                const SizedBox(height: 3),
                Text(
                  '@$username • $role',
                  style: TextStyle(fontSize: 13, color: Colors.grey.shade500),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: cs.primary.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Skor Kelengkapan Profil',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: cs.primary,
                            ),
                          ),
                          Text(
                            '$profileScore% ($profileFilled/$profileTotal)',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                              color: cs.primary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: LinearProgressIndicator(
                          value: (profileScore / 100).clamp(0.0, 1.0),
                          minHeight: 7,
                          backgroundColor: cs.primary.withValues(alpha: 0.16),
                        ),
                      ),
                      if (profileScore < 100) ...[
                        const SizedBox(height: 6),
                        Text(
                          'Lengkapi foto dan biodata di bawah untuk mencapai 100%.',
                          style: TextStyle(fontSize: 11.5, color: Colors.grey.shade600),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Data Pribadi
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Text(
                            'Data Pribadi',
                            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5),
                          ),
                          const Spacer(),
                          if (_loadingProfile)
                            const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _namaCtrl,
                        readOnly: true,
                        decoration: _fieldDecoration('Nama Lengkap', icon: Icons.badge_outlined),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: _jenisKelamin.isEmpty ? null : _jenisKelamin,
                        decoration: _fieldDecoration('Jenis Kelamin', icon: Icons.wc_rounded),
                        hint: const Text('- Pilih -'),
                        items: _genderOptions
                            .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                            .toList(),
                        onChanged: (v) => setState(() => _jenisKelamin = v ?? ''),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _tempatLahirCtrl,
                        decoration:
                            _fieldDecoration('Tempat Lahir', icon: Icons.location_city_rounded),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _tanggalLahirCtrl,
                        readOnly: true,
                        onTap: _pickBirthDate,
                        decoration: _fieldDecoration(
                          'Tanggal Lahir',
                          icon: Icons.cake_outlined,
                          suffix: const Icon(Icons.calendar_today_rounded, size: 18),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _nikCtrl,
                        keyboardType: TextInputType.number,
                        maxLength: 16,
                        decoration: _fieldDecoration('NIK (16 digit)',
                                icon: Icons.credit_card_rounded)
                            .copyWith(counterText: ''),
                        validator: (v) {
                          final val = (v ?? '').trim();
                          if (val.isNotEmpty && !RegExp(r'^[0-9]{16}$').hasMatch(val)) {
                            return 'NIK harus 16 digit angka';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _hpCtrl,
                        keyboardType: TextInputType.phone,
                        decoration: _fieldDecoration('No. HP', icon: Icons.phone_android_rounded),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Pendidikan
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Pendidikan',
                        style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5),
                      ),
                      const SizedBox(height: 14),
                      DropdownButtonFormField<String>(
                        initialValue: _pendidikanTerakhir.isEmpty ? null : _pendidikanTerakhir,
                        decoration:
                            _fieldDecoration('Pendidikan Terakhir', icon: Icons.school_outlined),
                        hint: const Text('- Pilih -'),
                        items: _pendidikanOptions
                            .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                            .toList(),
                        onChanged: (v) => setState(() => _pendidikanTerakhir = v ?? ''),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _tahunLulusCtrl,
                        keyboardType: TextInputType.number,
                        maxLength: 4,
                        decoration:
                            _fieldDecoration('Tahun Lulus', icon: Icons.calendar_month_outlined)
                                .copyWith(counterText: ''),
                        validator: (v) {
                          final val = (v ?? '').trim();
                          if (val.isNotEmpty && !RegExp(r'^[0-9]{4}$').hasMatch(val)) {
                            return 'Tahun lulus harus 4 digit angka';
                          }
                          return null;
                        },
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Data Keluarga
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Data Keluarga',
                        style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5),
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _namaAyahCtrl,
                        decoration: _fieldDecoration('Nama Ayah', icon: Icons.person_outline),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _namaIbuCtrl,
                        decoration:
                            _fieldDecoration('Nama Ibu Kandung', icon: Icons.person_outline),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Alamat
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Alamat',
                        style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5),
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _alamatCtrl,
                        maxLines: 3,
                        decoration:
                            _fieldDecoration('Alamat Lengkap', icon: Icons.home_outlined),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              SizedBox(
                height: 50,
                child: FilledButton.icon(
                  onPressed: _savingProfile ? null : _saveBiodata,
                  style: FilledButton.styleFrom(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  icon: _savingProfile
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : const Icon(Icons.save_rounded),
                  label: Text(
                    _savingProfile ? 'Menyimpan...' : 'Simpan Biodata',
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Card(
          child: Column(
            children: [
              ListTile(
                leading: CircleAvatar(
                  backgroundColor: cs.primary.withValues(alpha: 0.12),
                  child: Icon(Icons.photo_camera_outlined, color: cs.primary, size: 20),
                ),
                title: const Text('Ganti Foto Profil',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14.5)),
                subtitle: const Text('Pilih foto baru dari galeri perangkat',
                    style: TextStyle(fontSize: 12)),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: _uploadingPhoto ? null : _pickAndUploadPhoto,
              ),
              const Divider(height: 1, indent: 68),
              ListTile(
                leading: CircleAvatar(
                  backgroundColor: Colors.indigo.withValues(alpha: 0.12),
                  child: const Icon(Icons.lock_reset_rounded, color: Colors.indigo, size: 20),
                ),
                title: const Text('Ubah Password',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14.5)),
                subtitle: const Text('Perbarui kata sandi akun Anda',
                    style: TextStyle(fontSize: 12)),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: _openChangePasswordSheet,
              ),
              const Divider(height: 1, indent: 68),
              ListTile(
                leading: CircleAvatar(
                  backgroundColor: Colors.purple.withValues(alpha: 0.12),
                  child: const Icon(Icons.palette_outlined, color: Colors.purple, size: 20),
                ),
                title: const Text('Tema & Mode Gelap',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14.5)),
                subtitle: Text(
                  '${widget.themeController.currentPreset.name} • ${switch (widget.themeController.themeMode) { ThemeMode.system => 'Ikuti Perangkat', ThemeMode.dark => 'Gelap', ThemeMode.light => 'Terang' }}',
                  style: const TextStyle(fontSize: 12),
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: widget.onOpenTheme,
              ),
              const Divider(height: 1, indent: 68),
              const ListTile(
                leading: CircleAvatar(
                  backgroundColor: Color(0x1F64748B),
                  child: Icon(Icons.info_outline_rounded, color: Colors.blueGrey, size: 20),
                ),
                title: Text('Versi Aplikasi',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14.5)),
                trailing: Text('1.0.0-beta',
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 50,
          child: OutlinedButton.icon(
            onPressed: widget.onLogout,
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.redAccent,
              side: BorderSide(color: Colors.redAccent.withValues(alpha: 0.4)),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            icon: const Icon(Icons.power_settings_new_rounded),
            label: const Text('Keluar Akun',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5)),
          ),
        ),
      ],
      ),
    );
  }
}

