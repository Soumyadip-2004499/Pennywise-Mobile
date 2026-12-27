import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/liquid_glass.dart';
import '../widgets/alerts_sheet.dart';
import '../widgets/custom_date_sheet.dart';
import '../widgets/transaction_sheet.dart';
import 'analytics_screen.dart';
import 'budgets_screen.dart';
import 'categories_screen.dart';
import 'overview_screen.dart';
import 'settings_screen.dart';
import 'transactions_screen.dart';

class MainScaffold extends StatefulWidget {
  const MainScaffold({super.key});

  @override
  State<MainScaffold> createState() => _MainScaffoldState();
}

class _MainScaffoldState extends State<MainScaffold>
    with SingleTickerProviderStateMixin {
  // Operational tabs: 0=Overview, 1=Transactions, 2=Budgets, 3=Analytics, 4=Categories, 5=Settings
  int _activeIndex = 0;
  int? _prevIndex;
  bool _sidebarCollapsed = false;

  final _themeBtnKey = GlobalKey();
  final _bodyKey = GlobalKey();
  final List<GlobalKey> _bottomNavKeys = List.generate(5, (_) => GlobalKey());

  late final AnimationController _tabCtrl;
  late final Animation<double> _tabCurve;
  Offset? _tabRevealOrigin;

  @override
  void initState() {
    super.initState();
    _tabCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed && mounted) {
          setState(() {
            _prevIndex = null;
          });
        }
      });
    _tabCurve = CurvedAnimation(parent: _tabCtrl, curve: kPennySpringCurve);
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  String get _pageTitle {
    switch (_activeIndex) {
      case 0:
        return 'Overview';
      case 1:
        return 'Transactions';
      case 2:
        return 'Budgets';
      case 3:
        return 'Analytics';
      case 4:
        return 'Categories';
      case 5:
        return 'Settings';
      default:
        return 'PennyWise';
    }
  }

  Offset? _localBodyOriginFromKey(GlobalKey? key) {
    final bodyBox = _bodyKey.currentContext?.findRenderObject() as RenderBox?;
    if (bodyBox == null || !bodyBox.hasSize) return null;
    final btnBox = key?.currentContext?.findRenderObject() as RenderBox?;
    if (btnBox == null || !btnBox.hasSize) {
      return Offset(bodyBox.size.width / 2, bodyBox.size.height);
    }
    final btnGlobal = btnBox.localToGlobal(btnBox.size.center(Offset.zero));
    final local = bodyBox.globalToLocal(btnGlobal);
    return Offset(
      local.dx.clamp(12.0, bodyBox.size.width - 12.0),
      local.dy.clamp(0.0, bodyBox.size.height + 24.0),
    );
  }

  void _navigateTo(int index, {GlobalKey? originKey}) {
    if (index == _activeIndex) return;
    HapticFeedback.selectionClick();
    final origin = _localBodyOriginFromKey(originKey);
    setState(() {
      _prevIndex = _activeIndex;
      _activeIndex = index;
      _tabRevealOrigin = origin;
    });
    _tabCtrl.forward(from: 0);
  }

  void _openAddTransaction([TransactionModel? existing]) {
    HapticFeedback.mediumImpact();
    showPennySmoothSheet<void>(
      context: context,
      builder: (_) => TransactionSheet(editingTransaction: existing),
    );
  }

  void _openMoreSheet(BuildContext context) {
    final state = context.read<AppState>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final themeTileKey = GlobalKey();
    HapticFeedback.selectionClick();

    showPennySmoothSheet<void>(
      context: context,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        child: LiquidGlassCard(
          enableBlur: true,
          borderRadius: BorderRadius.circular(28),
          padding: const EdgeInsets.all(18),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'More Options & Actions',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: isDark ? Colors.white : PennyColors.lightText,
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(ctx),
                      icon: const Icon(Icons.close_rounded, size: 20),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                GridView.count(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisCount: 2,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                  childAspectRatio: 2.35,
                  children: [
                    _MoreTile(
                      icon: Icons.local_offer_rounded,
                      iconColor: Colors.purple,
                      title: 'Categories',
                      subtitle: 'Manage tags',
                      onTap: () {
                        Navigator.pop(ctx);
                        _navigateTo(4, originKey: _bottomNavKeys[4]);
                      },
                    ),
                    _MoreTile(
                      icon: Icons.settings_rounded,
                      iconColor: PennyColors.slateMuted,
                      title: 'Settings',
                      subtitle: 'Cloud & prefs',
                      onTap: () {
                        Navigator.pop(ctx);
                        _navigateTo(5, originKey: _bottomNavKeys[4]);
                      },
                    ),
                    _MoreTile(
                      icon: Icons.auto_awesome_rounded,
                      iconColor: PennyColors.emerald,
                      title: 'Welcome Screen',
                      subtitle: 'Replay intro',
                      onTap: () {
                        Navigator.pop(ctx);
                        state.replayIntro();
                      },
                    ),
                    _MoreTile(
                      key: themeTileKey,
                      icon: isDark ? Icons.wb_sunny_rounded : Icons.nightlight_round,
                      iconColor: isDark ? PennyColors.amber : PennyColors.indigo,
                      title: isDark ? 'Light Mode' : 'Dark Mode',
                      subtitle: 'Switch theme',
                      onTap: () {
                        final box = themeTileKey.currentContext?.findRenderObject()
                            as RenderBox?;
                        final origin = box?.localToGlobal(
                          box.size.center(Offset.zero),
                        );
                        Navigator.pop(ctx);
                        state.toggleTheme(context, tapOrigin: origin);
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                BouncyTapWrapper(
                  onTap: () {
                    Navigator.pop(ctx);
                    state.logout();
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(
                      color: PennyColors.rose.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: PennyColors.rose.withValues(alpha: 0.25),
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: PennyColors.rose.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: const Icon(Icons.logout_rounded,
                              color: PennyColors.rose, size: 18),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Log Out / Switch Account',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                  color: PennyColors.rose,
                                ),
                              ),
                              Text(
                                'Signed in as @${state.currentUser?.username ?? 'user'}',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: PennyColors.slateMuted,
                                ),
                              ),
                            ],
                          ),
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

  Widget _buildOriginTransitionBody() {
    final screens = <Widget>[
      OverviewScreen(
        onOpenTransactions: () => _navigateTo(1, originKey: _bottomNavKeys[1]),
        onOpenBudgets: () => _navigateTo(2, originKey: _bottomNavKeys[2]),
        onOpenAnalytics: () => _navigateTo(3, originKey: _bottomNavKeys[3]),
        onEditTransaction: (tx) => _openAddTransaction(tx),
      ),
      TransactionsScreen(
        onEditTransaction: (tx) => _openAddTransaction(tx),
        onAddTransaction: () => _openAddTransaction(),
      ),
      const BudgetsScreen(),
      const AnalyticsScreen(),
      const CategoriesScreen(),
      const SettingsScreen(),
    ];

    return Container(
      key: _bodyKey,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final w = constraints.maxWidth;
          final h = constraints.maxHeight;
          final origin = _tabRevealOrigin ?? Offset(w / 2, h);
          final dx = math.max(origin.dx, w - origin.dx);
          final dy = math.max(origin.dy, h - origin.dy);
          final maxRadius = math.sqrt(dx * dx + dy * dy) * 1.05;
          final isAnimating = _prevIndex != null && _tabCtrl.isAnimating;

          return Stack(
            fit: StackFit.expand,
            children: List.generate(screens.length, (i) {
              final cachedScreen = RepaintBoundary(child: screens[i]);
              final isCurrent = i == _activeIndex;
              final isOutgoing = isAnimating && i == _prevIndex;

              if (!isCurrent && !isOutgoing) {
                return Offstage(offstage: true, child: cachedScreen);
              }

              if (isOutgoing) {
                return IgnorePointer(
                  child: AnimatedBuilder(
                    animation: _tabCurve,
                    builder: (context, child) => Opacity(
                      opacity: 1.0 - (_tabCurve.value * 0.14),
                      child: child,
                    ),
                    child: cachedScreen,
                  ),
                );
              }

              if (!isAnimating) {
                return cachedScreen;
              }

              return AnimatedBuilder(
                animation: _tabCurve,
                builder: (context, child) {
                  final radius = _tabCurve.value * maxRadius;
                  return ClipPath(
                    clipper: CirclePortalClipper(center: origin, radius: radius),
                    child: Transform.translate(
                      offset: Offset(0, (1.0 - _tabCurve.value) * 16),
                      child: child,
                    ),
                  );
                },
                child: cachedScreen,
              );
            }),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final screenW = MediaQuery.sizeOf(context).width;
    final isTabletOrDesktop = screenW >= 780;

    return AmbientMeshBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        extendBody: true,
        body: SafeArea(
          bottom: false,
          child: Row(
            children: [
              if (isTabletOrDesktop) _buildSidebar(state, isDark),
              Expanded(
                child: Column(
                  children: [
                    _buildTopBar(context, state, isDark, isTabletOrDesktop),
                    Expanded(child: _buildOriginTransitionBody()),
                  ],
                ),
              ),
            ],
          ),
        ),
        bottomNavigationBar: isTabletOrDesktop
            ? null
            : _buildMobileBottomNav(context, isDark),
      ),
    );
  }

  Widget _buildTopBar(
    BuildContext context,
    AppState state,
    bool isDark,
    bool isTablet,
  ) {
    const periods = [
      TimePeriod.p7d,
      TimePeriod.thisMonth,
      TimePeriod.lastMonth,
      TimePeriod.p3m,
      TimePeriod.thisYear,
      TimePeriod.all,
      TimePeriod.custom,
    ];

    return RepaintBoundary(
      child: ClipRect(
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: Container(
            decoration: BoxDecoration(
              color: (isDark ? const Color(0xFF0C1220) : Colors.white)
                  .withValues(alpha: 0.78),
              border: Border(
                bottom: BorderSide(
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.08)
                      : const Color(0xFFE2E8F0).withValues(alpha: 0.7),
                ),
              ),
            ),
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    if (!isTablet) ...[
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(11),
                          gradient: const LinearGradient(
                            colors: [PennyColors.emeraldDark, PennyColors.teal],
                          ),
                        ),
                        child: const Icon(
                          Icons.account_balance_wallet_rounded,
                          color: Colors.white,
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: 10),
                    ],
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              if (!isTablet)
                                RichText(
                                  text: TextSpan(
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w900,
                                      color: isDark ? Colors.white : PennyColors.lightText,
                                    ),
                                    children: const [
                                      TextSpan(text: 'Penny'),
                                      TextSpan(
                                        text: 'Wise',
                                        style: TextStyle(color: PennyColors.emerald),
                                      ),
                                    ],
                                  ),
                                )
                              else
                                AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 280),
                                  child: Text(
                                    _pageTitle,
                                    key: ValueKey(_pageTitle),
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w900,
                                      color: isDark ? Colors.white : PennyColors.lightText,
                                    ),
                                  ),
                                ),
                              const SizedBox(width: 8),
                              Container(
                                width: 6,
                                height: 6,
                                decoration: const BoxDecoration(
                                  color: PennyColors.emerald,
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ],
                          ),
                          if (!isTablet)
                            AnimatedSwitcher(
                              duration: const Duration(milliseconds: 260),
                              transitionBuilder: (child, anim) => FadeTransition(
                                opacity: anim,
                                child: SlideTransition(
                                  position: Tween<Offset>(
                                    begin: const Offset(0, 0.25),
                                    end: Offset.zero,
                                  ).animate(anim),
                                  child: child,
                                ),
                              ),
                              child: Align(
                                key: ValueKey(_pageTitle),
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  _pageTitle,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: PennyColors.emerald,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),

                    // Alerts Bell
                    BouncyTapWrapper(
                      onTap: () => showPennySmoothSheet<void>(
                        context: context,
                        builder: (_) => const AlertsSheet(),
                      ),
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          LiquidGlassPill(
                            padding: const EdgeInsets.all(8),
                            borderRadius: BorderRadius.circular(12),
                            child: Icon(
                              Icons.notifications_none_rounded,
                              size: 18,
                              color: isDark ? Colors.white70 : Colors.black87,
                            ),
                          ),
                          if (state.unreadAlertsCount > 0)
                            Positioned(
                              top: -4,
                              right: -4,
                              child: Container(
                                width: 17,
                                height: 17,
                                alignment: Alignment.center,
                                decoration: const BoxDecoration(
                                  color: PennyColors.rose,
                                  shape: BoxShape.circle,
                                ),
                                child: Text(
                                  '${state.unreadAlertsCount}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 9,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),

                    // Theme Toggle with smooth radial single-circle reveal
                    BouncyTapWrapper(
                      onTap: () {
                        final box =
                            _themeBtnKey.currentContext?.findRenderObject() as RenderBox?;
                        final origin =
                            box?.localToGlobal(box.size.center(Offset.zero));
                        state.toggleTheme(context, tapOrigin: origin);
                      },
                      child: LiquidGlassPill(
                        key: _themeBtnKey,
                        padding: const EdgeInsets.all(8),
                        borderRadius: BorderRadius.circular(12),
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
                            size: 18,
                            color: isDark ? PennyColors.amber : PennyColors.indigo,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),

                    // Quick + Add CTA
                    BouncyTapWrapper(
                      onTap: () => _openAddTransaction(),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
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
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.add_rounded, color: Colors.white, size: 16),
                            SizedBox(width: 4),
                            Text(
                              'Add',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                // Swipeable Time Period Filter Chips
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  child: LiquidGlassPill(
                    padding: const EdgeInsets.all(4),
                    borderRadius: BorderRadius.circular(16),
                    child: Row(
                      children: periods.map((p) {
                        final selected = state.selectedPeriod == p;
                        return BouncyTapWrapper(
                          onTap: () {
                            if (p == TimePeriod.custom) {
                              showPennySmoothSheet<void>(
                                context: context,
                                builder: (_) => const CustomDateSheet(),
                              );
                            } else {
                              state.setPeriod(p);
                            }
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 280),
                            curve: kPennySpringCurve,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              color: selected
                                  ? (isDark
                                      ? PennyColors.emerald.withValues(alpha: 0.22)
                                      : Colors.white)
                                  : Colors.transparent,
                              border: selected
                                  ? Border.all(
                                      color: PennyColors.emerald.withValues(alpha: 0.45),
                                    )
                                  : null,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (p == TimePeriod.custom) ...[
                                  Icon(
                                    Icons.calendar_today_rounded,
                                    size: 12,
                                    color: selected
                                        ? PennyColors.emerald
                                        : PennyColors.slateMuted,
                                  ),
                                  const SizedBox(width: 4),
                                ],
                                Text(
                                  p.label,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight:
                                        selected ? FontWeight.w800 : FontWeight.w600,
                                    color: selected
                                        ? PennyColors.emerald
                                        : (isDark
                                            ? const Color(0xFF94A3B8)
                                            : const Color(0xFF475569)),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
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

  Widget _buildSidebar(AppState state, bool isDark) {
    final navItems = [
      (label: 'Overview', icon: Icons.dashboard_rounded, index: 0),
      (label: 'Transactions', icon: Icons.receipt_long_rounded, index: 1),
      (label: 'Budgets', icon: Icons.tune_rounded, index: 2),
      (label: 'Analytics', icon: Icons.pie_chart_rounded, index: 3),
      (label: 'Categories', icon: Icons.local_offer_rounded, index: 4),
      (label: 'Settings', icon: Icons.settings_rounded, index: 5),
    ];

    return AnimatedContainer(
      duration: const Duration(milliseconds: 340),
      curve: kPennySpringCurve,
      width: _sidebarCollapsed ? 78 : 236,
      decoration: BoxDecoration(
        color: (isDark ? const Color(0xFF0C1220) : Colors.white)
            .withValues(alpha: 0.80),
        border: Border(
          right: BorderSide(
            color: isDark
                ? Colors.white.withValues(alpha: 0.08)
                : const Color(0xFFE2E8F0),
          ),
        ),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              mainAxisAlignment: _sidebarCollapsed
                  ? MainAxisAlignment.center
                  : MainAxisAlignment.spaceBetween,
              children: [
                GestureDetector(
                  onTap: _sidebarCollapsed
                      ? () => setState(() => _sidebarCollapsed = false)
                      : null,
                  child: Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      gradient: const LinearGradient(
                        colors: [PennyColors.emeraldDark, PennyColors.teal],
                      ),
                    ),
                    child: const Icon(
                      Icons.account_balance_wallet_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                ),
                if (!_sidebarCollapsed) ...[
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'PennyWise',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        color: isDark ? Colors.white : PennyColors.lightText,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () =>
                        setState(() => _sidebarCollapsed = !_sidebarCollapsed),
                    icon: const Icon(Icons.chevron_left_rounded),
                  ),
                ],
              ],
            ),
          ),
          if (_sidebarCollapsed)
            IconButton(
              onPressed: () => setState(() => _sidebarCollapsed = false),
              icon: const Icon(Icons.chevron_right_rounded),
            ),
          const SizedBox(height: 8),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              children: navItems.map((item) {
                final active = _activeIndex == item.index;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: BouncyTapWrapper(
                    onTap: () => _navigateTo(item.index),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 280),
                      curve: kPennySpringCurve,
                      height: 44,
                      padding: EdgeInsets.symmetric(
                        horizontal: _sidebarCollapsed ? 0 : 14,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        gradient: active
                            ? const LinearGradient(
                                colors: [PennyColors.emeraldDark, PennyColors.teal],
                              )
                            : null,
                      ),
                      child: Row(
                        mainAxisAlignment: _sidebarCollapsed
                            ? MainAxisAlignment.center
                            : MainAxisAlignment.start,
                        children: [
                          Icon(
                            item.icon,
                            size: 20,
                            color: active ? Colors.white : PennyColors.slateMuted,
                          ),
                          if (!_sidebarCollapsed) ...[
                            const SizedBox(width: 12),
                            Text(
                              item.label,
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                                color: active
                                    ? Colors.white
                                    : (isDark ? Colors.white70 : Colors.black87),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: LiquidGlassCard(
              padding: const EdgeInsets.all(10),
              borderRadius: BorderRadius.circular(18),
              child: Row(
                mainAxisAlignment: _sidebarCollapsed
                    ? MainAxisAlignment.center
                    : MainAxisAlignment.spaceBetween,
                children: [
                  CircleAvatar(
                    radius: 16,
                    backgroundColor: PennyColors.emeraldDark,
                    child: Text(
                      state.currentUser?.initials ?? 'PW',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  if (!_sidebarCollapsed) ...[
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            state.currentUser?.welcomeName ?? state.settings.userName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            '@${state.currentUser?.username ?? ''}',
                            style: const TextStyle(
                              fontSize: 10,
                              color: PennyColors.emerald,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: state.logout,
                      icon: const Icon(Icons.logout_rounded,
                          size: 18, color: PennyColors.rose),
                      tooltip: 'Log Out',
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMobileBottomNav(BuildContext context, bool isDark) {
    final bottomPad = MediaQuery.paddingOf(context).bottom;
    return RepaintBoundary(
      child: ClipRect(
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: Container(
            padding: EdgeInsets.fromLTRB(8, 8, 8, bottomPad > 0 ? bottomPad : 10),
            decoration: BoxDecoration(
              color: (isDark ? const Color(0xFF0C1220) : Colors.white)
                  .withValues(alpha: 0.84),
              border: Border(
                top: BorderSide(
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.10)
                      : const Color(0xFFE2E8F0),
                ),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _NavItem(
                    key: _bottomNavKeys[0],
                    icon: Icons.dashboard_rounded,
                    label: 'Overview',
                    active: _activeIndex == 0,
                    onTap: () => _navigateTo(0, originKey: _bottomNavKeys[0]),
                  ),
                ),
                Expanded(
                  child: _NavItem(
                    key: _bottomNavKeys[1],
                    icon: Icons.receipt_long_rounded,
                    label: 'Ledger',
                    active: _activeIndex == 1,
                    onTap: () => _navigateTo(1, originKey: _bottomNavKeys[1]),
                  ),
                ),
                // Elevated Center + Action Button
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Transform.translate(
                    offset: const Offset(0, -14),
                    child: BouncyTapWrapper(
                      onTap: () => _openAddTransaction(),
                      child: Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: const LinearGradient(
                            begin: Alignment.bottomLeft,
                            end: Alignment.topRight,
                            colors: [PennyColors.emeraldDark, PennyColors.teal],
                          ),
                          border: Border.all(
                            color: isDark ? PennyColors.welcomeCanvas : Colors.white,
                            width: 2.5,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: PennyColors.emerald.withValues(alpha: 0.40),
                              blurRadius: 16,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: const Icon(Icons.add_rounded, color: Colors.white, size: 28),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: _NavItem(
                    key: _bottomNavKeys[2],
                    icon: Icons.tune_rounded,
                    label: 'Budgets',
                    active: _activeIndex == 2,
                    onTap: () => _navigateTo(2, originKey: _bottomNavKeys[2]),
                  ),
                ),
                Expanded(
                  child: _NavItem(
                    key: _bottomNavKeys[3],
                    icon: Icons.pie_chart_rounded,
                    label: 'Analytics',
                    active: _activeIndex == 3,
                    onTap: () => _navigateTo(3, originKey: _bottomNavKeys[3]),
                  ),
                ),
                Expanded(
                  child: _NavItem(
                    key: _bottomNavKeys[4],
                    icon: Icons.menu_rounded,
                    label: 'More',
                    active: _activeIndex == 4 || _activeIndex == 5,
                    onTap: () => _openMoreSheet(context),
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

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _NavItem({
    super.key,
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final color = active
        ? PennyColors.emerald
        : (isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B));
    return BouncyTapWrapper(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: kPennySpringCurve,
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 5),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          color: active
              ? PennyColors.emerald.withValues(alpha: isDark ? 0.14 : 0.11)
              : Colors.transparent,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedScale(
              scale: active ? 1.12 : 1.0,
              duration: const Duration(milliseconds: 280),
              curve: kPennySpringCurve,
              child: Icon(icon, color: color, size: 21),
            ),
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                maxLines: 1,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                  color: color,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MoreTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _MoreTile({
    super.key,
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return BouncyTapWrapper(
      onTap: onTap,
      child: LiquidGlassPill(
        padding: const EdgeInsets.all(10),
        borderRadius: BorderRadius.circular(18),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: iconColor, size: 17),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: isDark ? Colors.white : PennyColors.lightText,
                    ),
                  ),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 10,
                      color: PennyColors.slateMuted,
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
