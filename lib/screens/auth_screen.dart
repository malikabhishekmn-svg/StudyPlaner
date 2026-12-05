import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';
import 'package:provider/provider.dart';
import '../constants/game_config.dart';
import '../constants/theme.dart';
import '../providers/app_provider.dart';
import '../utils/uni_selector_data.dart';
import '../utils/z_score_calculator.dart';
import '../widgets/al_profile_editor_modal.dart';
import '../widgets/avatar_view.dart';
import '../widgets/glass_card.dart';

class AuthScreen extends StatefulWidget {
  final String initialMode;
  final bool startAtAuthCard;

  const AuthScreen({
    super.key,
    this.initialMode = 'login',
    this.startAtAuthCard = false,
  });

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  late final PageController _pageCtrl;
  late int _currentPage;
  String? _activeForm; // null | 'login' | 'signup'

  final _loginEmailCtrl = TextEditingController();
  final _loginPwCtrl = TextEditingController();
  bool _showLoginPw = false;
  bool _rememberMe = true;

  final _signupNameCtrl = TextEditingController();
  final _signupEmailCtrl = TextEditingController();
  final _signupPwCtrl = TextEditingController();
  final _signupConfirmPwCtrl = TextEditingController();
  bool _showSignupPw = false;
  bool _showSignupConfirmPw = false;
  String _signupPhotoUri = '';
  String _signupBirthday = '';
  String _signupExamDate = '';
  String _signupStreamId = alStreams.first.id;
  List<String> _signupSubjectIds = List<String>.from(alStreams.first.defaultSubjects);
  String _signupDistrictId = sriLankaDistricts.first.id;

  bool _acceptedTerms = false;
  late final TapGestureRecognizer _termsTap;
  late final TapGestureRecognizer _privacyTap;

