import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';
import 'package:provider/provider.dart';
import '../constants/theme.dart';
import '../providers/app_provider.dart';
import '../widgets/glass_card.dart';

class AuthScreen extends StatefulWidget {
  final String initialMode;

  const AuthScreen({super.key, this.initialMode = 'login'});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  late String _mode;
  final _loginEmailCtrl = TextEditingController();
  final _loginPwCtrl = TextEditingController();
  bool _showLoginPw = false;
  bool _rememberMe = true;

  final _signupNameCtrl = TextEditingController();
  final _signupEmailCtrl = TextEditingController();
  final _signupPwCtrl = TextEditingController();
  bool _showSignupPw = false;

  String _authError = '';
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _mode = widget.initialMode;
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
    _loginEmailCtrl.dispose();
    _loginPwCtrl.dispose();
    _signupNameCtrl.dispose();
    _signupEmailCtrl.dispose();
    _signupPwCtrl.dispose();
    super.dispose();
  }

  Future<void> _handleLogin(AppProvider app) async {
    setState(() => _authError = '');
    if (_loginEmailCtrl.text.trim().isEmpty || _loginPwCtrl.text.isEmpty) {
      setState(() => _authError = 'Please enter your email and password.');
      return;
    }
    setState(() => _submitting = true);
    try {
      await app.login(_loginEmailCtrl.text, _loginPwCtrl.text, _rememberMe);
    } on FirebaseAuthException catch (err) {
      String msg = err.message ?? err.code;
      if (err.code == 'user-not-found') {
        msg = 'No account found with this email.';
      } else if (err.code == 'wrong-password' || err.code == 'invalid-credential') {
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
    if (_signupNameCtrl.text.trim().isEmpty) {
      setState(() => _authError = 'Please enter your name');
      return;
    }
    if (_signupEmailCtrl.text.trim().isEmpty) {
      setState(() => _authError = 'Please enter your email');
      return;
    }
    if (_signupPwCtrl.text.length < 6) {
      setState(() => _authError = 'Password must be at least 6 characters');
      return;
    }
    setState(() => _submitting = true);
    try {
      final emailAddr = _signupEmailCtrl.text.trim();
      await app.signup(_signupNameCtrl.text, emailAddr, _signupPwCtrl.text);
      _signupNameCtrl.clear();
      _signupEmailCtrl.clear();
      _signupPwCtrl.clear();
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
      barrierColor: const Color.fromRGBO(15, 23, 42, 0.6),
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
                          child: Icon(MdiIcons.lockReset, size: 28, color: colors.blue),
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
                                              'Password reset link sent to $email. Check your Inbox and SPAM folder.',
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
                                      setModalState(() => errText = err.toString());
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
      barrierColor: const Color.fromRGBO(15, 23, 42, 0.6),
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
                  child: Icon(MdiIcons.emailMarkAsUnread, size: 28, color: colors.blue),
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
                    'Important: Check your Inbox and Spam folder. The link expires in 1 hour.',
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
                          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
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
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(18),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: GlassCard(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Column(
                      children: [
                        Container(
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
                        Text(
                          'Study Planner',
                          style: TextStyle(
                            color: colors.textPrimary,
                            fontSize: 28,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.4,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _mode == 'login'
                              ? 'Sign in to continue your study plan'
                              : 'Create your personal study account',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: colors.textMuted, fontSize: 13),
                        ),
                      ],
                    ),
                    const SizedBox(height: 22),
                    Container(
                      padding: const EdgeInsets.all(4),
                      margin: const EdgeInsets.only(bottom: 18),
                      decoration: BoxDecoration(
                        color: colors.bgInput,
                        borderRadius: BorderRadius.circular(AppRadius.md),
                        border: Border.all(color: colors.border),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: InkWell(
                              onTap: () => setState(() {
                                _mode = 'login';
                                _authError = '';
                              }),
                              borderRadius: BorderRadius.circular(10),
                              child: Container(
                                constraints: const BoxConstraints(minHeight: 42),
                                decoration: BoxDecoration(
                                  color: _mode == 'login'
                                      ? colors.bgCard
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(10),
                                  border: _mode == 'login'
                                      ? Border.all(color: colors.border)
                                      : null,
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      LucideIcons.logIn,
                                      size: 14,
                                      color: _mode == 'login'
                                          ? colors.blue
                                          : colors.textMuted,
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      'Login',
                                      style: TextStyle(
                                        color: _mode == 'login'
                                            ? colors.textPrimary
                                            : colors.textMuted,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          Expanded(
                            child: InkWell(
                              onTap: () => setState(() {
                                _mode = 'signup';
                                _authError = '';
                              }),
                              borderRadius: BorderRadius.circular(10),
                              child: Container(
                                constraints: const BoxConstraints(minHeight: 42),
                                decoration: BoxDecoration(
                                  color: _mode == 'signup'
                                      ? colors.bgCard
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(10),
                                  border: _mode == 'signup'
                                      ? Border.all(color: colors.border)
                                      : null,
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      LucideIcons.userPlus,
                                      size: 14,
                                      color: _mode == 'signup'
                                          ? colors.blue
                                          : colors.textMuted,
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      'Sign Up',
                                      style: TextStyle(
                                        color: _mode == 'signup'
                                            ? colors.textPrimary
                                            : colors.textMuted,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 13,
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
                          style: TextStyle(color: colors.redSoft, fontSize: 13),
                        ),
                      ),
                    if (_mode == 'login') ...[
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
                            _showLoginPw ? LucideIcons.eyeOff : LucideIcons.eye,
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
                              padding: const EdgeInsets.symmetric(vertical: 6),
                              child: Row(
                                children: [
                                  Container(
                                    width: 20,
                                    height: 20,
                                    decoration: BoxDecoration(
                                      color: _rememberMe
                                          ? colors.blue
                                          : colors.bgInput,
                                      borderRadius: BorderRadius.circular(6),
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
                      const SizedBox(height: 6),
                      ElevatedButton(
                        onPressed:
                            _submitting ? null : () => _handleLogin(app),
                        style: ElevatedButton.styleFrom(
                          minimumSize: const Size.fromHeight(48),
                          backgroundColor: colors.blue,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppRadius.md),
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
                    ] else ...[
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
                          onPressed: () =>
                              setState(() => _showSignupPw = !_showSignupPw),
                          icon: Icon(
                            _showSignupPw ? LucideIcons.eyeOff : LucideIcons.eye,
                            size: 16,
                            color: colors.textMuted,
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      ElevatedButton(
                        onPressed:
                            _submitting ? null : () => _handleSignup(app),
                        style: ElevatedButton.styleFrom(
                          minimumSize: const Size.fromHeight(48),
                          backgroundColor: colors.blue,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppRadius.md),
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
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(MdiIcons.emailOutline,
                              size: 14, color: colors.textMuted),
                          const SizedBox(width: 6),
                          Text(
                            "We'll send a verification link to your email",
                            style:
                                TextStyle(color: colors.textMuted, fontSize: 12),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 22),
                    Text(
                      'Secure • Cloud Sync • Offline Ready',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: colors.textMuted, fontSize: 11),
                    ),
                  ],
                ),
              ),
            ),
          ),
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
      autocorrect: false,
      style: TextStyle(color: colors.textPrimary, fontSize: 14),
      decoration: InputDecoration(
        prefixIcon: Icon(icon, size: 16, color: colors.textMuted),
        suffixIcon: suffix,
        hintText: hint,
        hintStyle: TextStyle(color: colors.textDim),
        filled: true,
        fillColor: colors.bgInput,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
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
