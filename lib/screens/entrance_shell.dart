import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../state/app_state.dart';
import '../theme/liquid_glass.dart';
import 'auth_screen.dart';
import 'main_scaffold.dart';

enum _EntranceStage { loading, expanding, done }

class EntranceShell extends StatefulWidget {
  const EntranceShell({super.key});

  @override
  State<EntranceShell> createState() => _EntranceShellState();
}

class _EntranceShellState extends State<EntranceShell>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  _EntranceStage _stage = _EntranceStage.done;
  String? _lastUserId;
  int _lastIntroTrigger = -1;

  late final AnimationController _loadCtrl;
  late final AnimationController _portalCtrl;
  late final Animation<double> _portalCurve;

  // Floating toast feedback
  String? _toastText;
  bool _toastIsError = false;
  int _toastNonce = 0;

  // Single-circle theme transition state
  final _themeBoundaryKey = GlobalKey();
  Offset? _themeOrigin;
  bool _themeTargetDark = false;
  int _themeNonce = 0;
  ui.Image? _outgoingThemeSnapshot;
  bool _isThemeTransitioning = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1900),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed &&
            _stage == _EntranceStage.loading) {
          _startCircleExpansion();
        }
      });

    _portalCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 950),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed &&
            _stage == _EntranceStage.expanding) {
          _finishIntro();
        }
      });

    _portalCurve = CurvedAnimation(
      parent: _portalCtrl,
      curve: const Cubic(0.32, 0.9, 0.4, 1.0),
    );
  }

  void _startLoadingIntro() {
    _portalCtrl.reset();
    _stage = _EntranceStage.loading;
    _loadCtrl.forward(from: 0);
  }

  void _startCircleExpansion() {
    if (!mounted) return;
    setState(() {
      _stage = _EntranceStage.expanding;
    });
    _portalCtrl.forward(from: 0);
  }

  void _finishIntro() {
    if (!mounted) return;
    final state = context.read<AppState>();
    state.shouldPlayWelcomeOnStart = false;
    setState(() {
      _stage = _EntranceStage.done;
    });
  }

  void _handleSkip() {
    if (_stage == _EntranceStage.loading) {
      _loadCtrl.stop();
      _loadCtrl.value = 1.0;
      _startCircleExpansion();
    } else if (_stage == _EntranceStage.expanding) {
      _portalCtrl.stop();
      _finishIntro();
    }
  }

  void _showToast(String msg, {bool isError = false}) {
    final nonce = ++_toastNonce;
    setState(() {
      _toastText = msg;
      _toastIsError = isError;
    });
    Future<void>.delayed(const Duration(seconds: 3), () {
      if (mounted && _toastNonce == nonce) {
        setState(() => _toastText = null);
      }
    });
  }

  void _disposeThemeSnapshot() {
    _outgoingThemeSnapshot?.dispose();
    _outgoingThemeSnapshot = null;
  }

  Future<void> _handleRadialThemeTransition(
    Offset? origin,
    bool nextDark,
    VoidCallback applyTheme,
  ) async {
    if (_isThemeTransitioning) return;
    _isThemeTransitioning = true;

    ui.Image? captured;
    try {
      final boundary = _themeBoundaryKey.currentContext?.findRenderObject()
          as RenderRepaintBoundary?;
      if (boundary != null && !boundary.debugNeedsPaint && mounted) {
        final dpr = math.min(MediaQuery.devicePixelRatioOf(context), 1.75);
        captured = await boundary.toImage(pixelRatio: dpr);
      }
    } catch (_) {
      captured = null;
    }

    if (!mounted) {
      captured?.dispose();
      _isThemeTransitioning = false;
      return;
    }

    _disposeThemeSnapshot();
    final size = MediaQuery.sizeOf(context);
    setState(() {
      _outgoingThemeSnapshot = captured;
      _themeOrigin = origin ?? Offset(size.width / 2, size.height / 2);
      _themeTargetDark = nextDark;
      _themeNonce++;
    });
    applyTheme();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState lifecycleState) {
    if (lifecycleState == AppLifecycleState.resumed && mounted) {
      unawaited(context.read<AppState>().syncPendingChangesIfOnline(showToast: true));
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _disposeThemeSnapshot();
    _loadCtrl.dispose();
    _portalCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();

    // Attach callbacks once available
    state.onToast = _showToast;
    state.onThemeRadialTransition = _handleRadialThemeTransition;

    if (!state.isInitialized) {
      return const Scaffold(
        backgroundColor: PennyColors.welcomeCanvas,
        body: SizedBox.expand(),
      );
    }

    // Trigger welcome intro when user logs in or app starts with saved session or replay requested
    final uid = state.currentUser?.id;
    if (uid == null) {
      _lastUserId = null;
      _lastIntroTrigger = -1;
      _stage = _EntranceStage.done;
    } else if (uid != _lastUserId || state.introTrigger != _lastIntroTrigger) {
      _lastUserId = uid;
      _lastIntroTrigger = state.introTrigger;
      if (state.shouldPlayWelcomeOnStart) {
        _stage = _EntranceStage.loading;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && state.currentUser?.id == uid) {
            setState(() => _startLoadingIntro());
          }
        });
      }
    }

    Widget bodyContent;
    if (state.currentUser == null) {
      bodyContent = const AuthScreen();
    } else {
      bodyContent = _buildLoggedInExperience(context, state);
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        RepaintBoundary(
          key: _themeBoundaryKey,
          child: bodyContent,
        ),
        ThemeRadialPortalOverlay(
          origin: _themeOrigin,
          targetDark: _themeTargetDark,
          triggerCount: _themeNonce,
          outgoingSnapshot: _outgoingThemeSnapshot,
          onTransitionComplete: () {
            if (!mounted) return;
            setState(() {
              _disposeThemeSnapshot();
              _isThemeTransitioning = false;
            });
          },
        ),
        if (_toastText != null)
          Positioned(
            top: MediaQuery.paddingOf(context).top + 12,
            left: 20,
            right: 20,
            child: IgnorePointer(
              child: Center(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: BackdropFilter(
                    filter: ui.ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      decoration: BoxDecoration(
                        color: (_toastIsError ? PennyColors.rose : const Color(0xFF0F172A))
                            .withValues(alpha: 0.90),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.16),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.28),
                            blurRadius: 16,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            _toastIsError
                                ? Icons.error_outline_rounded
                                : Icons.check_circle_rounded,
                            color: _toastIsError ? Colors.white : PennyColors.emerald,
                            size: 16,
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              _toastText!,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                decoration: TextDecoration.none,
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
          ),
      ],
    );
  }

  Widget _buildLoggedInExperience(BuildContext context, AppState state) {
    final size = MediaQuery.sizeOf(context);
    final center = Offset(size.width / 2, size.height / 2);
    final maxRadius =
        math.sqrt(center.dx * center.dx + center.dy * center.dy) * 1.15;

    final welcomeName = state.currentUser?.welcomeName.isNotEmpty == true
        ? state.currentUser!.welcomeName
        : state.settings.userName;

    return Stack(
      fit: StackFit.expand,
      children: [
        // 1. Welcome Canvas (visible behind the expanding circle, unmounted once done)
        if (_stage != _EntranceStage.done)
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _handleSkip,
            child: Scaffold(
              backgroundColor: PennyColors.welcomeCanvas,
              body: Stack(
                fit: StackFit.expand,
                children: [
                  Positioned(
                    top: size.height * 0.12,
                    left: size.width * 0.1,
                    child: Container(
                      width: 280,
                      height: 280,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            PennyColors.emerald.withValues(alpha: 0.20),
                            PennyColors.emerald.withValues(alpha: 0.0),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: -60,
                    right: -60,
                    child: Container(
                      width: 260,
                      height: 260,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            PennyColors.teal.withValues(alpha: 0.16),
                            PennyColors.teal.withValues(alpha: 0.0),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Center(
                    child: AnimatedOpacity(
                      opacity: _stage == _EntranceStage.expanding ? 0.0 : 1.0,
                      duration: const Duration(milliseconds: 350),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 28),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // Line 1: Welcome back
                            const Text(
                              'Welcome back',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Color(0xFFCBD5E1),
                                fontSize: 28,
                                fontWeight: FontWeight.w300,
                                letterSpacing: -0.5,
                              ),
                            ),
                            const SizedBox(height: 6),
                            // Line 2: {welcomeName}
                            ShaderMask(
                              shaderCallback: (bounds) => const LinearGradient(
                                colors: [
                                  Color(0xFF34D399),
                                  Color(0xFF5EEAD4),
                                  PennyColors.emerald,
                                ],
                              ).createShader(bounds),
                              child: Text(
                                welcomeName,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 48,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: -1.2,
                                  height: 1.1,
                                ),
                              ),
                            ),
                            const SizedBox(height: 34),
                            // Sleek glowing loading bar
                            AnimatedBuilder(
                              animation: _loadCtrl,
                              builder: (context, _) {
                                final pct = _loadCtrl.value.clamp(0.0, 1.0);
                                return Column(
                                  children: [
                                    Container(
                                      width: 220,
                                      height: 6,
                                      decoration: BoxDecoration(
                                        color: Colors.white.withValues(alpha: 0.12),
                                        borderRadius: BorderRadius.circular(999),
                                        border: Border.all(
                                          color: Colors.white.withValues(alpha: 0.12),
                                        ),
                                      ),
                                      alignment: Alignment.centerLeft,
                                      child: FractionallySizedBox(
                                        widthFactor: pct,
                                        child: Container(
                                          decoration: BoxDecoration(
                                            borderRadius: BorderRadius.circular(999),
                                            gradient: const LinearGradient(
                                              colors: [
                                                Color(0xFF34D399),
                                                Color(0xFF5EEAD4),
                                                PennyColors.cyan,
                                              ],
                                            ),
                                            boxShadow: [
                                              BoxShadow(
                                                color: const Color(0xFF34D399)
                                                    .withValues(alpha: 0.85),
                                                blurRadius: 12,
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    Container(
                                      width: 6,
                                      height: 6,
                                      decoration: const BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: Color(0xFF34D399),
                                      ),
                                    ),
                                  ],
                                );
                              },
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

        // 2. Main Application Container revealed by ONLY ONE expanding center circle!
        if (_stage == _EntranceStage.done)
          const MainScaffold()
        else if (_stage == _EntranceStage.expanding)
          AnimatedBuilder(
            animation: _portalCurve,
            builder: (context, child) {
              return ClipPath(
                clipper: CirclePortalClipper(
                  center: center,
                  radius: _portalCurve.value * maxRadius,
                ),
                child: child,
              );
            },
            child: const MainScaffold(),
          ),

        // 3. First-time user onboarding dialog (Explore with Sample Data vs Start Fresh)
        if (_stage == _EntranceStage.done && !state.settings.hasCompletedOnboarding)
          _OnboardingChoiceModal(state: state),
      ],
    );
  }
}

class _OnboardingChoiceModal extends StatelessWidget {
  final AppState state;
  const _OnboardingChoiceModal({required this.state});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final name = state.currentUser?.welcomeName ?? state.settings.userName;
    final uname = state.currentUser?.username ?? 'user';

    return Container(
      color: Colors.black.withValues(alpha: 0.68),
      padding: const EdgeInsets.all(20),
      alignment: Alignment.center,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: LiquidGlassCard(
          padding: const EdgeInsets.all(22),
          borderRadius: BorderRadius.circular(28),
          child: Material(
            color: Colors.transparent,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    gradient: const LinearGradient(
                      colors: [PennyColors.emeraldDark, PennyColors.teal],
                    ),
                  ),
                  child: const Icon(
                    Icons.account_balance_wallet_rounded,
                    color: Colors.white,
                    size: 28,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Welcome to PennyWise, $name',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    color: isDark ? Colors.white : PennyColors.lightText,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Your workspace (@$uname) is ready. Choose how you want to initialize your ledger.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 12, color: PennyColors.slateMuted),
                ),
                const SizedBox(height: 18),
                BouncyTapWrapper(
                  onTap: () {
                    state.loadDemoData(silent: true);
                    state.updateSettings(
                      state.settings.copyWith(hasCompletedOnboarding: true),
                      silentToast: true,
                    );
                  },
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(18),
                      color: PennyColors.emerald.withValues(alpha: 0.14),
                      border: Border.all(
                        color: PennyColors.emerald.withValues(alpha: 0.45),
                        width: 1.5,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.auto_awesome_rounded,
                                color: PennyColors.emerald, size: 18),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                'Explore with Sample Data',
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 14,
                                  color: isDark ? Colors.white : PennyColors.lightText,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Preloaded with realistic transactions, budgets, and smart insights.',
                          style: TextStyle(fontSize: 11.5, color: PennyColors.slateMuted),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                BouncyTapWrapper(
                  onTap: () {
                    state.clearAllData(silent: true);
                    state.updateSettings(
                      state.settings.copyWith(hasCompletedOnboarding: true),
                      silentToast: true,
                    );
                  },
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(18),
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.06)
                          : Colors.black.withValues(alpha: 0.04),
                      border: Border.all(
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.12)
                            : Colors.black.withValues(alpha: 0.10),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.add_circle_outline_rounded,
                                color: isDark ? Colors.white70 : Colors.black87,
                                size: 18),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                'Start Fresh',
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 14,
                                  color: isDark ? Colors.white : PennyColors.lightText,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Begin with an empty ledger and log your own income and expenses.',
                          style: TextStyle(fontSize: 11.5, color: PennyColors.slateMuted),
                        ),
                      ],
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