  String _authError = '';
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _currentPage = widget.startAtAuthCard ? 3 : 0;
    _activeForm = widget.startAtAuthCard ? widget.initialMode : null;
    _pageCtrl = PageController(initialPage: _currentPage);
    _termsTap = TapGestureRecognizer()
      ..onTap = () => _showLegalSheet(context, initialSection: 'terms');
    _privacyTap = TapGestureRecognizer()
      ..onTap = () => _showLegalSheet(context, initialSection: 'privacy');

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final email = await context.read<AppProvider>().getSavedEmail();
      if (email.isNotEmpty && mounted) {
        setState(() {
          _loginEmailCtrl.text = email;
          _rememberMe = true;
        });
      }
    });
  }

  @override
  void dispose() {
    _pageCtrl.dispose();
    _termsTap.dispose();
    _privacyTap.dispose();
    _loginEmailCtrl.dispose();
    _loginPwCtrl.dispose();
    _signupNameCtrl.dispose();
    _signupEmailCtrl.dispose();
    _signupPwCtrl.dispose();
    _signupConfirmPwCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickSignupPhoto() async {
    try {
      final picker = ImagePicker();
      final xfile = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 45,
      );
      if (xfile == null) return;
      final bytes = await xfile.readAsBytes();
      final dataUri = 'data:image/jpeg;base64,${base64Encode(bytes)}';
      if (dataUri.length > 900000) {
        if (mounted) {
          setState(() => _authError = 'Photo too large. Choose a smaller photo.');
        }
        return;
      }
      if (mounted) {
        setState(() {
          _signupPhotoUri = dataUri;
          _authError = '';
        });
      }
    } catch (e) {
      if (mounted) setState(() => _authError = 'Could not load photo: $e');
    }
  }

  Future<void> _handleGoogleAuth(AppProvider app) async {
    setState(() => _authError = '');
    if (!_acceptedTerms) {
      setState(() => _authError =
          'Please accept the Terms & Conditions and Privacy Policy to continue.');
      return;
    }
    setState(() => _submitting = true);
    try {
      await app.signInWithGoogle();
    } on FirebaseAuthException catch (err) {
      if (mounted) setState(() => _authError = err.message ?? err.code);
    } catch (err) {
      if (mounted) {
        setState(
          () => _authError = err.toString().replaceFirst('Exception: ', '').trim(),
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  void _goToPage(int page) {
    _pageCtrl.animateToPage(
      page,
      duration: const Duration(milliseconds: 340),
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _handleLogin(AppProvider app) async {
    setState(() => _authError = '');
    if (!_acceptedTerms) {
      setState(() => _authError =
          'Please accept the Terms & Conditions and Privacy Policy to continue.');
      return;
    }
    final email = _loginEmailCtrl.text.trim();
    if (email.isEmpty || !email.contains('@')) {
      setState(() => _authError = 'Please enter a valid email address.');
      return;
    }
    if (_loginPwCtrl.text.isEmpty) {
      setState(() => _authError = 'Please enter your password.');
      return;
    }
    setState(() => _submitting = true);
    try {
      await app.login(email, _loginPwCtrl.text, _rememberMe);
    } on FirebaseAuthException catch (err) {
      String msg = err.message ?? err.code;
      if (err.code == 'user-not-found') {
        msg = 'No account found with this email.';
      } else if (err.code == 'wrong-password' ||
          err.code == 'invalid-credential') {
        msg = 'Incorrect email or password.';
      } else if (err.code == 'invalid-email') {
        msg = 'Invalid email address.';
      }
      if (mounted) setState(() => _authError = msg);
    } catch (err) {
      if (mounted) setState(() => _authError = err.toString());
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _handleSignup(AppProvider app) async {
    setState(() => _authError = '');
    if (!_acceptedTerms) {
      setState(() => _authError =
          'Please accept the Terms & Conditions and Privacy Policy to continue.');
      return;
    }
    if (_signupNameCtrl.text.trim().isEmpty) {
      setState(() => _authError = 'Please enter your full name.');
      return;
    }
    final emailAddr = _signupEmailCtrl.text.trim();
    if (emailAddr.isEmpty || !emailAddr.contains('@')) {
      setState(() => _authError = 'Please enter a valid email address.');
      return;
    }
    if (_signupPwCtrl.text.length < 6) {
      setState(() => _authError = 'Password must be at least 6 characters.');
      return;
    }
    if (_signupPwCtrl.text != _signupConfirmPwCtrl.text) {
      setState(() => _authError = 'Passwords do not match.');
      return;
    }
    if (_signupBirthday.isEmpty) {
      setState(() => _authError = 'Please select your birthday.');
      return;
    }
    if (_signupExamDate.isEmpty) {
      setState(() => _authError = 'Please select your target A/L exam date.');
      return;
    }
    setState(() => _submitting = true);
    try {
      await app.signup(
        _signupNameCtrl.text,
        emailAddr,
        _signupPwCtrl.text,
        birthday: _signupBirthday,
        examDateValue: _signupExamDate,
        streamId: _signupStreamId,
        subjects: _signupSubjectIds,
        districtId: _signupDistrictId,
        avatarDataUri: _signupPhotoUri.isNotEmpty ? _signupPhotoUri : null,
      );
      _signupNameCtrl.clear();
      _signupEmailCtrl.clear();
      _signupPwCtrl.clear();
      _signupConfirmPwCtrl.clear();
      if (mounted) {
        _showVerifyModal(context, app, emailAddr);
      }
    } on FirebaseAuthException catch (err) {
      String msg = err.message ?? err.code;
      if (err.code == 'email-already-in-use') {
        msg = 'This email is already registered.';
      } else if (err.code == 'weak-password') {
        msg = 'Password too weak.';
      } else if (err.code == 'invalid-email') {
        msg = 'Invalid email.';
      }
      if (mounted) setState(() => _authError = msg);
    } catch (err) {
      if (mounted) setState(() => _authError = err.toString());
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  void _showForgotModal(BuildContext context, AppProvider app) {
    final ctrl = TextEditingController(text: _loginEmailCtrl.text);
    String errText = '';
    bool sending = false;

    showDialog<void>(
      context: context,
      barrierColor: const Color.fromRGBO(0, 0, 0, 0.72),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final colors = app.colors;
          return Dialog(
            backgroundColor: Colors.transparent,
            insetPadding: const EdgeInsets.all(18),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: colors.bgCard,
                  borderRadius: BorderRadius.circular(AppRadius.xl),
                  border: Border.all(color: colors.border),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Column(
                      children: [
                        Container(
                          width: 56,
                          height: 56,
                          margin: const EdgeInsets.only(bottom: 10),
                          decoration: BoxDecoration(
                            color: colors.blueBg,
                            shape: BoxShape.circle,
                            border: Border.all(color: colors.blueBorder),
                          ),
                          alignment: Alignment.center,
                          child: Icon(MdiIcons.lockReset,
                              size: 28, color: colors.blue),
                        ),
                        Text(
                          'Reset Password',
                          style: TextStyle(
                            color: colors.textPrimary,
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Enter your email to receive a reset link',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: colors.textMuted, fontSize: 13),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    if (errText.isNotEmpty)
                      Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: colors.redBg,
                          borderRadius: BorderRadius.circular(AppRadius.sm),
                          border: Border.all(color: colors.redBorder),
                        ),
                        child: Text(
                          errText,
                          style: TextStyle(color: colors.redSoft, fontSize: 13),
                        ),
                      ),
                    _AuthInput(
                      controller: ctrl,
                      icon: LucideIcons.mail,
                      hint: 'Your registered email',
                      keyboardType: TextInputType.emailAddress,
                      colors: colors,
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: colors.blueBg,
                        borderRadius: BorderRadius.circular(AppRadius.md),
                        border: Border.all(color: colors.blueBorder),
                      ),
                      child: Text(
                        "We'll send a password reset link to this email. Check your Inbox and Spam folder.",
                        style: TextStyle(
                          color: colors.blueSoft,
                          fontSize: 12,
                          height: 1.5,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => Navigator.of(ctx).pop(),
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size.fromHeight(48),
                              backgroundColor: colors.bgInput,
                              side: BorderSide(color: colors.border),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(AppRadius.md),
                              ),
                            ),
                            child: Text(
                              'Cancel',
                              style: TextStyle(
                                color: colors.textSecondary,
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: sending
                                ? null
                                : () async {
                                    final email = ctrl.text.trim();
                                    if (email.isEmpty || !email.contains('@')) {
                                      setModalState(() =>
                                          errText = 'Please enter a valid email');
                                      return;
                                    }
                                    setModalState(() {
                                      sending = true;
                                      errText = '';
                                    });
                                    try {
                                      await app.resetPassword(email);
                                      if (ctx.mounted) Navigator.of(ctx).pop();
                                      app.showConfirm(
                                        ConfirmOptions(
                                          title: 'Email Sent',
                                          message:
                                              'Password reset link sent to $email. Check your Inbox and Spam folder.',
                                          icon: 'email-check-outline',
                                          confirmText: 'OK',
                                          cancelText: '',
                                        ),
                                      );
                                    } on FirebaseAuthException catch (err) {
                                      String msg = err.message ?? err.code;
                                      if (err.code == 'user-not-found') {
                                        msg = 'No account found with this email.';
                                      } else if (err.code == 'invalid-email') {
                                        msg = 'Invalid email address.';
                                      }
                                      setModalState(() => errText = msg);
                                    } catch (err) {
                                      setModalState(
                                          () => errText = err.toString());
                                    } finally {
                                      setModalState(() => sending = false);
                                    }
                                  },
                            style: ElevatedButton.styleFrom(
                              minimumSize: const Size.fromHeight(48),
                              backgroundColor: colors.blue,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(AppRadius.md),
                              ),
                            ),
                            icon: const Icon(LucideIcons.send, size: 13),
                            label: Text(
                              sending ? 'Sending...' : 'Send Link',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  void _showVerifyModal(BuildContext context, AppProvider app, String email) {
    final colors = app.colors;
    showDialog<void>(
      context: context,
      barrierColor: const Color.fromRGBO(0, 0, 0, 0.72),
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(18),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: colors.bgCard,
              borderRadius: BorderRadius.circular(AppRadius.xl),
              border: Border.all(color: colors.border),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 56,
                  height: 56,
                  margin: const EdgeInsets.only(bottom: 10),
                  decoration: BoxDecoration(
                    color: colors.blueBg,
                    shape: BoxShape.circle,
                    border: Border.all(color: colors.blueBorder),
                  ),
                  alignment: Alignment.center,
                  child: Icon(MdiIcons.emailMarkAsUnread,
                      size: 28, color: colors.blue),
                ),
                Text(
                  'Verify Your Email',
                  style: TextStyle(
                    color: colors.textPrimary,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'We sent a verification link to',
                  style: TextStyle(color: colors.textMuted, fontSize: 13),
                ),
                const SizedBox(height: 4),
                Text(
                  email,
                  style: TextStyle(
                    color: colors.blue,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: colors.goldBg,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    border: Border.all(color: colors.goldBorder),
                  ),
                  child: Text(
                    'If you do not see the verification link in your Inbox, please check your Spam or Junk folder. The link expires in 1 hour.',
                    style: TextStyle(
                      color: colors.goldLight,
                      fontSize: 12,
                      height: 1.5,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.of(ctx).pop(),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(48),
                          backgroundColor: colors.bgInput,
                          side: BorderSide(color: colors.border),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppRadius.md),
                          ),
                        ),
                        child: Text(
                          'Close',
                          style: TextStyle(
                            color: colors.textSecondary,
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () async {
                          await app.resendVerification();
                          if (ctx.mounted) Navigator.of(ctx).pop();
                        },
                        style: ElevatedButton.styleFrom(
                          minimumSize: const Size.fromHeight(48),
                          backgroundColor: colors.blue,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppRadius.md),
                          ),
                        ),
                        icon: const Icon(LucideIcons.send, size: 13),
                        label: const Text(
                          'Resend',
                          style: TextStyle(
                              fontWeight: FontWeight.w700, fontSize: 14),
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
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    final colors = app.colors;

    return Scaffold(
      backgroundColor: colors.bg,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Column(
              children: [
                // TOP BAR WITH SKIP CONTROL
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 12, 18, 4),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFF3B6DF6), Color(0xFF482C93)],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(9),
                            ),
                            alignment: Alignment.center,
                            child: Icon(
                              MdiIcons.bookOpenPageVariant,
                              size: 17,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Study Planner',
                            style: TextStyle(
                              color: colors.textPrimary,
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                      if (_currentPage < 3)
                        TextButton(
                          onPressed: () => _goToPage(3),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'Skip',
                                style: TextStyle(
                                  color: colors.textMuted,
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(width: 4),
                              Icon(LucideIcons.chevronRight,
                                  size: 14, color: colors.textMuted),
                            ],
                          ),
                        )
                      else
                        const SizedBox(height: 36),
                    ],
                  ),
                ),

                // ONBOARDING + INTEGRATED AUTH CAROUSEL
                Expanded(
                  child: PageView(
                    controller: _pageCtrl,
                    onPageChanged: (idx) => setState(() => _currentPage = idx),
                    children: [
                      _buildOverviewCard(colors),
                      _buildUniAndALCard(colors),
                      _buildAboutCreditsCard(colors),
                      _buildIntegratedAuthCard(app, colors),
                    ],
                  ),
                ),

                // DOT INDICATORS & NEXT BUTTON
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: List.generate(4, (idx) {
                          final active = _currentPage == idx;
                          return GestureDetector(
                            onTap: () => _goToPage(idx),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 220),
                              margin: const EdgeInsets.only(right: 6),
                              width: active ? 24 : 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: active ? colors.blue : colors.border,
                                borderRadius:
                                    BorderRadius.circular(AppRadius.pill),
                              ),
                            ),
                          );
                        }),
                      ),
                      if (_currentPage < 3)
                        ElevatedButton.icon(
                          onPressed: () => _goToPage(_currentPage + 1),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: colors.blue,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 20, vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(AppRadius.md),
                            ),
                          ),
                          icon: const Text(
                            'Next',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          label: const Icon(LucideIcons.arrowRight, size: 15),
                        )
                      else
                        TextButton.icon(
                          onPressed: () => _goToPage(0),
                          icon: Icon(LucideIcons.rotateCcw,
                              size: 13, color: colors.textMuted),
                          label: Text(
                            'Tour',
                            style: TextStyle(
                              color: colors.textMuted,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildOverviewCard(AppColors colors) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 10),
      child: GlassCard(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 82,
                height: 82,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF3B6DF6), Color(0xFF482C93)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: colors.blue.withOpacity(0.28),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                alignment: Alignment.center,
                child: Icon(
                  MdiIcons.bookOpenPageVariant,
                  size: 40,
                  color: Colors.white,
                ),
              ),
            ),
            const SizedBox(height: 22),
            Text(
              'Smart Study Planning &\nHome Screen Widgets',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: colors.textPrimary,
                fontSize: 24,
                fontWeight: FontWeight.w800,
                height: 1.2,
                letterSpacing: -0.4,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Organize tasks with sub-tasks and reminders, earn points on every completed goal, and stay on track directly from your Android home screen.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: colors.textMuted,
                fontSize: 13.5,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 22),
            _OnboardingFeatureTile(
              icon: LucideIcons.checkSquare,
              iconColor: colors.blue,
              iconBg: colors.blueBg,
              title: 'Focused Task Manager',
              desc: 'Deadlines, custom classes, sub-tasks & offline sync.',
              colors: colors,
            ),
            const SizedBox(height: 10),
            _OnboardingFeatureTile(
              icon: LucideIcons.layoutGrid,
              iconColor: colors.purple,
              iconBg: colors.purpleBg,
              title: '3 Live Android Widgets',
              desc: 'Interactive Tasks, A/L Countdown & Monthly Calendar.',
              colors: colors,
            ),
            const SizedBox(height: 10),
            _OnboardingFeatureTile(
              icon: MdiIcons.sproutOutline,
              iconColor: colors.green,
              iconBg: colors.greenBg,
              title: 'Dynamic Study Tree',
              desc: 'Grow your tree from a tiny sprout to a blooming canopy.',
              colors: colors,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildUniAndALCard(AppColors colors) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 10),
      child: GlassCard(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 82,
                height: 82,
                decoration: BoxDecoration(
                  color: colors.blueBg,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: colors.blueBorder, width: 1.5),
                ),
                alignment: Alignment.center,
                child: Icon(
                  LucideIcons.graduationCap,
                  size: 38,
                  color: colors.blue,
                ),
              ),
            ),
            const SizedBox(height: 22),
            Text(
              'UniSelector & Sri Lankan\nA/L Progress Tracking',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: colors.textPrimary,
                fontSize: 24,
                fontWeight: FontWeight.w800,
                height: 1.2,
                letterSpacing: -0.4,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Built specifically for G.C.E. A/L students to monitor exam readiness, calculate Z-Scores, and discover eligible state university degrees.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: colors.textMuted,
                fontSize: 13.5,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 22),
            _OnboardingFeatureTile(
              icon: MdiIcons.calculatorVariant,
              iconColor: colors.gold,
              iconBg: colors.goldBg,
              title: 'A/L Z-Score Estimator',
              desc: 'Estimate subject Z-contributions across all streams.',
              colors: colors,
            ),
            const SizedBox(height: 10),
            _OnboardingFeatureTile(
              icon: LucideIcons.compass,
              iconColor: colors.blue,
              iconBg: colors.blueBg,
              title: 'District Cutoff UniSelector',
              desc: 'Compare your Z-Score against Sri Lankan degree cutoffs.',
              colors: colors,
            ),
            const SizedBox(height: 10),
            _OnboardingFeatureTile(
              icon: MdiIcons.calendarClock,
              iconColor: colors.orange,
              iconBg: colors.orangeBg,
              title: 'A/L Exam Countdown',
              desc: 'Track days, weeks, or exact time left to your exam.',
              colors: colors,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAboutCreditsCard(AppColors colors) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 10),
      child: GlassCard(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 82,
                height: 82,
                decoration: BoxDecoration(
                  color: colors.goldBg,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: colors.goldBorder, width: 1.5),
                ),
                alignment: Alignment.center,
                child: Icon(
                  LucideIcons.award,
                  size: 38,
                  color: colors.gold,
                ),
              ),
            ),
            const SizedBox(height: 22),
            Text(
              'About & Credits',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: colors.textPrimary,
                fontSize: 24,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.4,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Crafted for Sri Lankan students with speed, clarity, and distraction-free focus.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: colors.textMuted,
                fontSize: 13.5,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: colors.bgInput,
                borderRadius: BorderRadius.circular(AppRadius.lg),
                border: Border.all(color: colors.border),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: colors.blueBg,
                          borderRadius: BorderRadius.circular(11),
                        ),
                        alignment: Alignment.center,
                        child: Icon(LucideIcons.tag,
                            size: 18, color: colors.blue),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'APP VERSION',
                              style: TextStyle(
                                color: colors.textMuted,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.8,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'v2.2.8',
                              style: TextStyle(
                                color: colors.textPrimary,
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: colors.greenBg,
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                          border: Border.all(color: colors.greenBorder),
                        ),
                        child: Text(
                          'LATEST',
                          style: TextStyle(
                            color: colors.greenSoft,
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Divider(height: 1, color: colors.border),
                  ),
                  Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: colors.purpleBg,
                          borderRadius: BorderRadius.circular(11),
                        ),
                        alignment: Alignment.center,
                        child: Icon(LucideIcons.code2,
                            size: 18, color: colors.purple),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'DEVELOPER',
                              style: TextStyle(
                                color: colors.textMuted,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.8,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Developed by Roxy Official',
                              style: TextStyle(
                                color: colors.textPrimary,
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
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
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: colors.blueBg,
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(color: colors.blueBorder),
              ),
              child: Row(
                children: [
                  Icon(MdiIcons.cloudCheckOutline, size: 18, color: colors.blue),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Your tasks, streaks, and settings sync securely across sessions with offline-first support.',
                      style: TextStyle(
                        color: colors.blueSoft,
                        fontSize: 12,
                        height: 1.4,
                      ),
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

  Widget _buildIntegratedAuthCard(AppProvider app, AppColors colors) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 10),
      child: GlassCard(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 68,
                height: 68,
                margin: const EdgeInsets.only(bottom: 14),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF3B6DF6), Color(0xFF482C93)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                alignment: Alignment.center,
                child: Icon(
                  MdiIcons.bookOpenPageVariant,
                  size: 34,
                  color: Colors.white,
                ),
              ),
            ),
            Text(
              _activeForm == null
                  ? 'Ready to Start?'
                  : _activeForm == 'login'
                      ? 'Welcome Back'
                      : 'Create Your Account',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: colors.textPrimary,
                fontSize: 24,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.4,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              _activeForm == null
                  ? 'Choose Login or Sign Up below to access your study plan.'
                  : _activeForm == 'login'
                      ? 'Sign in to sync your study tasks and streaks'
                      : 'Set up your personal Study Planner profile',
              textAlign: TextAlign.center,
              style: TextStyle(color: colors.textMuted, fontSize: 13),
            ),
            const SizedBox(height: 20),

            // LOGIN / SIGN UP BUTTONS / TABS INSIDE THE CARD
            Row(
              children: [
                Expanded(
                  child: _AuthChoiceButton(
                    icon: LucideIcons.logIn,
                    label: 'Login',
                    active: _activeForm == 'login',
                    colors: colors,
                    onTap: () => setState(() {
                      _activeForm = 'login';
                      _authError = '';
                    }),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _AuthChoiceButton(
                    icon: LucideIcons.userPlus,
                    label: 'Sign Up',
                    active: _activeForm == 'signup',
                    colors: colors,
                    onTap: () => setState(() {
                      _activeForm = 'signup';
                      _authError = '';
                    }),
                  ),
                ),
              ],
            ),

            // REVEALED FORM INSIDE THIS CARD
            AnimatedSize(
              duration: const Duration(milliseconds: 260),
              curve: Curves.easeOutCubic,
              child: _activeForm == null
                  ? Padding(
                      padding: const EdgeInsets.only(top: 18),
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: colors.bgInput,
                          borderRadius: BorderRadius.circular(AppRadius.md),
                          border: Border.all(color: colors.border),
                        ),
                        child: Row(
                          children: [
                            Icon(LucideIcons.shieldCheck,
                                size: 18, color: colors.green),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Tap Login or Sign Up above to open the form right here.',
                                style: TextStyle(
                                  color: colors.textSecondary,
                                  fontSize: 12.5,
                                  height: 1.4,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const SizedBox(height: 18),
                        if (_authError.isNotEmpty)
                          Container(
                            margin: const EdgeInsets.only(bottom: 14),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: colors.redBg,
                              borderRadius: BorderRadius.circular(AppRadius.sm),
                              border: Border.all(color: colors.redBorder),
                            ),
                            child: Text(
                              _authError,
                              style: TextStyle(
                                  color: colors.redSoft, fontSize: 13),
                            ),
                          ),
                        if (_activeForm == 'login') ...[
                          _AuthInput(
                            controller: _loginEmailCtrl,
                            icon: LucideIcons.mail,
                            hint: 'Email address',
                            keyboardType: TextInputType.emailAddress,
                            colors: colors,
                          ),
                          const SizedBox(height: 12),
                          _AuthInput(
                            controller: _loginPwCtrl,
                            icon: LucideIcons.lock,
                            hint: 'Password',
                            obscure: !_showLoginPw,
                            colors: colors,
                            suffix: IconButton(
                              onPressed: () =>
                                  setState(() => _showLoginPw = !_showLoginPw),
                              icon: Icon(
                                _showLoginPw
                                    ? LucideIcons.eyeOff
                                    : LucideIcons.eye,
                                size: 16,
                                color: colors.textMuted,
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              InkWell(
                                onTap: () =>
                                    setState(() => _rememberMe = !_rememberMe),
                                child: Padding(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 6),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 20,
                                        height: 20,
                                        decoration: BoxDecoration(
                                          color: _rememberMe
                                              ? colors.blue
                                              : colors.bgInput,
                                          borderRadius:
                                              BorderRadius.circular(6),
                                          border: Border.all(
                                            color: _rememberMe
                                                ? colors.blue
                                                : colors.borderActive,
                                            width: 1.5,
                                          ),
                                        ),
                                        alignment: Alignment.center,
                                        child: _rememberMe
                                            ? const Icon(LucideIcons.check,
                                                size: 12, color: Colors.white)
                                            : null,
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        'Remember me',
                                        style: TextStyle(
                                            color: colors.textSecondary,
                                            fontSize: 13),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              TextButton(
                                onPressed: () => _showForgotModal(context, app),
                                child: Text(
                                  'Forgot Password?',
                                  style: TextStyle(
                                    color: colors.blue,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          _buildTermsCheckbox(colors),
                          const SizedBox(height: 10),
                          ElevatedButton(
                            onPressed: (_submitting || !_acceptedTerms)
                                ? null
                                : () => _handleLogin(app),
                            style: ElevatedButton.styleFrom(
                              minimumSize: const Size.fromHeight(48),
                              backgroundColor: colors.blue,
                              foregroundColor: Colors.white,
                              disabledBackgroundColor: colors.bgInput,
                              disabledForegroundColor: colors.textDim,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius:
                                    BorderRadius.circular(AppRadius.md),
                                side: (!_acceptedTerms && !_submitting)
                                    ? BorderSide(color: colors.border)
                                    : BorderSide.none,
                              ),
                            ),
                            child: _submitting
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                  : const Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Icon(LucideIcons.logIn, size: 15),
                                        SizedBox(width: 8),
                                        Text(
                                          'Login',
                                          style: TextStyle(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 15,
                                          ),
                                        ),
                                      ],
                                    ),
                          ),
                          const SizedBox(height: 10),
                          _buildGoogleButton(app, colors),
                        ] else ...[
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: colors.bgInput,
                              borderRadius: BorderRadius.circular(AppRadius.md),
                              border: Border.all(color: colors.border),
                            ),
                            child: Row(
                              children: [
                                AvatarView(
                                  avatar: _signupPhotoUri.isNotEmpty
                                      ? _signupPhotoUri
                                      : defaultAvatar,
                                  avatarType: _signupPhotoUri.isNotEmpty
                                      ? 'photo'
                                      : 'icon',
                                  size: 48,
                                  borderColor: colors.blueBorder,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Profile Photo (Optional)',
                                        style: TextStyle(
                                          color: colors.textPrimary,
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        _signupPhotoUri.isNotEmpty
                                            ? 'Photo attached'
                                            : 'Default student avatar will be used',
                                        style: TextStyle(
                                          color: colors.textMuted,
                                          fontSize: 11.5,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                InkWell(
                                  onTap: _submitting ? null : _pickSignupPhoto,
                                  borderRadius: BorderRadius.circular(AppRadius.sm),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 10, vertical: 8),
                                    decoration: BoxDecoration(
                                      color: colors.blueBg,
                                      borderRadius:
                                          BorderRadius.circular(AppRadius.sm),
                                      border: Border.all(color: colors.blueBorder),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(LucideIcons.camera,
                                            size: 13, color: colors.blue),
                                        const SizedBox(width: 5),
                                        Text(
                                          _signupPhotoUri.isNotEmpty
                                              ? 'Change'
                                              : 'Upload',
                                          style: TextStyle(
                                            color: colors.blue,
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          _AuthInput(
                            controller: _signupNameCtrl,
                            icon: LucideIcons.user,
                            hint: 'Full name',
                            colors: colors,
                          ),
                          const SizedBox(height: 12),
                          _AuthInput(
                            controller: _signupEmailCtrl,
                            icon: LucideIcons.mail,
                            hint: 'Email address',
                            keyboardType: TextInputType.emailAddress,
                            colors: colors,
                          ),
                          const SizedBox(height: 12),
                          _AuthInput(
                            controller: _signupPwCtrl,
                            icon: LucideIcons.lock,
                            hint: 'Password (min 6 chars)',
                            obscure: !_showSignupPw,
                            colors: colors,
                            suffix: IconButton(
                              onPressed: () => setState(
                                  () => _showSignupPw = !_showSignupPw),
                              icon: Icon(
                                _showSignupPw
                                    ? LucideIcons.eyeOff
                                    : LucideIcons.eye,
                                size: 16,
                                color: colors.textMuted,
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          _AuthInput(
                            controller: _signupConfirmPwCtrl,
                            icon: LucideIcons.shieldCheck,
                            hint: 'Confirm password',
                            obscure: !_showSignupConfirmPw,
                            colors: colors,
                            suffix: IconButton(
                              onPressed: () => setState(() =>
                                  _showSignupConfirmPw = !_showSignupConfirmPw),
                              icon: Icon(
                                _showSignupConfirmPw
                                    ? LucideIcons.eyeOff
                                    : LucideIcons.eye,
                                size: 16,
                                color: colors.textMuted,
                              ),
                            ),
                          ),
                          ValueListenableBuilder<TextEditingValue>(
                            valueListenable: _signupConfirmPwCtrl,
                            builder: (_, confirmVal, __) {
                              if (confirmVal.text.isEmpty) {
                                return const SizedBox.shrink();
                              }
                              final matches =
                                  confirmVal.text == _signupPwCtrl.text;
                              return Padding(
                                padding: const EdgeInsets.only(top: 6, left: 4),
                                child: Row(
                                  children: [
                                    Icon(
                                      matches
                                          ? LucideIcons.checkCircle2
                                          : LucideIcons.alertCircle,
                                      size: 13,
                                      color: matches ? colors.green : colors.red,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      matches
                                          ? 'Passwords match'
                                          : 'Passwords do not match',
                                      style: TextStyle(
                                        color:
                                            matches ? colors.green : colors.red,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                          const SizedBox(height: 12),
                          ALProfileFieldsSection(
                            birthday: _signupBirthday,
                            examDate: _signupExamDate,
                            streamId: _signupStreamId,
                            subjectIds: _signupSubjectIds,
                            districtId: _signupDistrictId,
                            colors: colors,
                            onPickBirthday: (d) =>
                                setState(() => _signupBirthday = d),
                            onPickExamDate: (d) =>
                                setState(() => _signupExamDate = d),
                            onChangeStream: (nextId) {
                              final stream = resolveALStream(nextId);
                              setState(() {
                                _signupStreamId = stream.id;
                                _signupSubjectIds =
                                    List<String>.from(stream.defaultSubjects);
                              });
                            },
                            onChangeSubject: (slotIdx, subId) {
                              setState(() {
                                final updated =
                                    List<String>.from(_signupSubjectIds);
                                final existingIdx = updated.indexOf(subId);
                                if (existingIdx != -1 &&
                                    existingIdx != slotIdx) {
                                  final prev = updated[slotIdx];
                                  updated[existingIdx] = prev;
                                }
                                updated[slotIdx] = subId;
                                _signupSubjectIds = updated;
                              });
                            },
                            onChangeDistrict: (d) =>
                                setState(() => _signupDistrictId = d),
                          ),
                          const SizedBox(height: 12),
                          _buildTermsCheckbox(colors),
                          const SizedBox(height: 12),
                          ElevatedButton(
                            onPressed: (_submitting || !_acceptedTerms)
                                ? null
                                : () => _handleSignup(app),
                            style: ElevatedButton.styleFrom(
                              minimumSize: const Size.fromHeight(48),
                              backgroundColor: colors.blue,
                              foregroundColor: Colors.white,
                              disabledBackgroundColor: colors.bgInput,
                              disabledForegroundColor: colors.textDim,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius:
                                    BorderRadius.circular(AppRadius.md),
                                side: (!_acceptedTerms && !_submitting)
                                    ? BorderSide(color: colors.border)
                                    : BorderSide.none,
                              ),
                            ),
                            child: _submitting
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(LucideIcons.userPlus, size: 15),
                                      SizedBox(width: 8),
                                      Text(
                                        'Create Account',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 15,
                                        ),
                                      ),
                                    ],
                                  ),
                          ),
                          const SizedBox(height: 10),
                          _buildGoogleButton(app, colors),
                        ],
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGoogleButton(AppProvider app, AppColors colors) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: Divider(color: colors.border, height: 1)),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Text(
                'OR',
                style: TextStyle(
                  color: colors.textMuted,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Expanded(child: Divider(color: colors.border, height: 1)),
          ],
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: (_submitting || !_acceptedTerms)
              ? null
              : () => _handleGoogleAuth(app),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(48),
            backgroundColor: colors.bgInput,
            foregroundColor: colors.textPrimary,
            disabledForegroundColor: colors.textDim,
            side: BorderSide(
              color: _acceptedTerms ? colors.borderActive : colors.border,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
          ),
          icon: Icon(
            MdiIcons.google,
            size: 18,
            color: _acceptedTerms ? colors.blue : colors.textDim,
          ),
          label: const Text(
            'Continue with Google',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 14.5,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTermsCheckbox(AppColors colors) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: _acceptedTerms ? colors.blueBg : colors.bgInput,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(
          color: _acceptedTerms ? colors.blueBorder : colors.border,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          InkWell(
            onTap: () => setState(() {
              _acceptedTerms = !_acceptedTerms;
              if (_acceptedTerms && _authError.contains('Terms')) {
                _authError = '';
              }
            }),
            borderRadius: BorderRadius.circular(6),
            child: Padding(
              padding: const EdgeInsets.all(2),
              child: Container(
                width: 21,
                height: 21,
                decoration: BoxDecoration(
                  color: _acceptedTerms ? colors.blue : colors.bgCard,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: _acceptedTerms ? colors.blue : colors.borderActive,
                    width: 1.5,
                  ),
                ),
                alignment: Alignment.center,
                child: _acceptedTerms
                    ? const Icon(LucideIcons.check,
                        size: 13, color: Colors.white)
                    : null,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text.rich(
              TextSpan(
                style: TextStyle(
                  color: colors.textSecondary,
                  fontSize: 12.5,
                  height: 1.4,
                ),
                children: [
                  const TextSpan(text: 'I agree to the '),
                  TextSpan(
                    text: 'Terms & Conditions',
                    recognizer: _termsTap,
                    style: TextStyle(
                      color: colors.blue,
                      fontWeight: FontWeight.w700,
                      decoration: TextDecoration.underline,
                      decorationColor: colors.blue,
                    ),
                  ),
                  const TextSpan(text: ' and '),
                  TextSpan(
                    text: 'Privacy Policy',
                    recognizer: _privacyTap,
                    style: TextStyle(
                      color: colors.blue,
                      fontWeight: FontWeight.w700,
                      decoration: TextDecoration.underline,
                      decorationColor: colors.blue,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showLegalSheet(BuildContext context, {String initialSection = 'terms'}) {
    String activeSection = initialSection;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: const Color.fromRGBO(0, 0, 0, 0.78),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final colors = ctx.watch<AppProvider>().colors;
          final maxHeight = MediaQuery.of(ctx).size.height * 0.84;

          return SafeArea(
            top: false,
            child: Container(
              constraints: BoxConstraints(maxHeight: maxHeight, maxWidth: 540),
              decoration: BoxDecoration(
                color: colors.bgCard,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(24)),
                border: Border.all(color: colors.border),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // DRAG HANDLE & HEADER
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 10, 14, 12),
                    child: Column(
                      children: [
                        Container(
                          width: 38,
                          height: 4,
                          margin: const EdgeInsets.only(bottom: 14),
                          decoration: BoxDecoration(
                            color: colors.border,
                            borderRadius: BorderRadius.circular(AppRadius.pill),
                          ),
                        ),
                        Row(
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: colors.blueBg,
                                borderRadius: BorderRadius.circular(11),
                                border: Border.all(color: colors.blueBorder),
                              ),
                              alignment: Alignment.center,
                              child: Icon(
                                activeSection == 'terms'
                                    ? LucideIcons.fileText
                                    : LucideIcons.shieldCheck,
                                size: 19,
                                color: colors.blue,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Terms & Privacy Policy',
                                    style: TextStyle(
                                      color: colors.textPrimary,
                                      fontSize: 17,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  Text(
                                    'StudyPlaner by Roxy Official',
                                    style: TextStyle(
                                      color: colors.textMuted,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              onPressed: () => Navigator.of(ctx).pop(),
                              icon: Icon(LucideIcons.x,
                                  size: 18, color: colors.textMuted),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        // SECTION SWITCHER
                        Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: colors.bgInput,
                            borderRadius: BorderRadius.circular(AppRadius.md),
                            border: Border.all(color: colors.border),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: InkWell(
                                  onTap: () => setSheetState(
                                      () => activeSection = 'terms'),
                                  borderRadius: BorderRadius.circular(9),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 9),
                                    decoration: BoxDecoration(
                                      color: activeSection == 'terms'
                                          ? colors.blue
                                          : Colors.transparent,
                                      borderRadius: BorderRadius.circular(9),
                                    ),
                                    alignment: Alignment.center,
                                    child: Text(
                                      'Terms & Conditions',
                                      style: TextStyle(
                                        color: activeSection == 'terms'
                                            ? Colors.white
                                            : colors.textSecondary,
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: InkWell(
                                  onTap: () => setSheetState(
                                      () => activeSection = 'privacy'),
                                  borderRadius: BorderRadius.circular(9),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 9),
                                    decoration: BoxDecoration(
                                      color: activeSection == 'privacy'
                                          ? colors.blue
                                          : Colors.transparent,
                                      borderRadius: BorderRadius.circular(9),
                                    ),
                                    alignment: Alignment.center,
                                    child: Text(
                                      'Privacy Policy',
                                      style: TextStyle(
                                        color: activeSection == 'privacy'
                                            ? Colors.white
                                            : colors.textSecondary,
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w700,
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
                  ),
                  Divider(height: 1, color: colors.border),

                  // SCROLLABLE LEGAL CONTENT
                  Flexible(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                      child: activeSection == 'terms'
                          ? Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _LegalBlock(
                                  title: '1. Acceptance of Terms',
                                  body:
                                      'By creating an account or signing in to StudyPlaner (developed by Roxy Official), you agree to abide by these Terms & Conditions and use the application responsibly for personal educational planning and exam preparation.',
                                  colors: colors,
                                ),
                                _LegalBlock(
                                  title: '2. Account & Responsibilities',
                                  body:
                                      'You are responsible for maintaining the confidentiality of your login credentials and for all study tasks, classes, and profile details created under your account. Please provide accurate registration details.',
                                  colors: colors,
                                ),
                                _LegalBlock(
                                  title: '3. Educational Tools & Estimates',
                                  body:
                                      'Features including the G.C.E. A/L Exam Countdown, A/L Z-Score Calculator, and UniSelector degree cutoff references are provided as planning aids for Sri Lankan students. Always verify official examination schedules and university admission requirements with the Department of Examinations and the University Grants Commission (UGC).',
                                  colors: colors,
                                ),
                                _LegalBlock(
                                  title: '4. Leaderboard & Community Conduct',
                                  body:
                                      'If you enable "Show Leaderboard", your chosen nickname, avatar, points, task count, and best streak are visible to other students. Offensive nicknames or attempts to manipulate points or leaderboard rankings may result in account suspension.',
                                  colors: colors,
                                ),
                                _LegalBlock(
                                  title: '5. Availability & Updates',
                                  body:
                                      'StudyPlaner supports offline-first storage with cloud synchronization. Roxy Official may release feature updates, widget improvements, or service adjustments at any time to enhance stability and user experience.',
                                  colors: colors,
                                  last: true,
                                ),
                              ],
                            )
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _LegalBlock(
                                  title: '1. Information We Collect',
                                  body:
                                      'When you use StudyPlaner, we store only the information needed to run your study workspace: your email address, display name, leaderboard nickname, avatar preference, study tasks, class labels, exam target date, and progress statistics.',
                                  colors: colors,
                                ),
                                _LegalBlock(
                                  title: '2. How Your Data Is Used',
                                  body:
                                      'Your data is used strictly to synchronize your study plan across sessions, schedule local reminders, power Android home screen widgets, and display optional leaderboard rankings when you choose to participate.',
                                  colors: colors,
                                ),
                                _LegalBlock(
                                  title: '3. Storage & Security',
                                  body:
                                      'Account authentication and cloud sync are powered by Google Firebase services with encrypted transport. Local preferences and widget snapshots are stored privately on your device.',
                                  colors: colors,
                                ),
                                _LegalBlock(
                                  title: '4. Data Sharing & Control',
                                  body:
                                      'We never sell or rent your personal data to third parties. Leaderboard visibility is strictly opt-in and can be toggled off at any time from the Side Menu.',
                                  colors: colors,
                                ),
                                _LegalBlock(
                                  title: '5. Export & Account Deletion',
                                  body:
                                      'You retain full ownership of your study data. You can export your tasks to CSV or permanently delete your account and all associated cloud records directly from your Profile settings at any time.',
                                  colors: colors,
                                  last: true,
                                ),
                              ],
                            ),
                    ),
                  ),

                  // ACCEPT & CLOSE FOOTER
                  Container(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                    decoration: BoxDecoration(
                      color: colors.bgCard,
                      border: Border(top: BorderSide(color: colors.border)),
                    ),
                    child: ElevatedButton.icon(
                      onPressed: () {
                        setState(() {
                          _acceptedTerms = true;
                          if (_authError.contains('Terms')) _authError = '';
                        });
                        Navigator.of(ctx).pop();
                      },
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                        backgroundColor: colors.blue,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppRadius.md),
                        ),
                      ),
                      icon: const Icon(LucideIcons.checkCircle2, size: 16),
                      label: const Text(
                        'Accept & Close',
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _OnboardingFeatureTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final String title;
  final String desc;
  final AppColors colors;

  const _OnboardingFeatureTile({
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.title,
    required this.desc,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: colors.bgInput,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: colors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(11),
            ),
            alignment: Alignment.center,
            child: Icon(icon, size: 18, color: iconColor),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: colors.textPrimary,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  desc,
                  style: TextStyle(
                    color: colors.textMuted,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AuthChoiceButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final AppColors colors;
  final VoidCallback onTap;

  const _AuthChoiceButton({
    required this.icon,
    required this.label,
    required this.active,
    required this.colors,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: Container(
        constraints: const BoxConstraints(minHeight: 46),
        decoration: BoxDecoration(
          color: active ? colors.blue : colors.bgInput,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(
            color: active ? colors.blue : colors.border,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 15,
              color: active ? Colors.white : colors.textPrimary,
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                color: active ? Colors.white : colors.textPrimary,
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AuthInput extends StatelessWidget {
  final TextEditingController controller;
  final IconData icon;
  final String hint;
  final TextInputType? keyboardType;
  final bool obscure;
  final Widget? suffix;
  final AppColors colors;

  const _AuthInput({
    required this.controller,
    required this.icon,
    required this.hint,
    this.keyboardType,
    this.obscure = false,
    this.suffix,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      obscureText: obscure,
      style: TextStyle(color: colors.textPrimary, fontSize: 14),
      decoration: InputDecoration(
        prefixIcon: Icon(icon, size: 15, color: colors.textMuted),
        suffixIcon: suffix,
        hintText: hint,
        hintStyle: TextStyle(color: colors.textDim),
        filled: true,
        fillColor: colors.bgInput,
        contentPadding: const EdgeInsets.symmetric(vertical: 13),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: colors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: colors.blue),
        ),
      ),
    );
  }
}

class _LegalBlock extends StatelessWidget {
  final String title;
  final String body;
  final AppColors colors;
  final bool last;

  const _LegalBlock({
    required this.title,
    required this.body,
    required this.colors,
    this.last = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.only(bottom: last ? 0 : 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.bgInput,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              color: colors.textPrimary,
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            body,
            style: TextStyle(
              color: colors.textSecondary,
              fontSize: 12.5,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}
