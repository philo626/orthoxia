import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../core/services/confession_service.dart';
import '../../core/services/firebase_service.dart';
import '../../core/services/notification_service.dart';
import '../../core/services/patron_saint_service.dart';
import '../../core/services/security_guard_service.dart';
import '../../core/services/storage_service.dart';
import '../../core/theme/app_palette.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/brand_marks.dart';
import '../../core/widgets/coptic_cross.dart';
import '../../core/widgets/diocese_church_picker.dart';
import '../../core/widgets/prayer_reminders_configurator.dart';
import '../../core/widgets/saint_icon_avatar.dart';
import '../../core/widgets/sapphire_home_widgets.dart';
import '../../models/confession_models.dart';
import '../../providers/theme_provider.dart';
import '../confession/fathers_directory_view.dart';
import '../main_navigation_shell.dart';
import '../priest/priest_navigation_shell.dart';
import '../profile/privacy_policy_view.dart';
import 'password_reset_otp_sheet.dart';

class AuthView extends StatefulWidget {
  final String? initialRole;
  final bool initialIsLogin;

  const AuthView({
    super.key,
    this.initialRole,
    this.initialIsLogin = true,
  });

  @override
  State<AuthView> createState() => _AuthViewState();
}

class _AuthViewState extends State<AuthView> with TickerProviderStateMixin {
  final StorageService _storage = StorageService();
  final FirebaseService _firebase = FirebaseService();
  final ConfessionService _confession = ConfessionService();

  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final ScrollController _authScrollCtrl = ScrollController();

  late String _selectedSaintId;
  String _selectedRole = 'member'; // 'member' = فرد من الشعب | 'priest' = أب كاهن
  String _priestTitlePrefix = 'القس';
  String _selectedDiocese = CopticDiocesesCatalog.dioceses.first;
  String _selectedChurch = CopticDiocesesCatalog.churchesFor(CopticDiocesesCatalog.dioceses.first).first;

  int _step = 0; // 0 = Cinematic Christ Welcome & Sign-In, 1 = Role-Aware Setup
  bool _isLogin = true;
  bool _obscure = true;
  bool _busy = false;
  bool _pendingGuest = false;
  bool _confirmedOrdainedPriest = false;
  String? _pendingEmail;
  String? _errorMsg;
  String? _lastErrorCode;
  int _christSceneIndex = 0;
  Timer? _sceneTimer;

  static const List<Map<String, String>> _christScenes = [
    {
      'image': 'assets/images/christ_pantocrator.jpg',
      'verse': '«أَنَا هُوَ نُورُ الْعَالَمِ»  •  يو ٨: ١٢',
      'caption': 'السيد المسيح ضابط الكل — بيت صلاة في قلب يومك',
    },
    {
      'image': 'assets/images/christ_good_shepherd.jpg',
      'verse': '«أَنَا هُوَ الرَّاعِي الصَّالِحُ»  •  يو ١٠: ١١',
      'caption': 'القداس والأجبية والتشجيع اليومي خطوة بخطوة معاك',
    },
    {
      'image': 'assets/images/christ_calming_storm.jpg',
      'verse': '«سَلاَماً أَتْرُكُ لَكُمْ»  •  يو ١٤: ٢٧',
      'caption': 'كلمة حية تريح النفس وسط الزحام والعواصف',
    },
    {
      'image': 'assets/images/christ_resurrection.jpg',
      'verse': '«هَأَنَا مَعَكُمْ كُلَّ الأَيَّامِ»  •  مت ٢٨: ٢٠',
      'caption': 'نور القيامة وتاريخ كنيستك الحيّ ٣٦٠°',
    },
    {
      'image': 'assets/images/christ_ascension.jpg',
      'verse': '«دَعَوْتُكَ بِاسْمِكَ. أَنْتَ لِي»  •  إش ٤٣: ١',
      'caption': 'تذكيرات صلاة باسمك ونوتة روحية مشفّرة',
    },
  ];

  late final AnimationController _ambientCtrl;
  late final AnimationController _entryCtrl;

  @override
  void initState() {
    super.initState();
    _selectedSaintId = _storage.getPatronSaintId();
    _selectedRole = widget.initialRole ?? _storage.getUserRole();
    _isLogin = widget.initialIsLogin;
    _priestTitlePrefix = _storage.getPriestTitlePrefix();
    final savedDiocese = _storage.getPriestDiocese();
    if (CopticDiocesesCatalog.dioceses.contains(savedDiocese)) {
      _selectedDiocese = savedDiocese;
    }
    final savedChurch = _storage.getPriestChurch();
    _selectedChurch = savedChurch.isNotEmpty
        ? savedChurch
        : CopticDiocesesCatalog.churchesFor(_selectedDiocese).first;
    if (_storage.hasCustomUserName()) {
      _nameCtrl.text = _storage.getUserName();
    }

    _ambientCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    )..repeat();

