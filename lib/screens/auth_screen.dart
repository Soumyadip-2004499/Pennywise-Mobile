import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../services/supabase_service.dart';
import '../state/app_state.dart';
import '../theme/liquid_glass.dart';

enum _AuthMode { login, register }

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  _AuthMode _mode = _AuthMode.login;
  bool _submitting = false;
  String? _errorMsg;
  bool _showSqlHelp = false;
  bool _showOfflineOption = false;

  // Login controllers
  final _loginUserCtrl = TextEditingController();
  final _loginPassCtrl = TextEditingController();
  bool _showLoginPwd = false;

  // Create Account controllers
  final _firstNameCtrl = TextEditingController();
  final _lastNameCtrl = TextEditingController();
  final _welcomeNameCtrl = TextEditingController();
  final _regUserCtrl = TextEditingController();
  final _regPassCtrl = TextEditingController();
  final _confirmPassCtrl = TextEditingController();
  bool _showRegPwd = false;
  bool _showConfirmPwd = false;

  final _themeBtnKey = GlobalKey();

  @override
  void dispose() {
    _loginUserCtrl.dispose();
    _loginPassCtrl.dispose();
    _firstNameCtrl.dispose();
    _lastNameCtrl.dispose();
    _welcomeNameCtrl.dispose();
    _regUserCtrl.dispose();
    _regPassCtrl.dispose();
    _confirmPassCtrl.dispose();
    super.dispose();
  }

  void _switchMode(_AuthMode next) {
    if (_mode == next || _submitting) return;
    setState(() {
      _mode = next;
      _errorMsg = null;
      _showSqlHelp = false;
      _showOfflineOption = false;
    });
  }

  Future<void> _submitLogin({bool useOffline = false}) async {
    FocusScope.of(context).unfocus();
    setState(() {
      _errorMsg = null;
      _showSqlHelp = false;
      _showOfflineOption = false;
    });

    if (_loginUserCtrl.text.trim().isEmpty || _loginPassCtrl.text.isEmpty) {
      setState(() => _errorMsg = 'Please enter your username and password.');
      return;
    }

    setState(() => _submitting = true);
    final state = context.read<AppState>();
    final res = await state.login(
      username: _loginUserCtrl.text.trim(),
      password: _loginPassCtrl.text,
      useOffline: useOffline,
    );
    if (!mounted) return;
    setState(() => _submitting = false);

    if (!res.success) {
      setState(() {
        _errorMsg = res.error ?? 'Login failed. Check your credentials.';
        _showSqlHelp = res.tableMissing;
        _showOfflineOption = res.networkUnreachable;
      });
    }
  }

  Future<void> _submitRegister({bool useOffline = false}) async {
    FocusScope.of(context).unfocus();
    setState(() {
      _errorMsg = null;
      _showSqlHelp = false;
      _showOfflineOption = false;
    });

    if (_firstNameCtrl.text.trim().isEmpty || _lastNameCtrl.text.trim().isEmpty) {
      setState(() => _errorMsg = 'Please enter your first name and last name.');
      return;
    }
    if (_welcomeNameCtrl.text.trim().isEmpty) {
      setState(() =>
          _errorMsg = 'Please enter the name to be shown in the welcome page.');
      return;
    }
    final uname = _regUserCtrl.text.trim();
    if (uname.isEmpty || uname.contains(RegExp(r'\s'))) {
      setState(() => _errorMsg = 'Please enter a valid username without spaces.');
      return;
    }
    if (_regPassCtrl.text.length < 4) {
      setState(() => _errorMsg = 'Password must be at least 4 characters long.');
      return;
    }
    if (_regPassCtrl.text != _confirmPassCtrl.text) {
      setState(() => _errorMsg = 'Password and confirm password do not match.');
      return;
    }

    setState(() => _submitting = true);
    final state = context.read<AppState>();
    final res = await state.register(
      firstName: _firstNameCtrl.text.trim(),
      lastName: _lastNameCtrl.text.trim(),
      welcomeName: _welcomeNameCtrl.text.trim(),
      username: uname,
      password: _regPassCtrl.text,
      useOffline: useOffline,
    );
    if (!mounted) return;
    setState(() => _submitting = false);

    if (!res.success) {
      setState(() {
        _errorMsg = res.error ?? 'Could not create account.';
        _showSqlHelp = res.tableMissing;
        _showOfflineOption = res.networkUnreachable;
      });
    }
  }

  void _openSqlSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        margin: const EdgeInsets.all(12),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: const Color(0xFF0F172A),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Supabase One-Time SQL Schema',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () {
                      Clipboard.setData(const ClipboardData(text: pennywiseSqlSchema));
                      Navigator.pop(ctx);
                      context
                          .read<AppState>()
                          .onToast
                          ?.call('SQL Schema copied to clipboard!');
                    },
                    icon: const Icon(Icons.copy_rounded, size: 16, color: PennyColors.emerald),
                    label: const Text('Copy SQL', style: TextStyle(color: PennyColors.emerald)),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 260,
                child: SingleChildScrollView(
                  child: SelectableText(
                    pennywiseSqlSchema,
                    style: const TextStyle(
                      color: Color(0xFF6EE7B7),
                      fontFamily: 'monospace',
                      fontSize: 11,
                      height: 1.45,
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

  void _openSupabaseConfigDialog() {
    final state = context.read<AppState>();
    final urlCtrl = TextEditingController(text: state.supabaseService.supabaseUrl);
    final keyCtrl = TextEditingController(text: state.supabaseService.supabaseAnonKey);

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text(
          'Supabase Project Settings',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: urlCtrl,
              decoration: liquidInputDecoration(context, hint: 'https://xxxx.supabase.co')
                  .copyWith(labelText: 'Project URL'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: keyCtrl,
              decoration: liquidInputDecoration(context, hint: 'sb_publishable_...')
                  .copyWith(labelText: 'Anon / Publishable Key'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: PennyColors.emeraldDark),
            onPressed: () async {
              final nav = Navigator.of(ctx);
              final toast = state.onToast;
              final res = await state.updateSupabaseCredentials(
                urlCtrl.text,
                keyCtrl.text,
              );
              nav.pop();
              toast?.call(res.message, isError: !res.connected);
            },
            child: const Text('Save & Test'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final screenW = MediaQuery.sizeOf(context).width;
    final isWide = screenW >= 820;

    return AmbientMeshBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: Stack(
            children: [
              // Theme switch top-right
              Positioned(
                top: 12,
                right: 16,
                child: BouncyTapWrapper(
                  onTap: () {
                    final box = _themeBtnKey.currentContext?.findRenderObject() as RenderBox?;
                    final origin =
                        box?.localToGlobal(box.size.center(Offset.zero));
                    state.toggleTheme(context, tapOrigin: origin);
                  },
                  child: Container(
                    key: _themeBtnKey,
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF141D30).withValues(alpha: 0.78)
                          : Colors.white.withValues(alpha: 0.80),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.12)
                            : Colors.white.withValues(alpha: 0.90),
                      ),
                    ),
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 380),
                      switchInCurve: kPennySpringCurve,
                      transitionBuilder: (child, anim) => RotationTransition(
                        turns: Tween<double>(begin: 0.75, end: 1.0).animate(anim),
                        child: ScaleTransition(scale: anim, child: child),
                      ),
                      child: Icon(
                        isDark ? Icons.wb_sunny_rounded : Icons.nightlight_round,
                        key: ValueKey(isDark),
                        size: 20,
                        color: isDark ? PennyColors.amber : PennyColors.indigo,
                      ),
                    ),
                  ),
                ),
              ),

              Center(
                child: SingleChildScrollView(
                  padding: EdgeInsets.symmetric(
                    horizontal: isWide ? 36 : 18,
                    vertical: 28,
                  ),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: isWide ? 1040 : 460),
                    child: isWide
                        ? Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Expanded(flex: 5, child: _buildBrandShowcase(isDark)),
                              const SizedBox(width: 40),
                              Expanded(flex: 5, child: _buildAuthCard(context, isDark, showCompactLogo: false)),
                            ],
                          )
                        : _buildAuthCard(context, isDark, showCompactLogo: true),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBrandShowcase(bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 100,
          height: 100,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            gradient: const LinearGradient(
              begin: Alignment.bottomLeft,
              end: Alignment.topRight,
              colors: [PennyColors.emeraldDark, PennyColors.teal, Color(0xFF34D399)],
            ),
            boxShadow: [
              BoxShadow(
                color: PennyColors.emerald.withValues(alpha: 0.35),
                blurRadius: 28,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: const Icon(Icons.account_balance_wallet_rounded, color: Colors.white, size: 50),
        ),
        const SizedBox(height: 22),
        RichText(
          text: TextSpan(
            style: TextStyle(
              fontSize: 44,
              fontWeight: FontWeight.w900,
              letterSpacing: -1.2,
              color: isDark ? Colors.white : PennyColors.lightText,
            ),
            children: const [
              TextSpan(text: 'Penny'),
              TextSpan(text: 'Wise', style: TextStyle(color: PennyColors.emerald)),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Master your cash flow, guard monthly budgets, and unlock intelligent financial insights synced securely across devices.',
          style: TextStyle(
            fontSize: 15,
            height: 1.5,
            color: isDark ? const Color(0xFFCBD5E1) : const Color(0xFF475569),
          ),
        ),
        const SizedBox(height: 24),
        Text(
          '© 2026 PennyWise. All rights reserved. Owned by Soumyadip & Kavya',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
          ),
        ),
      ],
    );
  }

  Widget _buildAuthCard(
    BuildContext context,
    bool isDark, {
    required bool showCompactLogo,
  }) {
    return LiquidGlassCard(
      padding: const EdgeInsets.all(22),
      borderRadius: BorderRadius.circular(28),
      enableBlur: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (showCompactLogo) ...[
            Center(
              child: Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  gradient: const LinearGradient(
                    begin: Alignment.bottomLeft,
                    end: Alignment.topRight,
                    colors: [PennyColors.emeraldDark, PennyColors.teal, Color(0xFF34D399)],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: PennyColors.emerald.withValues(alpha: 0.30),
                      blurRadius: 18,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: const Icon(Icons.account_balance_wallet_rounded, color: Colors.white, size: 30),
              ),
            ),
            const SizedBox(height: 12),
            Center(
              child: RichText(
                text: TextSpan(
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.5,
                    color: isDark ? Colors.white : PennyColors.lightText,
                  ),
                  children: const [
                    TextSpan(text: 'Penny'),
                    TextSpan(text: 'Wise', style: TextStyle(color: PennyColors.emerald)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 4),
          ] else ...[
            Text(
              _mode == _AuthMode.login ? 'Sign in to your account' : 'Create your account',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w900,
                color: isDark ? Colors.white : PennyColors.lightText,
              ),
            ),
            const SizedBox(height: 4),
          ],
          Center(
            child: Text(
              _mode == _AuthMode.login
                  ? 'Access your personal financial command center'
                  : 'Set up your personalized PennyWise workspace',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12, color: PennyColors.slateMuted),
            ),
          ),
          const SizedBox(height: 18),

          // Two-option animated spring segmented switcher: Login | Create Account
          LiquidGlassPill(
            padding: const EdgeInsets.all(5),
            borderRadius: BorderRadius.circular(18),
            child: Stack(
              children: [
                AnimatedAlign(
                  alignment: _mode == _AuthMode.login
                      ? Alignment.centerLeft
                      : Alignment.centerRight,
                  duration: const Duration(milliseconds: 360),
                  curve: const Cubic(0.22, 1.0, 0.36, 1.0),
                  child: FractionallySizedBox(
                    widthFactor: 0.5,
                    child: Container(
                      height: 42,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        gradient: const LinearGradient(
                          colors: [PennyColors.emeraldDark, PennyColors.teal],
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: PennyColors.emerald.withValues(alpha: 0.30),
                            blurRadius: 10,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => _switchMode(_AuthMode.login),
                        child: SizedBox(
                          height: 42,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.login_rounded,
                                    size: 16,
                                    color: _mode == _AuthMode.login
                                        ? Colors.white
                                        : (isDark ? Colors.white70 : Colors.black54),
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    'Login',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: _mode == _AuthMode.login
                                          ? Colors.white
                                          : (isDark ? Colors.white70 : Colors.black54),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => _switchMode(_AuthMode.register),
                        child: SizedBox(
                          height: 42,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.person_add_alt_1_rounded,
                                    size: 16,
                                    color: _mode == _AuthMode.register
                                        ? Colors.white
                                        : (isDark ? Colors.white70 : Colors.black54),
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    'Create Account',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: _mode == _AuthMode.register
                                          ? Colors.white
                                          : (isDark ? Colors.white70 : Colors.black54),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Smooth Height & Slide Transition between Login and Create Account
          AnimatedSize(
            duration: const Duration(milliseconds: 420),
            curve: const Cubic(0.22, 1.0, 0.36, 1.0),
            alignment: Alignment.topCenter,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_errorMsg != null) ...[
                  Container(
                    margin: const EdgeInsets.only(bottom: 14),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: PennyColors.rose.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: PennyColors.rose.withValues(alpha: 0.35)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.error_outline_rounded,
                                color: PennyColors.rose, size: 18),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _errorMsg!,
                                style: const TextStyle(
                                  color: PennyColors.rose,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  height: 1.4,
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (_showSqlHelp || _showOfflineOption) ...[
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              if (_showSqlHelp)
                                FilledButton.icon(
                                  style: FilledButton.styleFrom(
                                    backgroundColor: const Color(0xFF0F172A),
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 8),
                                    textStyle: const TextStyle(fontSize: 11),
                                  ),
                                  onPressed: _openSqlSheet,
                                  icon: const Icon(Icons.storage_rounded,
                                      size: 14, color: PennyColors.emerald),
                                  label: const Text('View Setup SQL',
                                      style: TextStyle(color: PennyColors.emerald)),
                                ),
                              if (_showOfflineOption)
                                FilledButton.icon(
                                  style: FilledButton.styleFrom(
                                    backgroundColor: PennyColors.emeraldDark,
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 8),
                                    textStyle: const TextStyle(fontSize: 11),
                                  ),
                                  onPressed: _submitting
                                      ? null
                                      : () => _mode == _AuthMode.login
                                          ? _submitLogin(useOffline: true)
                                          : _submitRegister(useOffline: true),
                                  icon: const Icon(Icons.smartphone_rounded, size: 14),
                                  label: Text(_mode == _AuthMode.login
                                      ? 'Login Locally (Offline)'
                                      : 'Continue Locally (Offline Mode)'),
                                ),
                              if (_showOfflineOption)
                                OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 10, vertical: 8),
                                    textStyle: const TextStyle(fontSize: 11),
                                  ),
                                  onPressed: _openSupabaseConfigDialog,
                                  icon: const Icon(Icons.link_rounded, size: 14),
                                  label: const Text('Supabase URL'),
                                ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 340),
                  switchInCurve: const Cubic(0.22, 1.0, 0.36, 1.0),
                  switchOutCurve: const Cubic(0.22, 1.0, 0.36, 1.0),
                  transitionBuilder: (child, animation) {
                    final offsetTween = Tween<Offset>(
                      begin: Offset(
                        _mode == _AuthMode.register ? 0.08 : -0.08,
                        0,
                      ),
                      end: Offset.zero,
                    );
                    return FadeTransition(
                      opacity: animation,
                      child: SlideTransition(
                        position: animation.drive(offsetTween),
                        child: child,
                      ),
                    );
                  },
                  child: _mode == _AuthMode.login
                      ? _buildLoginForm(context, isDark)
                      : _buildRegisterForm(context, isDark),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoginForm(BuildContext context, bool isDark) {
    return Column(
      key: const ValueKey('login-form'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _FieldLabel('Username', isDark: isDark),
        TextField(
          controller: _loginUserCtrl,
          textInputAction: TextInputAction.next,
          decoration: liquidInputDecoration(
            context,
            hint: 'soumyadip_chattopadhyay',
            prefixIcon: const Icon(Icons.person_outline_rounded, size: 18),
          ),
        ),
        const SizedBox(height: 14),
        _FieldLabel('Password', isDark: isDark),
        TextField(
          controller: _loginPassCtrl,
          obscureText: !_showLoginPwd,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _submitLogin(),
          decoration: liquidInputDecoration(
            context,
            hint: '••••••••',
            prefixIcon: const Icon(Icons.lock_outline_rounded, size: 18),
            suffixIcon: IconButton(
              onPressed: () => setState(() => _showLoginPwd = !_showLoginPwd),
              icon: Icon(
                _showLoginPwd
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                size: 18,
              ),
            ),
          ),
        ),
        const SizedBox(height: 20),
        _GradientSubmitButton(
          label: 'Login to PennyWise',
          loadingLabel: 'Signing In...',
          icon: Icons.login_rounded,
          loading: _submitting,
          onPressed: () => _submitLogin(),
        ),
        const SizedBox(height: 14),
        Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            const Text('New here? ',
                style: TextStyle(fontSize: 12, color: PennyColors.slateMuted)),
            GestureDetector(
              onTap: () => _switchMode(_AuthMode.register),
              child: const Text(
                'Create an account',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: PennyColors.emerald,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildRegisterForm(BuildContext context, bool isDark) {
    final pwd = _regPassCtrl.text;
    final conf = _confirmPassCtrl.text;
    final matched = conf.isNotEmpty && pwd.isNotEmpty && pwd == conf;
    final mismatched = conf.isNotEmpty && pwd != conf;

    return Column(
      key: const ValueKey('register-form'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _FieldLabel('First Name', isDark: isDark),
                  TextField(
                    controller: _firstNameCtrl,
                    textInputAction: TextInputAction.next,
                    textCapitalization: TextCapitalization.words,
                    decoration: liquidInputDecoration(context, hint: 'Soumyadip'),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _FieldLabel('Last Name', isDark: isDark),
                  TextField(
                    controller: _lastNameCtrl,
                    textInputAction: TextInputAction.next,
                    textCapitalization: TextCapitalization.words,
                    decoration: liquidInputDecoration(context, hint: 'Chattopadhyay'),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: _FieldLabel('Name to be shown in welcome page', isDark: isDark),
            ),
            if (_welcomeNameCtrl.text.trim().isNotEmpty)
              Flexible(
                child: Text(
                  '"Welcome back, ${_welcomeNameCtrl.text.trim()}"',
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: PennyColors.emerald,
                  ),
                ),
              ),
          ],
        ),
        TextField(
          controller: _welcomeNameCtrl,
          textInputAction: TextInputAction.next,
          textCapitalization: TextCapitalization.words,
          onChanged: (_) => setState(() {}),
          decoration: liquidInputDecoration(
            context,
            hint: 'Soumyadip Chattopadhyay',
            prefixIcon: const Icon(
              Icons.auto_awesome_rounded,
              size: 18,
              color: PennyColors.emerald,
            ),
          ),
        ),
        const SizedBox(height: 12),
        _FieldLabel('Username', isDark: isDark),
        TextField(
          controller: _regUserCtrl,
          textInputAction: TextInputAction.next,
          onChanged: (v) {
            final clean = v.replaceAll(RegExp(r'\s+'), '');
            if (clean != v) {
              _regUserCtrl.value = TextEditingValue(
                text: clean,
                selection: TextSelection.collapsed(offset: clean.length),
              );
            }
          },
          decoration: liquidInputDecoration(
            context,
            hint: 'soumyadip_chattopadhyay',
            prefixIcon: const Icon(Icons.person_outline_rounded, size: 18),
          ),
        ),
        const SizedBox(height: 12),
        _FieldLabel('Password', isDark: isDark),
        TextField(
          controller: _regPassCtrl,
          obscureText: !_showRegPwd,
          textInputAction: TextInputAction.next,
          onChanged: (_) => setState(() {}),
          decoration: liquidInputDecoration(
            context,
            hint: '••••••••',
            prefixIcon: const Icon(Icons.lock_outline_rounded, size: 18),
            suffixIcon: IconButton(
              onPressed: () => setState(() => _showRegPwd = !_showRegPwd),
              icon: Icon(
                _showRegPwd ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                size: 18,
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _FieldLabel('Confirm Password', isDark: isDark),
            if (matched)
              const Text(
                'Matched',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: PennyColors.emerald,
                ),
              ),
            if (mismatched)
              const Text(
                'Mismatch',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: PennyColors.rose,
                ),
              ),
          ],
        ),
        TextField(
          controller: _confirmPassCtrl,
          obscureText: !_showConfirmPwd,
          textInputAction: TextInputAction.done,
          onChanged: (_) => setState(() {}),
          onSubmitted: (_) => _submitRegister(),
          decoration: liquidInputDecoration(
            context,
            hint: '••••••••',
            prefixIcon: const Icon(Icons.lock_outline_rounded, size: 18),
            suffixIcon: IconButton(
              onPressed: () => setState(() => _showConfirmPwd = !_showConfirmPwd),
              icon: Icon(
                _showConfirmPwd
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                size: 18,
              ),
            ),
          ),
        ),
        const SizedBox(height: 18),
        _GradientSubmitButton(
          label: 'Create Account',
          loadingLabel: 'Creating Account...',
          icon: Icons.person_add_alt_1_rounded,
          loading: _submitting,
          onPressed: () => _submitRegister(),
        ),
        const SizedBox(height: 14),
        Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            const Text('Already have an account? ',
                style: TextStyle(fontSize: 12, color: PennyColors.slateMuted)),
            GestureDetector(
              onTap: () => _switchMode(_AuthMode.login),
              child: const Text(
                'Login instead',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: PennyColors.emerald,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _FieldLabel extends StatelessWidget {
  final String text;
  final bool isDark;
  const _FieldLabel(this.text, {required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: isDark ? const Color(0xFFCBD5E1) : const Color(0xFF334155),
        ),
      ),
    );
  }
}

class _GradientSubmitButton extends StatelessWidget {
  final String label;
  final String loadingLabel;
  final IconData icon;
  final bool loading;
  final VoidCallback onPressed;

  const _GradientSubmitButton({
    required this.label,
    required this.loadingLabel,
    required this.icon,
    required this.loading,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return BouncyTapWrapper(
      onTap: loading ? () {} : onPressed,
      child: Container(
        height: 48,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
            colors: loading
                ? [
                    PennyColors.emeraldDark.withValues(alpha: 0.65),
                    PennyColors.teal.withValues(alpha: 0.65),
                  ]
                : const [PennyColors.emeraldDark, PennyColors.teal],
          ),
          boxShadow: [
            BoxShadow(
              color: PennyColors.emerald.withValues(alpha: 0.30),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (loading) ...[
              const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                loadingLabel,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ] else ...[
              Icon(icon, color: Colors.white, size: 18),
              const SizedBox(width: 8),
              Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
