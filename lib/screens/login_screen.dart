import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';

class LoginScreen extends StatefulWidget {
  final ApiService api;
  final ThemeController themeController;
  final VoidCallback onLoginSuccess;

  const LoginScreen({
    super.key,
    required this.api,
    required this.themeController,
    required this.onLoginSuccess,
  });

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with TickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _userCtrl = TextEditingController();
  final _passCtrl = TextEditingController();

  late final AnimationController _enterCtrl;
  late final Animation<double> _formFade;
  late final Animation<Offset> _formSlide;
  late final AnimationController _waveCtrl;

  bool _loading = false;
  bool _obscure = true;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _enterCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    );
    _formFade = CurvedAnimation(parent: _enterCtrl, curve: Curves.easeOut);
    _formSlide = Tween<Offset>(
      begin: const Offset(0, 0.08),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _enterCtrl, curve: Curves.easeOutCubic));
    _enterCtrl.forward();

    _waveCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _enterCtrl.dispose();
    _waveCtrl.dispose();
    _userCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    HapticFeedback.lightImpact();
    setState(() {
      _loading = true;
      _errorText = null;
    });

    try {
      final res = await widget.api.login(
        username: _userCtrl.text,
        password: _passCtrl.text,
      );
      if (!mounted) return;
      if (res['success'] == true) {
        widget.onLoginSuccess();
      } else {
        setState(() => _errorText = res['message']?.toString() ?? 'Login gagal');
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _errorText = 'Tidak dapat terhubung ke server: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final preset = widget.themeController.currentPreset;
    final headerStart = preset.headerStart(isDark);
    final headerEnd = preset.headerEnd(isDark);
    final surfaceBg = isDark ? const Color(0xFF0F172A) : Colors.white;
    final subtleBorder = isDark ? Colors.white24 : Colors.grey.shade300;
    final topHeight = (MediaQuery.of(context).size.height * 0.36).clamp(240.0, 310.0);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarIconBrightness:
            isDark ? Brightness.light : Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: surfaceBg,
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Top Wave Header with Topographic Contour Lines
            SizedBox(
              height: topHeight,
              child: ClipPath(
                clipper: _WaveHeaderClipper(),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [headerStart, headerEnd],
                        ),
                      ),
                    ),
                    AnimatedBuilder(
                      animation: _waveCtrl,
                      builder: (context, _) => CustomPaint(
                        painter: _ContourPatternPainter(
                          lineColor: Colors.white.withValues(alpha: 0.18),
                          phase: _waveCtrl.value * math.pi * 2,
                        ),
                      ),
                    ),
                    SafeArea(
                      bottom: false,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(22, 12, 16, 32),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                SizedBox(
                                  width: 48,
                                  height: 48,
                                  child: Image.asset(
                                    'assets/images/logo_darussalam.png',
                                    fit: BoxFit.contain,
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Mode Gelap/Terang',
                                  onPressed: () {
                                    HapticFeedback.selectionClick();
                                    widget.themeController
                                        .toggleDark(!widget.themeController.isDark);
                                  },
                                  icon: Icon(
                                    widget.themeController.isDark
                                        ? Icons.light_mode_rounded
                                        : Icons.dark_mode_rounded,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 18),
                            const Text(
                              'Darussalam Mobile',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.3,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Portal Progres & Jadwal Pengajar',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.9),
                                fontSize: 13,
                              ),
                            ),
                            const Spacer(),
                            const SizedBox(height: 36),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Clean Editorial Sign-in Form with smooth entrance animation
            FadeTransition(
              opacity: _formFade,
              child: SlideTransition(
                position: _formSlide,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(26, 24, 26, 32),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Sign in',
                          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                                fontSize: 28,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.5,
                              ),
                        ),
                        const SizedBox(height: 6),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Container(
                            width: 58,
                            height: 3.5,
                            decoration: BoxDecoration(
                              color: cs.primary,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        ),
                        const SizedBox(height: 26),

                        if (_errorText != null) ...[
                          Container(
                            padding: const EdgeInsets.all(12),
                            margin: const EdgeInsets.only(bottom: 18),
                            decoration: BoxDecoration(
                              color: Colors.red.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.red.withValues(alpha: 0.25)),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.error_outline_rounded,
                                    color: Colors.redAccent, size: 18),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    _errorText!,
                                    style: const TextStyle(
                                      color: Colors.redAccent,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],

                        const Text(
                          'Username',
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                        ),
                        TextFormField(
                          controller: _userCtrl,
                          textInputAction: TextInputAction.next,
                          decoration: InputDecoration(
                            hintText: 'Masukkan username',
                            hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 14),
                            prefixIcon: Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.person_outline_rounded,
                                      size: 20, color: Colors.grey.shade500),
                                  const SizedBox(width: 8),
                                  Container(width: 1, height: 18, color: subtleBorder),
                                ],
                              ),
                            ),
                            prefixIconConstraints: const BoxConstraints(minWidth: 38),
                            enabledBorder: UnderlineInputBorder(
                              borderSide: BorderSide(color: subtleBorder),
                            ),
                            focusedBorder: UnderlineInputBorder(
                              borderSide: BorderSide(color: cs.primary, width: 1.8),
                            ),
                          ),
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? 'Username wajib diisi'
                              : null,
                        ),
                        const SizedBox(height: 20),

                        const Text(
                          'Password',
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                        ),
                        TextFormField(
                          controller: _passCtrl,
                          obscureText: _obscure,
                          onFieldSubmitted: (_) => _submit(),
                          decoration: InputDecoration(
                            hintText: 'Masukkan password Anda',
                            hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 14),
                            prefixIcon: Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.lock_outline_rounded,
                                      size: 20, color: Colors.grey.shade500),
                                  const SizedBox(width: 8),
                                  Container(width: 1, height: 18, color: subtleBorder),
                                ],
                              ),
                            ),
                            prefixIconConstraints: const BoxConstraints(minWidth: 38),
                            suffixIcon: IconButton(
                              onPressed: () => setState(() => _obscure = !_obscure),
                              icon: Icon(
                                _obscure
                                    ? Icons.visibility_off_outlined
                                    : Icons.visibility_outlined,
                                size: 20,
                                color: Colors.grey.shade500,
                              ),
                            ),
                            enabledBorder: UnderlineInputBorder(
                              borderSide: BorderSide(color: subtleBorder),
                            ),
                            focusedBorder: UnderlineInputBorder(
                              borderSide: BorderSide(color: cs.primary, width: 1.8),
                            ),
                          ),
                          validator: (v) => (v == null || v.isEmpty)
                              ? 'Password wajib diisi'
                              : null,
                        ),
                        const SizedBox(height: 30),

                        SizedBox(
                          height: 52,
                          child: FilledButton(
                            onPressed: _loading ? null : _submit,
                            style: FilledButton.styleFrom(
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: _loading
                                ? const SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.4,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Text(
                                    'Masuk',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 15.5,
                                    ),
                                  ),
                          ),
                        ),
                        const SizedBox(height: 22),
                        Center(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 5),
                            decoration: BoxDecoration(
                              color: cs.primary.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              'Versi 1.0.0-beta',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: cs.primary,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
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

class _WaveHeaderClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    path.lineTo(0, size.height * 0.84);
    path.cubicTo(
      size.width * 0.28,
      size.height * 0.66,
      size.width * 0.68,
      size.height * 1.06,
      size.width,
      size.height * 0.80,
    );
    path.lineTo(size.width, 0);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

class _ContourPatternPainter extends CustomPainter {
  final Color lineColor;
  final double phase;

  _ContourPatternPainter({required this.lineColor, this.phase = 0.0});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = lineColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    // Concentric organic contour loops with gentle breathing motion
    for (int i = 1; i <= 7; i++) {
      final r = i * 26.0;
      final path = Path();
      for (double a = 0; a <= math.pi * 2 + 0.1; a += 0.2) {
        final wobble = math.sin(a * 3 + i + phase) * 7.0 + math.cos(a * 2 - i) * 5.0;
        final x = size.width * 0.22 + (r + wobble) * math.cos(a) * 1.35;
        final y = size.height * 0.28 + (r + wobble) * math.sin(a) * 0.9;
        if (a == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      canvas.drawPath(path, paint);
    }

    for (int i = 1; i <= 6; i++) {
      final r = i * 24.0;
      final path = Path();
      for (double a = 0; a <= math.pi * 2 + 0.1; a += 0.2) {
        final wobble = math.cos(a * 3 - i - phase) * 6.0;
        final x = size.width * 0.82 + (r + wobble) * math.cos(a) * 1.25;
        final y = size.height * 0.65 + (r + wobble) * math.sin(a) * 0.85;
        if (a == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _ContourPatternPainter oldDelegate) =>
      oldDelegate.lineColor != lineColor || oldDelegate.phase != phase;
}