    _entryCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 850),
    )..forward();

    _sceneTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (mounted && _step == 0) {
        setState(() {
          _christSceneIndex = (_christSceneIndex + 1) % _christScenes.length;
        });
      }
    });
  }

  @override
  void dispose() {
    _sceneTimer?.cancel();
    _ambientCtrl.dispose();
    _entryCtrl.dispose();
    _authScrollCtrl.dispose();
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  void _proceedToPersonalization({
    required bool guest,
    String? resolvedName,
    String? email,
  }) {
    if (resolvedName != null && resolvedName.trim().isNotEmpty) {
      _nameCtrl.text = resolvedName.trim();
    }
    _pendingGuest = guest;
    _pendingEmail = email;

    // Returning user logging back in with saved profile enters their role-specific app immediately!
    if (_storage.isOnboardingCompleted() &&
        !guest &&
        _nameCtrl.text.trim().isNotEmpty &&
        (_selectedRole == 'member' || _storage.getPriestChurch().isNotEmpty)) {
      _finalizeAndEnter();
      return;
    }

    setState(() {
      _busy = false;
      _errorMsg = null;
      _step = 1;
    });
  }

  Future<void> _finalizeAndEnter() async {
    setState(() => _busy = true);
    final rawName = SecurityGuardService.sanitizeText(
      _nameCtrl.text,
      maxLength: 60,
      allowNewlines: false,
    );
    final isPriest = _selectedRole == 'priest';
    final finalName = rawName.isNotEmpty
        ? rawName
        : (isPriest ? 'أبونا الحبيب' : 'صديق أرثوذكسيا');

    await _storage.setUserName(finalName);
    await _storage.setUserRole(_selectedRole);
    if (_pendingEmail != null && _pendingEmail!.trim().isNotEmpty) {
      await _storage.setUserEmail(_pendingEmail!.trim());
    }
    await _storage.setPatronSaintId(_selectedSaintId);
    await _storage.setGuestMode(_pendingGuest);
    await _storage.setOnboardingCompleted(true);
    await _storage.setAuthV2Completed(true);
    await _storage.setWalkthroughCompleted(true);
    unawaited(NotificationService().syncScheduledNotifications());

    if (isPriest) {
      await _storage.setPriestTitlePrefix(_priestTitlePrefix);
      await _storage.setPriestDiocese(_selectedDiocese);
      final churchClean = _selectedChurch.trim();
      if (churchClean.isNotEmpty) {
        await _storage.setPriestChurch(churchClean);
      }
      await _confession.ensureLocalPrivateCode();

      // If signed in and church selected, sync initial Priest Profile + Private Code immediately
      if (!_pendingGuest) {
        await _firebase.syncPublicProfile(
          displayName: finalName,
          patronSaintId: _selectedSaintId,
          role: 'priest',
        );
        if (churchClean.length >= 2 && finalName.length >= 2) {
          await _confession.submitOrUpdatePriestVerification(
            titlePrefix: _priestTitlePrefix,
            displayName: finalName,
            diocese: _selectedDiocese,
            church: churchClean,
          );
        }
      }
    } else if (!_pendingGuest) {
      await _firebase.syncPublicProfile(
        displayName: finalName,
        patronSaintId: _selectedSaintId,
        role: 'member',
      );
    }

    if (!mounted) return;
    // DIRECTLY launch the dedicated Priest App Shell OR the Congregation App Shell!
    final Widget destination = isPriest
        ? const PriestNavigationShell()
        : const MainNavigationShell();

    Navigator.of(context).pushAndRemoveUntil(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 500),
        pageBuilder: (_, _, _) => destination,
        transitionsBuilder: (_, a, _, child) => FadeTransition(
          opacity: CurvedAnimation(parent: a, curve: Curves.easeOutCubic),
          child: child,
        ),
      ),
      (_) => false,
    );
  }

  bool _ensurePriestGuardAccepted() {
    if (_selectedRole == 'priest' && !_confirmedOrdainedPriest) {
      setState(() {
        _errorMsg =
            'عشان متتلخبطش: من فضلك علّم علامة التأكيد إنك أب كاهن مرسوم، أو اختار «فرد من الشعب» لو حضرتك من الشعب.';
      });
      return false;
    }
    return true;
  }

  /// Prevents accidental role mix-up when signing into an existing account
  /// whose saved role in Firebase differs from the selected tile on login.
  Future<bool> _confirmRoleIfAccountMismatch() async {
    final savedRole = await _firebase.fetchSavedAccountRole();
    if (!mounted || savedRole == null || savedRole == _selectedRole) return true;

    final p = context.palette;
    final savedLabel = savedRole == 'priest' ? 'أب كاهن' : 'فرد من الشعب';
    final pickedLabel = _selectedRole == 'priest' ? 'أب كاهن' : 'فرد من الشعب';

    final decision = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: p.surface,
        title: Text(
          'تأكيد نوع الحساب',
          style: GoogleFonts.amiri(fontWeight: FontWeight.bold, fontSize: 22, color: p.ink),
        ),
        content: Text(
          'الحساب ده متسجل قبل كده على «$savedLabel»، وحضرتك اخترت «$pickedLabel» في شاشة الدخول.\nتحب تدخل بوضعه الأساسي عشان متتلخبطش؟',
          style: GoogleFonts.ibmPlexSansArabic(fontSize: 13, color: p.inkSecondary, height: 1.6),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, 'keep_picked'),
            child: Text(
              'لا، أدخل كـ $pickedLabel',
              style: GoogleFonts.ibmPlexSansArabic(color: p.inkMuted, fontSize: 12),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, 'use_saved'),
            child: Text(
              'أدخل كـ $savedLabel',
              style: GoogleFonts.ibmPlexSansArabic(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );

    if (!mounted) return false;
    if (decision == 'use_saved') {
      setState(() => _selectedRole = savedRole);
    }
    return true;
  }

  Future<void> _submitEmailAuth() async {
    HapticFeedback.lightImpact();
    FocusScope.of(context).unfocus();
    if (!_ensurePriestGuardAccepted()) return;

    final name = _nameCtrl.text.trim();
    final email = FirebaseService.normalizeEmail(_emailCtrl.text);
    final pass = _passCtrl.text;

    if (!_isLogin && name.isEmpty) {
      setState(() {
        _errorMsg = 'من فضلك اكتب اسمك الأول.';
        _lastErrorCode = null;
      });
      return;
    }
    if (email.isEmpty || !email.contains('@') || !email.contains('.')) {
      setState(() {
        _errorMsg = 'من فضلك اكتب الإيميل بتاعك صح (مثال: name@gmail.com).';
        _lastErrorCode = 'invalid-email';
      });
      return;
    }
    if (!_isLogin) {
      final passErr = SecurityGuardService.validateNewPassword(pass);
      if (passErr != null) {
        setState(() {
          _errorMsg = passErr;
          _lastErrorCode = 'weak-password';
        });
        return;
      }
    } else if (pass.isEmpty) {
      setState(() {
        _errorMsg = 'من فضلك اكتب كلمة المرور.';
        _lastErrorCode = null;
      });
      return;
    }

    setState(() {
      _busy = true;
      _errorMsg = null;
      _lastErrorCode = null;
    });

    final res = await _firebase.signInOrRegisterWithEmail(
      email: email,
      password: pass,
      displayName: name,
      isLogin: _isLogin,
    );

    if (!mounted) return;
    if (!res.success) {
      setState(() {
        _busy = false;
        _errorMsg = res.message;
        _lastErrorCode = res.errorCode;
      });
      return;
    }

    if (_isLogin) {
      await _confirmRoleIfAccountMismatch();
      if (!mounted) return;
    }

    _proceedToPersonalization(
      guest: false,
      resolvedName: res.displayName ?? name,
      email: res.email ?? email,
    );
  }

  Future<void> _handleGoogleSignIn() async {
    HapticFeedback.lightImpact();
    FocusScope.of(context).unfocus();
    if (!_ensurePriestGuardAccepted()) return;
    setState(() {
      _busy = true;
      _errorMsg = null;
    });

    if (_firebase.isFirebaseReady) {
      final res = await _firebase.signInWithGoogle();
      if (!mounted) return;
      if (res.success) {
        await _confirmRoleIfAccountMismatch();
        if (!mounted) return;
        _proceedToPersonalization(
          guest: false,
          resolvedName: res.displayName ?? _nameCtrl.text.trim(),
          email: res.email,
        );
        return;
      }
      setState(() {
        _busy = false;
        _errorMsg = res.message;
      });
      return;
    }

    setState(() {
      _busy = false;
      _errorMsg = 'مش قادرين نوصل لـ Google دلوقتي. تقدر تدخل بالإيميل أو تكمل كزائر.';
    });
  }

  void _showForgotPasswordSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => PasswordResetOtpSheet(
        initialEmail: _emailCtrl.text,
        onPasswordResetSuccess: (email, newPass) {
          if (!mounted) return;
          setState(() {
            _emailCtrl.text = email;
            _passCtrl.text = newPass;
            _isLogin = true;
            _errorMsg = null;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              behavior: SnackBarBehavior.floating,
              content: Text(
                'تم تحديث كلمة المرور بنجاح ✓ تقدر تسجّل دخولك الآن.',
                style: GoogleFonts.ibmPlexSansArabic(fontSize: 12.5),
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final themeProv = context.watch<ThemeProvider>();
    final sky = SkyAtmosphere.forTime(DateTime.now());

    return Scaffold(
      backgroundColor: p.canvas,
      body: Stack(
        children: [
          // Full-Bleed Midnight Royal Sapphire Sanctuary Sky + Scroll Parallax Backdrop
          Positioned.fill(
            child: AnimatedBuilder(
              animation: Listenable.merge([_ambientCtrl, _authScrollCtrl]),
              builder: (_, _) {
                final scrollOffset = _authScrollCtrl.hasClients
                    ? _authScrollCtrl.offset
                    : 0.0;
                return Stack(
                  fit: StackFit.expand,
                  children: [
                    // Base ambient canvas gradient
                    Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          stops: const [0.0, 0.45, 1.0],
                          colors: p.isDark
                              ? (_selectedRole == 'priest'
                                  ? const [
                                      Color(0xFF1F315D),
                                      Color(0xFF111C38),
                                      Color(0xFF0A1020),
                                    ]
                                  : sky.skyGlowColorsDark)
                              : const [
                                  Color(0xFF16274D),
                                  Color(0xFF1B2E58),
                                  Color(0xFFF7F5F0),
                                ],
                        ),
                      ),
                    ),
                    // Top Royal Sanctuary Dome Glow shifting softly with scroll parallax
                    Positioned(
                      top: (-scrollOffset * 0.32).clamp(-140.0, 60.0),
                      left: 0,
                      right: 0,
                      height: _step == 0 ? 410 : 230,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 420),
                        decoration: BoxDecoration(
                          gradient: RadialGradient(
                            center: const Alignment(0, -0.35),
                            radius: 1.05,
                            colors: _selectedRole == 'priest'
                                ? [
                                    const Color(0xFF283D72)
                                        .withValues(alpha: 0.92),
                                    const Color(0xFF142142)
                                        .withValues(alpha: 0.72),
                                    Colors.transparent,
                                  ]
                                : [
                                    const Color(0xFF1F3568)
                                        .withValues(alpha: 0.88),
                                    const Color(0xFF111E3D)
                                        .withValues(alpha: 0.65),
                                    Colors.transparent,
                                  ],
                          ),
                        ),
                        child: CustomPaint(
                          painter: _GoldenIncenseMotesPainter(
                            progress: _ambientCtrl.value,
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),

          SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Column(
                  children: [
                    // Contemporary Translucent Frosted Top Bar
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 2),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          if (_step == 1)
                            IconButton(
                              onPressed: () {
                                HapticFeedback.selectionClick();
                                setState(() => _step = 0);
                              },
                              icon: const Icon(Icons.arrow_forward_rounded, color: Color(0xFFF7F3EB)),
                              tooltip: 'رجوع',
                            )
                          else
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(22),
                                border: Border.all(
                                  color: const Color(0xFFEAC774).withValues(alpha: 0.38),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const CopticCross(size: 13, color: Color(0xFFEAC774)),
                                  const SizedBox(width: 6),
                                  Text(
                                    'أرثوذكسيا',
                                    style: AppTypography.sacred(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: const Color(0xFFF9F4E8),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          TextButton.icon(
                            onPressed: () {
                              HapticFeedback.selectionClick();
                              themeProv.setThemeMode(
                                p.isDark ? AppThemeMode.lightParchment : AppThemeMode.darkGold,
                              );
                            },
                            style: TextButton.styleFrom(
                              foregroundColor: const Color(0xFFEAC774),
                              backgroundColor: Colors.white.withValues(alpha: 0.09),
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(22),
                                side: BorderSide(
                                  color: Colors.white.withValues(alpha: 0.14),
                                ),
                              ),
                            ),
                            icon: Icon(
                              p.isDark ? Icons.wb_sunny_outlined : Icons.dark_mode_outlined,
                              size: 16,
                            ),
                            label: Text(
                              p.isDark ? 'نهاري' : 'ليالي السماء',
                              style: AppTypography.ui(fontSize: 11.5, fontWeight: FontWeight.w600),
                            ),
                          ),
                        ],
                      ),
                    ),

                    Expanded(
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 380),
                        switchInCurve: Curves.easeOutCubic,
                        switchOutCurve: Curves.easeInCubic,
                        child: _step == 0
                            ? _buildCinematicAuthStep(p, sky)
                            : _buildRoleAwarePersonalizeStep(p),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCinematicAuthStep(AppPalette p, SkyAtmosphere sky) {
    return SingleChildScrollView(
      key: const ValueKey('auth_step_0'),
      controller: _authScrollCtrl,
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      padding: const EdgeInsets.fromLTRB(18, 2, 18, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 1. ANIMATED LORD JESUS CHRIST HERO MEDALLION WITH PARALLAX
          StaggeredReveal(
            controller: _entryCtrl,
            index: 0,
            totalItems: 4,
            child: AnimatedBuilder(
              animation: _authScrollCtrl,
              builder: (_, child) {
                final off = _authScrollCtrl.hasClients
                    ? _authScrollCtrl.offset
                    : 0.0;
                final parallaxY = (off * 0.22).clamp(-20.0, 34.0);
                return Transform.translate(
                  offset: Offset(0, parallaxY),
                  child: child,
                );
              },
              child: _buildAnimatedChristHero(sky),
            ),
          ),

          const SizedBox(height: 14),

          // 1B. COMPACT FROSTED SANCTUARY INTRO STRIP
          StaggeredReveal(
            controller: _entryCtrl,
            index: 1,
            totalItems: 4,
            child: _buildAppIntroCard(p),
          ),

          const SizedBox(height: 14),

          // 2. FROSTED ROYAL SAPPHIRE AUTH CARD (Matches Concept #2 Hero DNA!)
          StaggeredReveal(
            controller: _entryCtrl,
            index: 2,
            totalItems: 4,
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(28),
                border: Border.all(
                  color: _selectedRole == 'priest'
                      ? p.gold.withValues(alpha: 0.58)
                      : (p.isDark
                          ? const Color(0xFFEAC774).withValues(alpha: 0.28)
                          : p.border),
                  width: _selectedRole == 'priest' ? 1.4 : 1.05,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: p.isDark ? 0.50 : 0.14),
                    blurRadius: 28,
                    offset: const Offset(0, 12),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(27),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(18, 20, 18, 20),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: p.isDark
                            ? [
                                const Color(0xFF172442).withValues(alpha: 0.90),
                                const Color(0xFF101930).withValues(alpha: 0.95),
                              ]
                            : [
                                p.surface.withValues(alpha: 0.98),
                                p.surface,
                              ],
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'اختر نوع حسابك',
                          textAlign: TextAlign.center,
                          style: AppTypography.ui(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: p.inkSecondary,
                          ),
                        ),
                        const SizedBox(height: 10),

                  // Modern Visual Dual-Role Cards
                  Row(
                    children: [
                      Expanded(
                        child: _buildRoleTile(
                          p: p,
                          active: _selectedRole == 'member',
                          icon: Icons.menu_book_rounded,
                          title: 'فرد من الشعب',
                          subtitle: 'صلواتك • الكتاب • مواعيد أبونا',
                          onTap: () {
                            HapticFeedback.selectionClick();
                            setState(() {
                              _selectedRole = 'member';
                              _errorMsg = null;
                            });
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _buildRoleTile(
                          p: p,
                          active: _selectedRole == 'priest',
                          icon: Icons.church_rounded,
                          title: 'أب كاهن',
                          subtitle: 'المذبح • الاعترافات • الافتقاد',
                          isPriestCard: true,
                          onTap: () {
                            HapticFeedback.selectionClick();
                            setState(() {
                              _selectedRole = 'priest';
                              _errorMsg = null;
                            });
                          },
                        ),
                      ),
                    ],
                  ),

                  // Animated Dignified Welcome + Explicit Role Safeguard Checkbox for Priest Mode
                  AnimatedSize(
                    duration: const Duration(milliseconds: 260),
                    curve: Curves.easeOutCubic,
                    child: _selectedRole == 'priest'
                        ? Container(
                            margin: const EdgeInsets.only(top: 12),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: p.goldSoft,
                              borderRadius: BorderRadius.circular(15),
                              border: Border.all(color: p.goldBorder, width: 1.2),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Padding(
                                      padding: const EdgeInsets.only(top: 2),
                                      child: CopticCross(size: 18, color: p.gold),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'سلام ونعمة يا قدس أبونا',
                                            style: GoogleFonts.amiri(
                                              fontSize: 17.5,
                                              fontWeight: FontWeight.bold,
                                              color: p.ink,
                                            ),
                                          ),
                                          Text(
                                            'كل سنة وقدسك طيب! الواجهة دي معمولة مخصوص لخدمة قدسك: الخولاجي السري، مواعيد الاعتراف، أسماء المذبح، ودفتر الافتقاد.',
                                            style: GoogleFonts.ibmPlexSansArabic(
                                              fontSize: 11.5,
                                              color: p.inkSecondary,
                                              height: 1.5,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                InkWell(
                                  borderRadius: BorderRadius.circular(11),
                                  onTap: () {
                                    HapticFeedback.selectionClick();
                                    setState(() {
                                      _confirmedOrdainedPriest = !_confirmedOrdainedPriest;
                                      if (_confirmedOrdainedPriest) _errorMsg = null;
                                    });
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                                    decoration: BoxDecoration(
                                      color: p.surface,
                                      borderRadius: BorderRadius.circular(11),
                                      border: Border.all(
                                        color: _confirmedOrdainedPriest ? p.sage : p.goldBorder,
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(
                                          _confirmedOrdainedPriest
                                              ? Icons.check_box_rounded
                                              : Icons.check_box_outline_blank_rounded,
                                          size: 20,
                                          color: _confirmedOrdainedPriest ? p.sage : p.gold,
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            'أؤكد إني أب كاهن مرسوم في الكنيسة القبطية الأرثوذكسية',
                                            style: GoogleFonts.ibmPlexSansArabic(
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.bold,
                                              color: p.ink,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          )
                        : const SizedBox.shrink(),
                  ),

                  const SizedBox(height: 16),

                  // 1-Tap Google Sign-In
                  OutlinedButton(
                    onPressed: _busy ? null : _handleGoogleSignIn,
                    style: OutlinedButton.styleFrom(
                      backgroundColor: p.isDark ? p.surfaceSubtle : Colors.white,
                      foregroundColor: p.ink,
                      side: BorderSide(color: p.border, width: 1.1),
                      minimumSize: const Size(double.infinity, 50),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const GoogleLogoMark(size: 20),
                        const SizedBox(width: 10),
                        Flexible(
                          child: Text(
                            _selectedRole == 'priest'
                                ? 'دخول قدسك بحساب Google'
                                : 'المتابعة بحساب Google',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.ibmPlexSansArabic(
                              fontSize: 13.5,
                              fontWeight: FontWeight.bold,
                              color: p.ink,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  Row(
                    children: [
                      Expanded(child: Divider(color: p.border)),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        child: Text(
                          'أو بالبريد الإلكتروني',
                          style: GoogleFonts.ibmPlexSansArabic(fontSize: 11.5, color: p.inkMuted),
                        ),
                      ),
                      Expanded(child: Divider(color: p.border)),
                    ],
                  ),

                  const SizedBox(height: 14),

                  // Login / Create Account Segmented Switch
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: p.surfaceSubtle,
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: _segmentedTab(
                            p: p,
                            label: 'تسجيل الدخول',
                            active: _isLogin,
                            onTap: () => setState(() {
                              _isLogin = true;
                              _errorMsg = null;
                            }),
                          ),
                        ),
                        Expanded(
                          child: _segmentedTab(
                            p: p,
                            label: 'حساب جديد',
                            active: !_isLogin,
                            onTap: () => setState(() {
                              _isLogin = false;
                              _errorMsg = null;
                            }),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 14),

                  if (_errorMsg != null)
                    Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: p.danger.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: p.danger.withValues(alpha: 0.32)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                padding: const EdgeInsets.only(top: 2),
                                child: Icon(Icons.info_outline_rounded, size: 17, color: p.danger),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  _errorMsg!,
                                  style: GoogleFonts.ibmPlexSansArabic(
                                    fontSize: 12.2,
                                    color: p.danger,
                                    height: 1.5,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (_isLogin &&
                              (_lastErrorCode == 'invalid-credential' ||
                                  _lastErrorCode == 'invalid_login_credentials' ||
                                  _lastErrorCode == 'user-not-found' ||
                                  _lastErrorCode == 'wrong-password')) ...[
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              children: [
                                ActionChip(
                                  visualDensity: VisualDensity.compact,
                                  backgroundColor: p.surface,
                                  side: BorderSide(color: p.goldBorder),
                                  label: Text(
                                    'إنشاء حساب جديد',
                                    style: GoogleFonts.ibmPlexSansArabic(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.bold,
                                      color: p.ink,
                                    ),
                                  ),
                                  onPressed: () => setState(() {
                                    _isLogin = false;
                                    _errorMsg = null;
                                    _lastErrorCode = null;
                                  }),
                                ),
                                ActionChip(
                                  visualDensity: VisualDensity.compact,
                                  backgroundColor: p.surface,
                                  side: BorderSide(color: p.border),
                                  label: Text(
                                    'نسيت كلمة المرور؟',
                                    style: GoogleFonts.ibmPlexSansArabic(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                      color: p.accent,
                                    ),
                                  ),
                                  onPressed: _showForgotPasswordSheet,
                                ),
                              ],
                            ),
                          ] else if (!_isLogin && _lastErrorCode == 'email-already-in-use') ...[
                            const SizedBox(height: 8),
                            Align(
                              alignment: Alignment.centerRight,
                              child: ActionChip(
                                visualDensity: VisualDensity.compact,
                                backgroundColor: p.surface,
                                side: BorderSide(color: p.goldBorder),
                                label: Text(
                                  'تسجيل الدخول بهذا الإيميل',
                                  style: GoogleFonts.ibmPlexSansArabic(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.bold,
                                    color: p.ink,
                                  ),
                                ),
                                onPressed: () => setState(() {
                                  _isLogin = true;
                                  _errorMsg = null;
                                  _lastErrorCode = null;
                                }),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),

                  if (!_isLogin) ...[
                    TextField(
                      controller: _nameCtrl,
                      textInputAction: TextInputAction.next,
                      style: GoogleFonts.ibmPlexSansArabic(color: p.ink, fontSize: 14),
                      decoration: InputDecoration(
                        hintText: _selectedRole == 'priest'
                            ? 'اسم قدسك الكامل (مثال: بولس جرجس)'
                            : 'الاسم الكامل',
                        prefixIcon: const Icon(Icons.person_outline_rounded, size: 20),
                      ),
                    ),
                    const SizedBox(height: 11),
                  ],

                  Directionality(
                    textDirection: TextDirection.ltr,
                    child: TextField(
                      controller: _emailCtrl,
                      keyboardType: TextInputType.emailAddress,
                      autocorrect: false,
                      enableSuggestions: false,
                      textInputAction: TextInputAction.next,
                      style: GoogleFonts.ibmPlexSansArabic(color: p.ink, fontSize: 14),
                      decoration: const InputDecoration(
                        hintText: 'name@gmail.com',
                        prefixIcon: Icon(Icons.mail_outline_rounded, size: 20),
                      ),
                    ),
                  ),

                  const SizedBox(height: 11),

                  TextField(
                    controller: _passCtrl,
                    obscureText: _obscure,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _submitEmailAuth(),
                    style: GoogleFonts.ibmPlexSansArabic(color: p.ink, fontSize: 14),
                    decoration: InputDecoration(
                      hintText: _isLogin ? 'كلمة المرور' : 'كلمة المرور (٨ أحرف بحروف وأرقام)',
                      prefixIcon: const Icon(Icons.lock_outline_rounded, size: 20),
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                          color: p.inkMuted,
                          size: 20,
                        ),
                        onPressed: () => setState(() => _obscure = !_obscure),
                      ),
                    ),
                  ),

                  if (_isLogin)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton(
                        onPressed: _busy ? null : _showForgotPasswordSheet,
                        style: TextButton.styleFrom(
                          foregroundColor: p.accent,
                          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: Text(
                          'نسيت كلمة المرور؟',
                          style: GoogleFonts.ibmPlexSansArabic(fontSize: 12, fontWeight: FontWeight.w600),
                        ),
                      ),
                    )
                  else
                    const SizedBox(height: 12),

                  const SizedBox(height: 8),

                  Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(28),
                      gradient: const LinearGradient(
                        begin: Alignment.centerRight,
                        end: Alignment.centerLeft,
                        colors: [
                          Color(0xFFF1D489),
                          Color(0xFFE3BC63),
                          Color(0xFFD6A84C),
                        ],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFFEAC774).withValues(alpha: 0.30),
                          blurRadius: 16,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: ElevatedButton(
                      onPressed: _busy ? null : _submitEmailAuth,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        shadowColor: Colors.transparent,
                        foregroundColor: const Color(0xFF0A1224),
                        minimumSize: const Size(double.infinity, 52),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(28),
                        ),
                      ),
                      child: _busy
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.2,
                                color: Color(0xFF0A1224),
                              ),
                            )
                          : Text(
                              _isLogin
                                  ? (_selectedRole == 'priest'
                                      ? 'دخول بوابة الأب الكاهن'
                                      : 'تسجيل الدخول')
                                  : (_selectedRole == 'priest'
                                      ? 'إنشاء حساب أب كاهن'
                                      : 'إنشاء الحساب'),
                              style: AppTypography.ui(
                                fontWeight: FontWeight.w700,
                                fontSize: 15,
                                color: const Color(0xFF0A1224),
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
          ),

          const SizedBox(height: 14),

          // Secondary Guest / Preview Entry (guards priest mode too so no accidental mix-up!)
          StaggeredReveal(
            controller: _entryCtrl,
            index: 3,
            totalItems: 4,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                OutlinedButton.icon(
                  onPressed: _busy
                      ? null
                      : () {
                          HapticFeedback.lightImpact();
                          if (!_ensurePriestGuardAccepted()) return;
                          _proceedToPersonalization(guest: true);
                        },
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 48),
                    backgroundColor: p.isDark
                        ? const Color(0xFF131E36).withValues(alpha: 0.85)
                        : p.surface,
                    side: BorderSide(color: p.border),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                  ),
                  icon: Icon(
                    Icons.arrow_back_rounded,
                    size: 17,
                    color: p.gold,
                  ),
                  label: Text(
                    _selectedRole == 'priest'
                        ? 'معاينة بوابة قدس أبونا كزائر'
                        : 'كمّل كزائر من غير تسجيل',
                    style: AppTypography.ui(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: p.ink,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Center(
                  child: GestureDetector(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const PrivacyPolicyView(),
                        ),
                      );
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: 6,
                        horizontal: 12,
                      ),
                      child: Text(
                        'بياناتك ومذكراتك محفوظة بخصوصية تامة • سياسة الخصوصية',
                        textAlign: TextAlign.center,
                        style: AppTypography.ui(
                          fontSize: 11.5,
                          color: p.inkMuted,
                          decoration: TextDecoration.underline,
                          decorationColor: p.inkMuted.withValues(alpha: 0.5),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Luminous Animated Lord Jesus Christ Hero with Multi-Scene Motion,
  /// Ken Burns Glide, Rotating Sacred Halo Rays, and Divine Light Sweep.
  Widget _buildAnimatedChristHero(SkyAtmosphere sky) {
    final scene = _christScenes[_christSceneIndex];
    return AnimatedBuilder(
      animation: _ambientCtrl,
      builder: (_, _) {
        final t = _ambientCtrl.value;
        final wave = math.sin(t * 2 * math.pi);
        final sway = math.cos(t * 2 * math.pi);
        final pulse = 0.5 + 0.5 * math.sin(t * 4 * math.pi);
        final floatY = wave * 6.5;
        final panX = sway * 5.5;
        final imgScale = 1.05 + 0.065 * (0.5 + 0.5 * math.sin(t * 2 * math.pi));

        return Column(
          children: [
            GestureDetector(
              onTap: () {
                HapticFeedback.selectionClick();
                setState(() {
                  _christSceneIndex = (_christSceneIndex + 1) % _christScenes.length;
                });
              },
              child: SizedBox(
                height: 204,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    // Soft pulsing golden aura
                    Container(
                      width: 192 + pulse * 24,
                      height: 192 + pulse * 24,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            const Color(0xFFF0C665).withValues(alpha: 0.42 + pulse * 0.16),
                            const Color(0xFFB38634).withValues(alpha: 0.12),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),

                    // Slowly turning sacred Byzantine/Coptic halo rays
                    Transform.rotate(
                      angle: t * 2 * math.pi,
                      child: CustomPaint(
                        size: const Size(202, 202),
                        painter: _SacredChristHaloPainter(),
                      ),
                    ),

                    // Floating Arched Sanctuary Medallion with Living Christ Motion
                    Transform.translate(
                      offset: Offset(0, floatY),
                      child: Container(
                        width: 152,
                        height: 168,
                        padding: const EdgeInsets.all(3.5),
                        decoration: BoxDecoration(
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(78),
                            bottom: Radius.circular(28),
                          ),
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              Color(0xFFF9E0A4),
                              Color(0xFFD6A84E),
                              Color(0xFF704D18),
                            ],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFFF0C665).withValues(alpha: 0.36 + pulse * 0.1),
                              blurRadius: 26,
                              spreadRadius: 1,
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(75),
                            bottom: Radius.circular(25),
                          ),
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              AnimatedSwitcher(
                                duration: const Duration(milliseconds: 900),
                                switchInCurve: Curves.easeInOut,
                                switchOutCurve: Curves.easeInOut,
                                child: Transform.translate(
                                  key: ValueKey(scene['image']),
                                  offset: Offset(panX, -floatY * 0.35),
                                  child: Transform.scale(
                                    scale: imgScale,
                                    child: Image.asset(
                                      scene['image']!,
                                      fit: BoxFit.cover,
                                      alignment: Alignment.topCenter,
                                      width: double.infinity,
                                      height: double.infinity,
                                    ),
                                  ),
                                ),
                              ),
                              // Gentle heavenly light sweep gliding over the icon
                              IgnorePointer(
                                child: CustomPaint(
                                  painter: _DivineLightSweepPainter(progress: t),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 6),
            // Scene progress dots
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(_christScenes.length, (idx) {
                final active = idx == _christSceneIndex;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 260),
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  width: active ? 20 : 6,
                  height: 5,
                  decoration: BoxDecoration(
                    color: active
                        ? const Color(0xFFF0C665)
                        : const Color(0xFFF0C665).withValues(alpha: 0.28),
                    borderRadius: BorderRadius.circular(10),
                  ),
                );
              }),
            ),
            const SizedBox(height: 6),
            Text(
              sky.greeting,
              style: AppTypography.ui(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: const Color(0xFFEAC774),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              'أرثوذكسيا',
              style: AppTypography.sacred(
                fontSize: 34,
                fontWeight: FontWeight.bold,
                color: const Color(0xFFFAF6EE),
                height: 1.05,
              ),
            ),
            const SizedBox(height: 5),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 500),
              child: Container(
                key: ValueKey(scene['verse']),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFF0C665).withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: const Color(0xFFF0C665).withValues(alpha: 0.35),
                  ),
                ),
                child: Text(
                  scene['verse']!,
                  style: GoogleFonts.amiri(
                    fontSize: 15,
                    color: const Color(0xFFF5DEAE),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  /// Clear, concise Egyptian Arabic introduction to Orthodoxia right on the welcome screen
  Widget _buildAppIntroCard(AppPalette p) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 13, 16, 13),
      decoration: BoxDecoration(
        color: p.surface.withValues(alpha: p.isDark ? 0.92 : 0.98),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: p.goldBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: p.goldSoft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Center(child: CopticCross(size: 16, color: p.gold)),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  'رفيقك الروحي اليومي — شغّال بدون نت ومجاني بالكامل',
                  style: GoogleFonts.ibmPlexSansArabic(
                    fontSize: 12.5,
                    fontWeight: FontWeight.bold,
                    color: p.ink,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'أرثوذكسيا بيجمعلك كل اللي تحتاجه في حياتك الروحية في مكان واحد هادي وبسيط:',
            style: GoogleFonts.ibmPlexSansArabic(fontSize: 11.5, color: p.inkSecondary, height: 1.5),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              _introPill(p, Icons.auto_stories_rounded, 'الأجبية والقداسات والبصخة الكاملة'),
              _introPill(p, Icons.menu_book_rounded, 'الكتاب المقدس والتفسير والألحان'),
              _introPill(p, Icons.lock_outline_rounded, 'نوتتك الروحية ومواعيد أبونا بسرية'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _introPill(AppPalette p, IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: p.surfaceSubtle,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: p.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13.5, color: p.gold),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.ibmPlexSansArabic(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: p.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRoleTile({
    required AppPalette p,
    required bool active,
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    bool isPriestCard = false,
  }) {
    final activeBorder = isPriestCard ? p.gold : p.accent;
    final activeFill = isPriestCard ? p.goldSoft : p.accent.withValues(alpha: p.isDark ? 0.18 : 0.08);

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
        decoration: BoxDecoration(
          color: active ? activeFill : p.surfaceSubtle,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: active ? activeBorder : p.border,
            width: active ? 1.6 : 1,
          ),
        ),
        child: Column(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: active
                    ? activeBorder.withValues(alpha: 0.18)
                    : p.surface,
              ),
              child: Icon(
                icon,
                size: 20,
                color: active ? activeBorder : p.inkMuted,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.ibmPlexSansArabic(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: active ? p.ink : p.inkSecondary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: GoogleFonts.ibmPlexSansArabic(
                fontSize: 10,
                color: p.inkMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRoleAwarePersonalizeStep(AppPalette p) {
    final isPriest = _selectedRole == 'priest';
    final featuredSaints = PatronSaintService.saints.take(14).toList();

    return SingleChildScrollView(
      key: const ValueKey('auth_step_1'),
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: isPriest ? p.goldBorder : p.border),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: p.isDark ? 0.35 : 0.1),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                CopticCross(size: 22, color: isPriest ? p.gold : p.accent),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    isPriest ? 'تجهيز بوابة قدس أبونا' : 'نوّرت أرثوذكسيا',
                    style: GoogleFonts.amiri(
                      fontSize: 27,
                      fontWeight: FontWeight.bold,
                      color: p.ink,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              isPriest
                  ? 'اختيارات بسيطة عشان نجهز واجهة قدسك ونطلّع كود أولاد اعترافك علطول.'
                  : 'خطوة سريعة عشان نجهزلك التحية اليومية وأقوال شفيعك الشخصي.',
              style: GoogleFonts.ibmPlexSansArabic(fontSize: 12.5, color: p.inkSecondary, height: 1.55),
            ),
            const SizedBox(height: 18),

            if (isPriest) ...[
              // Title Prefix: القس / القمص
              Row(
                children: ['القس', 'القمص'].map((prefix) {
                  final sel = _priestTitlePrefix == prefix;
                  return Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(left: prefix == 'القس' ? 8 : 0),
                      child: ChoiceChip(
                        showCheckmark: false,
                        selected: sel,
                        selectedColor: p.gold,
                        backgroundColor: p.surfaceSubtle,
                        label: Center(
                          child: Text(
                            prefix,
                            style: GoogleFonts.ibmPlexSansArabic(
                              fontWeight: FontWeight.bold,
                              color: sel ? const Color(0xFF19130A) : p.ink,
                            ),
                          ),
                        ),
                        onSelected: (_) => setState(() => _priestTitlePrefix = prefix),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _nameCtrl,
                style: GoogleFonts.ibmPlexSansArabic(color: p.ink, fontSize: 14),
                decoration: const InputDecoration(
                  hintText: 'اسم قدسك (مثال: بولس جرجس)',
                  prefixIcon: Icon(Icons.person_outline_rounded, size: 20),
                ),
              ),
              const SizedBox(height: 12),
              DioceseChurchSelector(
                selectedDiocese: _selectedDiocese,
                selectedChurch: _selectedChurch,
                onDioceseChanged: (d) => setState(() => _selectedDiocese = d),
                onChurchChanged: (c) => setState(() => _selectedChurch = c),
              ),
              const SizedBox(height: 18),
            ] else ...[
              Text(
                'كيف نحب أن نناديك؟',
                style: GoogleFonts.ibmPlexSansArabic(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: p.ink,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _nameCtrl,
                onChanged: (_) => setState(() {}),
                style: GoogleFonts.ibmPlexSansArabic(color: p.ink, fontSize: 14.5),
                decoration: const InputDecoration(
                  hintText: 'مثال: كيرلس، مريم، مينا...',
                  prefixIcon: Icon(Icons.person_outline_rounded, size: 20),
                ),
              ),
              const SizedBox(height: 18),
              // Personalized Opt-In Prayer Schedule Right During Setup!
              Row(
                children: [
                  Icon(Icons.notifications_active_rounded, size: 18, color: p.accent),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'مواعيد تنبيه الصلاة باسمك (اختياري)',
                      style: GoogleFonts.ibmPlexSansArabic(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: p.ink,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              PrayerRemindersConfigurator(
                previewUserName: _nameCtrl.text,
                compact: true,
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'اختر شفيعك الشخصي',
                      style: GoogleFonts.ibmPlexSansArabic(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: p.ink,
                      ),
                    ),
                  ),
                  Text(
                    'يمكن تغييره لاحقاً',
                    style: GoogleFonts.ibmPlexSansArabic(fontSize: 11, color: p.inkMuted),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 138,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: featuredSaints.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 10),
                  itemBuilder: (context, idx) {
                    final s = featuredSaints[idx];
                    final selected = s.id == _selectedSaintId;
                    return GestureDetector(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setState(() => _selectedSaintId = s.id);
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        width: 102,
                        padding: const EdgeInsets.fromLTRB(8, 10, 8, 8),
                        decoration: BoxDecoration(
                          color: selected ? p.goldSoft : p.surfaceSubtle,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: selected ? p.accent : p.border,
                            width: selected ? 1.6 : 1,
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Stack(
                              clipBehavior: Clip.none,
                              children: [
                                SaintIconAvatar(
                                  imageUrl: PatronSaintService.getImageUrlForSaint(s),
                                  size: 58,
                                  shape: SaintAvatarShape.arch,
                                  showBorder: true,
                                ),
                                if (selected)
                                  Positioned(
                                    top: -4,
                                    left: -4,
                                    child: Container(
                                      width: 20,
                                      height: 20,
                                      decoration: BoxDecoration(
                                        color: p.accent,
                                        shape: BoxShape.circle,
                                      ),
                                      child: Icon(Icons.check_rounded, size: 13, color: p.onAccent),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              s.shortName,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: GoogleFonts.ibmPlexSansArabic(
                                fontSize: 11,
                                fontWeight: selected ? FontWeight.bold : FontWeight.w600,
                                color: selected ? p.accent : p.ink,
                                height: 1.25,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 18),
              InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () async {
                  HapticFeedback.selectionClick();
                  await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const FathersDirectoryView(isFirstTimeFlow: true),
                    ),
                  );
                  if (mounted) setState(() {});
                },
                child: Container(
                  padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(
                    color: p.goldSoft,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: p.goldBorder),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.qr_code_rounded, color: p.accent, size: 22),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _storage.getConfessionFatherName().isNotEmpty
                                  ? 'أب اعترافي: ${_storage.getConfessionFatherName()}'
                                  : 'ربط بأب اعترافك (بكود أبونا أو الدليل)',
                              style: GoogleFonts.ibmPlexSansArabic(
                                fontSize: 12.5,
                                fontWeight: FontWeight.bold,
                                color: p.ink,
                              ),
                            ),
                            Text(
                              _storage.getConfessionFatherChurch().isNotEmpty
                                  ? _storage.getConfessionFatherChurch()
                                  : 'اختياري — تقدر تربط بكود قدسه أو تختار بعدين',
                              style: GoogleFonts.ibmPlexSansArabic(fontSize: 11, color: p.inkSecondary),
                            ),
                          ],
                        ),
                      ),
                      Icon(Icons.chevron_left_rounded, color: p.accent),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),
            ],

            ElevatedButton(
              onPressed: _busy ? null : _finalizeAndEnter,
              style: ElevatedButton.styleFrom(
                backgroundColor: isPriest ? p.gold : p.accent,
                foregroundColor: isPriest ? const Color(0xFF19130A) : p.onAccent,
                minimumSize: const Size(double.infinity, 50),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
              ),
              child: _busy
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white),
                    )
                  : Text(
                      isPriest ? 'الدخول لبوابة الأب الكاهن' : 'البدء الآن',
                      style: GoogleFonts.ibmPlexSansArabic(fontWeight: FontWeight.bold, fontSize: 15),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _segmentedTab({
    required AppPalette p,
    required String label,
    required bool active,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 9),
        decoration: BoxDecoration(
          color: active ? p.surface : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          boxShadow: active && !p.isDark
              ? [
                  BoxShadow(
                    color: p.shadow,
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: GoogleFonts.ibmPlexSansArabic(
            fontSize: 12.5,
            fontWeight: active ? FontWeight.bold : FontWeight.w600,
            color: active ? p.ink : p.inkMuted,
          ),
        ),
      ),
    );
  }
}

class _SacredChristHaloPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final ringPaint = Paint()
      ..color = const Color(0xFFE6C275).withValues(alpha: 0.30)
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;

    canvas.drawCircle(c, size.width * 0.43, ringPaint);
    canvas.drawCircle(c, size.width * 0.48, ringPaint..color = const Color(0xFFE6C275).withValues(alpha: 0.14));

    final rayPaint = Paint()
      ..color = const Color(0xFFF3D591).withValues(alpha: 0.25)
      ..strokeWidth = 1.1;

    const rays = 24;
    for (int i = 0; i < rays; i++) {
      final a = (i * 2 * math.pi) / rays;
      final rIn = size.width * 0.42;
      final rOut = i % 3 == 0 ? size.width * 0.50 : size.width * 0.46;
      canvas.drawLine(
        Offset(c.dx + rIn * math.cos(a), c.dy + rIn * math.sin(a)),
        Offset(c.dx + rOut * math.cos(a), c.dy + rOut * math.sin(a)),
        rayPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _GoldenIncenseMotesPainter extends CustomPainter {
  final double progress;
  _GoldenIncenseMotesPainter({required this.progress});

  static const _seeds = [
    (0.12, 0.25, 2.2, 0.7),
    (0.24, 0.72, 1.6, 1.1),
    (0.36, 0.40, 2.6, 0.9),
    (0.48, 0.85, 1.8, 1.3),
    (0.62, 0.30, 2.4, 0.8),
    (0.75, 0.68, 1.9, 1.2),
    (0.86, 0.42, 2.2, 1.0),
    (0.18, 0.90, 1.5, 0.6),
    (0.55, 0.15, 2.0, 1.4),
    (0.91, 0.78, 1.7, 0.85),
    (0.08, 0.58, 2.1, 1.15),
    (0.70, 0.12, 1.5, 0.95),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..style = PaintingStyle.fill;
    for (final (sx, sy, radius, speed) in _seeds) {
      final yNorm = (sy - progress * speed) % 1.0;
      final y = (yNorm < 0 ? yNorm + 1.0 : yNorm) * size.height;
      final x = (sx + math.sin((progress * 2 * math.pi) + sy * 6) * 0.025) * size.width;
      final alpha = (math.sin(yNorm * math.pi).clamp(0.0, 1.0)) * 0.45;
      paint.color = const Color(0xFFF3D591).withValues(alpha: alpha);
      canvas.drawCircle(Offset(x, y), radius, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _GoldenIncenseMotesPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

class _DivineLightSweepPainter extends CustomPainter {
  final double progress;
  _DivineLightSweepPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final sweepPos = (progress * 1.6) - 0.3;
    final paint = Paint()
      ..shader = LinearGradient(
        begin: Alignment(sweepPos - 0.55, -1.0),
        end: Alignment(sweepPos + 0.55, 1.0),
        colors: [
          Colors.transparent,
          const Color(0xFFFBE6B3).withValues(alpha: 0.18),
          Colors.transparent,
        ],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, paint);
  }

  @override
  bool shouldRepaint(covariant _DivineLightSweepPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
