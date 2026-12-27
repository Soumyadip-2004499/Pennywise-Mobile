import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../constants/default_data.dart';
import '../models/models.dart';
import '../services/auth_crypto.dart';
import '../services/financial_engine.dart';
import '../services/formatters.dart';
import '../services/supabase_service.dart';

class AppState extends ChangeNotifier {
  static const _authUserKey = 'pennywise_v1_auth_user';
  static const _globalSettingsKey = 'pennywise_v1_settings';

  final bool enableAutoSyncTimer;
  AppState({this.enableAutoSyncTimer = true});

  final SupabaseService supabaseService = SupabaseService();
  late SharedPreferences _prefs;

  bool isInitialized = false;
  AuthUser? currentUser;

  List<TransactionModel> transactions = [];
  List<CategoryModel> categories = allDefaultCategories;
  List<BudgetModel> budgets = [];
  AppSettings settings = const AppSettings();
  List<BudgetAlert> alerts = [];

  bool hasPendingSync = false;
  final Set<String> _pendingDelTx = {};
  final Set<String> _pendingDelBg = {};
  final Set<String> _pendingDelCat = {};
  bool _isSyncingCloud = false;
  Timer? _autoSyncTimer;

  TimePeriod selectedPeriod = TimePeriod.thisMonth;
  DateTime customStart = DateTime(DateTime.now().year, DateTime.now().month, 1);
  DateTime customEnd = DateTime.now();

  // Entrance & Theme animation coordinators
  int introTrigger = 0;
  bool shouldPlayWelcomeOnStart = false;
  Future<void> Function(
    Offset? origin,
    bool nextDark,
    VoidCallback applyTheme,
  )? onThemeRadialTransition;
  void Function(String msg, {bool isError})? onToast;

  // Derived getters
  List<TransactionModel> get filteredTransactions {
    if (selectedPeriod == TimePeriod.all) return transactions;
    final interval = getDateIntervalForPeriod(
      selectedPeriod,
      customStart: customStart,
      customEnd: customEnd,
    );
    return filterTransactionsByInterval(transactions, interval);
  }

  FinancialSummary get summary => calculateSummaryMetrics(
        transactions,
        selectedPeriod,
        customStart: customStart,
        customEnd: customEnd,
      );

  List<CategorySpending> get categoryBreakdown =>
      getCategoryExpenseBreakdown(filteredTransactions, categories);

  List<BudgetUtilization> get budgetUtilizations =>
      calculateBudgetUtilization(budgets, transactions, categories);

  List<SmartInsight> get smartInsights => generateSmartInsights(
        transactions,
        budgets,
        categories,
        currencyCode: settings.currency,
        currencySymbol: settings.currencySymbol,
      );

  int get unreadAlertsCount => alerts.where((a) => !a.read).length;

  Map<String, String> _userKeys(String uid) => {
        'tx': 'pennywise_v1_${uid}_transactions',
        'cat': 'pennywise_v1_${uid}_categories',
        'bg': 'pennywise_v1_${uid}_budgets',
        'set': 'pennywise_v1_${uid}_settings',
        'alt': 'pennywise_v1_${uid}_alerts',
        'dirty': 'pennywise_v1_${uid}_dirty',
        'delTx': 'pennywise_v1_${uid}_del_tx',
        'delBg': 'pennywise_v1_${uid}_del_bg',
        'delCat': 'pennywise_v1_${uid}_del_cat',
      };

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    await supabaseService.initConfig(_prefs);

    final globalSettingsStr = _prefs.getString(_globalSettingsKey);
    if (globalSettingsStr != null) {
      try {
        settings = AppSettings.fromJson(
          Map<String, dynamic>.from(jsonDecode(globalSettingsStr) as Map),
        );
      } catch (_) {}
    }

    final storedUser = _prefs.getString(_authUserKey);
    if (storedUser != null && storedUser.isNotEmpty) {
      try {
        final parsed = AuthUser.fromJson(
          Map<String, dynamic>.from(jsonDecode(storedUser) as Map),
        );
        if (parsed.id.isNotEmpty && parsed.username.isNotEmpty) {
          currentUser = parsed;
          shouldPlayWelcomeOnStart = true;
          _loadLocalDataForUser(parsed);
          unawaited(_syncUserCloudData(parsed.id));
        }
      } catch (_) {}
    }

    isInitialized = true;
    notifyListeners();
  }

  void _loadLocalDataForUser(AuthUser user, {AppSettings? fallbackSettings}) {
    final keys = _userKeys(user.id);
    final rawSet = _prefs.getString(keys['set']!);
    if (rawSet != null) {
      try {
        settings = AppSettings.fromJson(
          Map<String, dynamic>.from(jsonDecode(rawSet) as Map),
        );
      } catch (_) {
        settings = fallbackSettings ?? AppSettings(userName: user.welcomeName);
      }
    } else {
      settings = fallbackSettings ?? AppSettings(userName: user.welcomeName);
      _prefs.setString(keys['set']!, jsonEncode(settings.toJson()));
    }
    _prefs.setString(_globalSettingsKey, jsonEncode(settings.toJson()));

    final rawCat = _prefs.getString(keys['cat']!);
    if (rawCat != null) {
      try {
        final list = jsonDecode(rawCat) as List<dynamic>;
        categories = list
            .map((e) => CategoryModel.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
      } catch (_) {
        categories = allDefaultCategories;
      }
    } else {
      categories = allDefaultCategories;
      _prefs.setString(
        keys['cat']!,
        jsonEncode(categories.map((e) => e.toJson()).toList()),
      );
    }

    final rawTx = _prefs.getString(keys['tx']!);
    if (rawTx != null) {
      try {
        final list = jsonDecode(rawTx) as List<dynamic>;
        transactions = list
            .map((e) => TransactionModel.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
      } catch (_) {
        transactions = [];
      }
    } else {
      transactions = [];
    }

    final rawBg = _prefs.getString(keys['bg']!);
    if (rawBg != null) {
      try {
        final list = jsonDecode(rawBg) as List<dynamic>;
        budgets = list
            .map((e) => BudgetModel.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
      } catch (_) {
        budgets = [];
      }
    } else {
      budgets = [];
    }

    final rawAlt = _prefs.getString(keys['alt']!);
    if (rawAlt != null) {
      try {
        final list = jsonDecode(rawAlt) as List<dynamic>;
        alerts = list
            .map((e) => BudgetAlert.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
      } catch (_) {
        alerts = [];
      }
    } else {
      alerts = [];
    }

    hasPendingSync = (_prefs.getBool(keys['dirty']!) ?? false) || user.isOfflineAccount;
    _pendingDelTx
      ..clear()
      ..addAll(_prefs.getStringList(keys['delTx']!) ?? const []);
    _pendingDelBg
      ..clear()
      ..addAll(_prefs.getStringList(keys['delBg']!) ?? const []);
    _pendingDelCat
      ..clear()
      ..addAll(_prefs.getStringList(keys['delCat']!) ?? const []);

    if (_pendingDelTx.isNotEmpty ||
        _pendingDelBg.isNotEmpty ||
        _pendingDelCat.isNotEmpty) {
      hasPendingSync = true;
    }

    if (hasPendingSync) {
      _ensureAutoSyncPolling();
    }
  }

  void _markPendingSync(
    String uid, {
    String? deleteTxId,
    String? deleteBgId,
    String? deleteCatId,
  }) {
    final keys = _userKeys(uid);
    hasPendingSync = true;
    _prefs.setBool(keys['dirty']!, true);
    if (deleteTxId != null) {
      _pendingDelTx.add(deleteTxId);
      _prefs.setStringList(keys['delTx']!, _pendingDelTx.toList());
    }
    if (deleteBgId != null) {
      _pendingDelBg.add(deleteBgId);
      _prefs.setStringList(keys['delBg']!, _pendingDelBg.toList());
    }
    if (deleteCatId != null) {
      _pendingDelCat.add(deleteCatId);
      _prefs.setStringList(keys['delCat']!, _pendingDelCat.toList());
    }
    _ensureAutoSyncPolling();
  }

  void _clearPendingSyncState(String uid) {
    final keys = _userKeys(uid);
    hasPendingSync = false;
    _pendingDelTx.clear();
    _pendingDelBg.clear();
    _pendingDelCat.clear();
    _prefs.setBool(keys['dirty']!, false);
    _prefs.remove(keys['delTx']!);
    _prefs.remove(keys['delBg']!);
    _prefs.remove(keys['delCat']!);
    _autoSyncTimer?.cancel();
    _autoSyncTimer = null;
  }

  void _ensureAutoSyncPolling() {
    if (!enableAutoSyncTimer) return;
    if (_autoSyncTimer != null && _autoSyncTimer!.isActive) return;
    _autoSyncTimer = Timer.periodic(const Duration(seconds: 10), (_) async {
      if (!hasPendingSync || currentUser == null) {
        _autoSyncTimer?.cancel();
        _autoSyncTimer = null;
        return;
      }
      final online = await supabaseService.hasHostReachability();
      if (online) {
        await syncPendingChangesIfOnline(showToast: true);
      }
    });
  }

  void _executeCloudWrite(
    String uid,
    Future<bool> Function() cloudOp, {
    String? deleteTxId,
    String? deleteBgId,
    String? deleteCatId,
  }) {
    final hadPriorPending = hasPendingSync ||
        _pendingDelTx.isNotEmpty ||
        _pendingDelBg.isNotEmpty ||
        _pendingDelCat.isNotEmpty;
    _markPendingSync(
      uid,
      deleteTxId: deleteTxId,
      deleteBgId: deleteBgId,
      deleteCatId: deleteCatId,
    );

    unawaited(() async {
      final ok = await cloudOp();
      if (currentUser?.id != uid) return;
      if (ok) {
        if (deleteTxId != null) {
          _pendingDelTx.remove(deleteTxId);
          _prefs.setStringList(_userKeys(uid)['delTx']!, _pendingDelTx.toList());
        }
        if (deleteBgId != null) {
          _pendingDelBg.remove(deleteBgId);
          _prefs.setStringList(_userKeys(uid)['delBg']!, _pendingDelBg.toList());
        }
        if (deleteCatId != null) {
          _pendingDelCat.remove(deleteCatId);
          _prefs.setStringList(_userKeys(uid)['delCat']!, _pendingDelCat.toList());
        }

        if (hadPriorPending ||
            _pendingDelTx.isNotEmpty ||
            _pendingDelBg.isNotEmpty ||
            _pendingDelCat.isNotEmpty ||
            (currentUser?.isOfflineAccount ?? false)) {
          await syncPendingChangesIfOnline(showToast: true);
        } else {
          _clearPendingSyncState(uid);
          notifyListeners();
        }
      }
    }());
  }

  /// Automatically pushes queued offline edits/deletes when connectivity returns
  /// (never requiring the user to open Settings and press Sync).
  Future<bool> syncPendingChangesIfOnline({bool showToast = false}) async {
    final uid = currentUser?.id;
    if (uid == null || _isSyncingCloud) return false;
    if (!hasPendingSync &&
        _pendingDelTx.isEmpty &&
        _pendingDelBg.isEmpty &&
        _pendingDelCat.isEmpty &&
        !(currentUser?.isOfflineAccount ?? false)) {
      return true;
    }

    _isSyncingCloud = true;
    try {
      final accOk = await supabaseService.syncOfflineAccountToCloudIfNeeded(
        _prefs,
        currentUser!,
        settings,
      );
      if (!accOk) return false;

      if (currentUser?.isOfflineAccount ?? false) {
        currentUser = currentUser!.copyWith(isOfflineAccount: false);
        await _prefs.setString(_authUserKey, jsonEncode(currentUser!.toJson()));
      }

      var allOk = true;
      for (final txId in _pendingDelTx.toList()) {
        if (!await supabaseService.deleteTransaction(txId, uid)) {
          allOk = false;
        } else {
          _pendingDelTx.remove(txId);
        }
      }
      for (final bgId in _pendingDelBg.toList()) {
        if (!await supabaseService.deleteBudget(bgId, uid)) {
          allOk = false;
        } else {
          _pendingDelBg.remove(bgId);
        }
      }
      for (final catId in _pendingDelCat.toList()) {
        if (!await supabaseService.deleteCategory(catId, uid)) {
          allOk = false;
        } else {
          _pendingDelCat.remove(catId);
        }
      }

      final catOk = await supabaseService.uploadLocalCategories(categories, uid);
      final txOk = await supabaseService.uploadLocalTransactions(transactions, uid);
      final bgOk = await supabaseService.uploadLocalBudgets(budgets, uid);
      final profOk = await supabaseService.updateUserProfile(
        uid,
        welcomeName: currentUser?.welcomeName,
        settings: settings,
      );

      if (allOk && catOk && txOk && bgOk && profOk) {
        _clearPendingSyncState(uid);
        notifyListeners();
        if (showToast) {
          onToast?.call('Offline data synced automatically to Supabase');
        }
        return true;
      }
      return false;
    } finally {
      _isSyncingCloud = false;
    }
  }

  Future<void> _syncUserCloudData(String userId) async {
    final user = currentUser;
    if (user == null) return;

    // Push any local offline edits/deletes FIRST so they are never overwritten.
    if (hasPendingSync ||
        user.isOfflineAccount ||
        _pendingDelTx.isNotEmpty ||
        _pendingDelBg.isNotEmpty ||
        _pendingDelCat.isNotEmpty) {
      final pushed = await syncPendingChangesIfOnline(showToast: false);
      if (!pushed) return;
    } else {
      await supabaseService.syncOfflineAccountToCloudIfNeeded(
        _prefs,
        user,
        settings,
      );
    }

    final results = await Future.wait([
      supabaseService.fetchUserProfile(userId),
      supabaseService.fetchCategories(userId),
      supabaseService.fetchTransactions(userId),
      supabaseService.fetchBudgets(userId),
    ]);

    if (currentUser?.id != userId) return;

    final cloudProfile = results[0] as ({AuthUser user, AppSettings settings})?;
    final cloudCats = results[1] as List<CategoryModel>?;
    final cloudTx = results[2] as List<TransactionModel>?;
    final cloudBg = results[3] as List<BudgetModel>?;

    final keys = _userKeys(userId);

    if (cloudProfile != null) {
      currentUser = cloudProfile.user;
      await _prefs.setString(_authUserKey, jsonEncode(cloudProfile.user.toJson()));
      final hasRecords =
          (cloudTx != null && cloudTx.isNotEmpty) || (cloudBg != null && cloudBg.isNotEmpty);
      settings = cloudProfile.settings.copyWith(
        hasCompletedOnboarding:
            cloudProfile.settings.hasCompletedOnboarding || hasRecords,
      );
      await _prefs.setString(keys['set']!, jsonEncode(settings.toJson()));
      await _prefs.setString(_globalSettingsKey, jsonEncode(settings.toJson()));
    }

    if (cloudCats != null && cloudCats.isNotEmpty) {
      categories = cloudCats;
      await _prefs.setString(
        keys['cat']!,
        jsonEncode(categories.map((e) => e.toJson()).toList()),
      );
    } else if (categories.isNotEmpty) {
      unawaited(supabaseService.uploadLocalCategories(categories, userId));
    }

    if (cloudTx != null && cloudTx.isNotEmpty) {
      transactions = cloudTx;
      await _prefs.setString(
        keys['tx']!,
        jsonEncode(transactions.map((e) => e.toJson()).toList()),
      );
    } else if (transactions.isNotEmpty) {
      unawaited(supabaseService.uploadLocalTransactions(transactions, userId));
    }

    if (cloudBg != null && cloudBg.isNotEmpty) {
      budgets = cloudBg;
      await _prefs.setString(
        keys['bg']!,
        jsonEncode(budgets.map((e) => e.toJson()).toList()),
      );
    } else if (budgets.isNotEmpty) {
      unawaited(supabaseService.uploadLocalBudgets(budgets, userId));
    }

    supabaseService.subscribeToUserChanges(
      userId,
      onTransactionsChange: () async {
        final updated = await supabaseService.fetchTransactions(userId);
        if (updated != null && currentUser?.id == userId) {
          _persistTransactions(updated);
          notifyListeners();
        }
      },
      onBudgetsChange: () async {
        final updated = await supabaseService.fetchBudgets(userId);
        if (updated != null && currentUser?.id == userId) {
          _persistBudgets(updated);
          notifyListeners();
        }
      },
      onCategoriesChange: () async {
        final updated = await supabaseService.fetchCategories(userId);
        if (updated != null && updated.isNotEmpty && currentUser?.id == userId) {
          _persistCategories(updated);
          notifyListeners();
        }
      },
      onProfileChange: () async {
        final prof = await supabaseService.fetchUserProfile(userId);
        if (prof != null && currentUser?.id == userId) {
          currentUser = prof.user;
          _prefs.setString(_authUserKey, jsonEncode(prof.user.toJson()));
          _persistSettings(prof.settings);
          notifyListeners();
        }
      },
    );

    notifyListeners();
  }

  Future<AuthResult> login({
    required String username,
    required String password,
    bool useOffline = false,
  }) async {
    final res = useOffline
        ? await supabaseService.loginOfflineUser(
            _prefs,
            username: username,
            password: password,
          )
        : await supabaseService.loginCloudUser(
            _prefs,
            username: username,
            password: password,
          );

    if (res.success && res.user != null) {
      final user = res.user!;
      final userSettings = res.settings ?? AppSettings(userName: user.welcomeName);
      final keys = _userKeys(user.id);

      await _prefs.setString(_authUserKey, jsonEncode(user.toJson()));
      await _prefs.setString(keys['set']!, jsonEncode(userSettings.toJson()));
      await _prefs.setString(_globalSettingsKey, jsonEncode(userSettings.toJson()));

      currentUser = user;
      shouldPlayWelcomeOnStart = true;
      _loadLocalDataForUser(user, fallbackSettings: userSettings);
      introTrigger++;
      notifyListeners();
      unawaited(_syncUserCloudData(user.id));
    }
    return res;
  }

  Future<AuthResult> register({
    required String firstName,
    required String lastName,
    required String welcomeName,
    required String username,
    required String password,
    bool useOffline = false,
  }) async {
    final res = useOffline
        ? await supabaseService.registerOfflineUser(
            _prefs,
            firstName: firstName,
            lastName: lastName,
            welcomeName: welcomeName,
            username: username,
            password: password,
          )
        : await supabaseService.registerCloudUser(
            _prefs,
            firstName: firstName,
            lastName: lastName,
            welcomeName: welcomeName,
            username: username,
            password: password,
          );

    if (res.success && res.user != null) {
      final user = res.user!;
      final initialSettings = res.settings ??
          AppSettings(userName: user.welcomeName, hasCompletedOnboarding: false);
      final keys = _userKeys(user.id);

      await _prefs.setString(_authUserKey, jsonEncode(user.toJson()));
      await _prefs.setString(keys['set']!, jsonEncode(initialSettings.toJson()));
      await _prefs.setString(
        keys['cat']!,
        jsonEncode(allDefaultCategories.map((e) => e.toJson()).toList()),
      );
      await _prefs.setString(keys['tx']!, jsonEncode([]));
      await _prefs.setString(keys['bg']!, jsonEncode([]));
      await _prefs.setString(keys['alt']!, jsonEncode([]));
      await _prefs.setString(_globalSettingsKey, jsonEncode(initialSettings.toJson()));

      currentUser = user;
      categories = allDefaultCategories;
      transactions = [];
      budgets = [];
      alerts = [];
      settings = initialSettings;
      shouldPlayWelcomeOnStart = true;
      introTrigger++;
      if (useOffline) {
        _markPendingSync(user.id);
      } else {
        unawaited(_syncUserCloudData(user.id));
      }
      notifyListeners();
    }
    return res;
  }

  Future<void> logout() async {
    _autoSyncTimer?.cancel();
    _autoSyncTimer = null;
    await supabaseService.unsubscribeRealtime();
    await _prefs.remove(_authUserKey);
    currentUser = null;
    transactions = [];
    budgets = [];
    alerts = [];
    categories = allDefaultCategories;
    hasPendingSync = false;
    _pendingDelTx.clear();
    _pendingDelBg.clear();
    _pendingDelCat.clear();
    shouldPlayWelcomeOnStart = false;
    notifyListeners();
    onToast?.call('Logged out safely');
  }

  void replayIntro() {
    shouldPlayWelcomeOnStart = true;
    introTrigger++;
    notifyListeners();
  }

  void _persistTransactions(List<TransactionModel> next) {
    transactions = next;
    final uid = currentUser?.id;
    if (uid != null) {
      _prefs.setString(
        _userKeys(uid)['tx']!,
        jsonEncode(next.map((e) => e.toJson()).toList()),
      );
    }
  }

  void _persistCategories(List<CategoryModel> next) {
    categories = next;
    final uid = currentUser?.id;
    if (uid != null) {
      _prefs.setString(
        _userKeys(uid)['cat']!,
        jsonEncode(next.map((e) => e.toJson()).toList()),
      );
    }
  }

  void _persistBudgets(List<BudgetModel> next) {
    budgets = next;
    final uid = currentUser?.id;
    if (uid != null) {
      _prefs.setString(
        _userKeys(uid)['bg']!,
        jsonEncode(next.map((e) => e.toJson()).toList()),
      );
    }
  }

  void _persistSettings(AppSettings next) {
    settings = next;
    _prefs.setString(_globalSettingsKey, jsonEncode(next.toJson()));
    final uid = currentUser?.id;
    if (uid != null) {
      _prefs.setString(_userKeys(uid)['set']!, jsonEncode(next.toJson()));
    }
  }

  void _persistAlerts(List<BudgetAlert> next) {
    alerts = next;
    final uid = currentUser?.id;
    if (uid != null) {
      _prefs.setString(
        _userKeys(uid)['alt']!,
        jsonEncode(next.map((e) => e.toJson()).toList()),
      );
    }
  }

  void setPeriod(TimePeriod period) {
    selectedPeriod = period;
    notifyListeners();
  }

  void setCustomRange(DateTime start, DateTime end) {
    customStart = start;
    customEnd = end;
    selectedPeriod = TimePeriod.custom;
    notifyListeners();
  }

  void _evaluateBudgetAlerts(List<TransactionModel> curTx, List<BudgetModel> curBg) {
    final utilizations = calculateBudgetUtilization(curBg, curTx, categories);
    final updatedAlerts = List<BudgetAlert>.from(alerts);
    var changed = false;

    for (final item in utilizations) {
      final catName = item.category?.name ?? 'Monthly Spending';
      for (final threshold in const [50, 75, 90, 100]) {
        if (item.percent >= threshold) {
          final exists = updatedAlerts.any(
            (a) => a.budgetId == item.budget.id && a.threshold == threshold,
          );
          if (!exists) {
            updatedAlerts.insert(
              0,
              BudgetAlert(
                id: generateEntityId('alert'),
                budgetId: item.budget.id,
                threshold: threshold,
                categoryName: catName,
                spent: item.spent,
                limit: item.limit,
                percent: item.percent.round(),
                date: DateTime.now().toIso8601String(),
              ),
            );
            changed = true;
            if (threshold == 100) {
              onToast?.call(
                'Budget Exceeded: $catName (${item.percent.round()}%)',
                isError: true,
              );
            } else if (threshold >= 90) {
              onToast?.call('High Alert: $catName reached ${item.percent.round()}%');
            }
          }
        }
      }
    }
    if (changed) {
      _persistAlerts(updatedAlerts);
    }
  }

  // Transaction CRUD
  void addTransaction({
    required String title,
    required double amount,
    required TransactionType type,
    required String categoryId,
    required String date,
    required PaymentMethod paymentMethod,
    String? notes,
  }) {
    final now = DateTime.now().toIso8601String();
    final tx = TransactionModel(
      id: generateEntityId('tx'),
      title: title.trim(),
      amount: amount,
      type: type,
      categoryId: categoryId,
      date: date,
      paymentMethod: paymentMethod,
      notes: notes?.trim().isEmpty == true ? null : notes?.trim(),
      createdAt: now,
      updatedAt: now,
    );
    final next = [tx, ...transactions];
    _persistTransactions(next);
    final uid = currentUser?.id;
    if (uid != null) {
      _executeCloudWrite(uid, () => supabaseService.saveTransaction(tx, uid));
    }
    _evaluateBudgetAlerts(next, budgets);
    notifyListeners();
    onToast?.call('Transaction added successfully');
  }

  void updateTransaction(TransactionModel updatedTx) {
    final stamped = updatedTx.copyWith(
      updatedAt: DateTime.now().toIso8601String(),
    );
    final next = transactions
        .map((t) => t.id == stamped.id ? stamped : t)
        .toList();
    _persistTransactions(next);
    final uid = currentUser?.id;
    if (uid != null) {
      _executeCloudWrite(uid, () => supabaseService.saveTransaction(stamped, uid));
    }
    _evaluateBudgetAlerts(next, budgets);
    notifyListeners();
    onToast?.call('Transaction updated');
  }

  void deleteTransaction(String id) {
    final next = transactions.where((t) => t.id != id).toList();
    _persistTransactions(next);
    final uid = currentUser?.id;
    if (uid != null) {
      _executeCloudWrite(
        uid,
        () => supabaseService.deleteTransaction(id, uid),
        deleteTxId: id,
      );
    }
    notifyListeners();
    onToast?.call('Transaction deleted');
  }

  // Category CRUD
  bool isCategoryInUse(String id) =>
      transactions.any((t) => t.categoryId == id);

  void addCategory({
    required String name,
    required TransactionType type,
    required String icon,
    required String colorHex,
  }) {
    final cat = CategoryModel(
      id: generateEntityId('cat'),
      name: name.trim(),
      type: type,
      icon: icon,
      colorHex: colorHex,
      isDefault: false,
    );
    final next = [...categories, cat];
    _persistCategories(next);
    final uid = currentUser?.id;
    if (uid != null) {
      _executeCloudWrite(uid, () => supabaseService.saveCategory(cat, uid));
    }
    notifyListeners();
    onToast?.call('Category "${cat.name}" created');
  }

  void updateCategory(CategoryModel updatedCat) {
    final next = categories
        .map((c) => c.id == updatedCat.id ? updatedCat : c)
        .toList();
    _persistCategories(next);
    final uid = currentUser?.id;
    if (uid != null) {
      _executeCloudWrite(uid, () => supabaseService.saveCategory(updatedCat, uid));
    }
    notifyListeners();
    onToast?.call('Category updated');
  }

  ({bool success, String? message}) deleteCategory(
    String id, {
    String? reassignToId,
  }) {
    if (isCategoryInUse(id) && (reassignToId == null || reassignToId.isEmpty)) {
      return (
        success: false,
        message: 'Select a category to reassign existing transactions before deleting.',
      );
    }

    final uid = currentUser?.id;
    List<TransactionModel>? reassignedTx;
    if (isCategoryInUse(id) && reassignToId != null) {
      reassignedTx = transactions
          .map((t) => t.categoryId == id ? t.copyWith(categoryId: reassignToId) : t)
          .toList();
      _persistTransactions(reassignedTx);
    }

    final nextCats = categories.where((c) => c.id != id).toList();
    final removedBudgets = budgets.where((b) => b.categoryId == id).toList();
    final nextBudgets = budgets.where((b) => b.categoryId != id).toList();

    _persistCategories(nextCats);
    _persistBudgets(nextBudgets);

    if (uid != null) {
      final txList = reassignedTx;
      _executeCloudWrite(
        uid,
        () async {
          var ok = await supabaseService.deleteCategory(id, uid);
          if (txList != null) {
            ok = ok && await supabaseService.uploadLocalTransactions(txList, uid);
          }
          for (final b in removedBudgets) {
            ok = ok && await supabaseService.deleteBudget(b.id, uid);
          }
          return ok;
        },
        deleteCatId: id,
      );
    }

    notifyListeners();
    onToast?.call('Category deleted');
    return (success: true, message: null);
  }

  // Budget CRUD
  void addBudget({
    String? categoryId,
    required double amount,
    required int month,
    required int year,
  }) {
    final now = DateTime.now().toIso8601String();
    final b = BudgetModel(
      id: generateEntityId('bg'),
      categoryId: (categoryId != null && categoryId.isNotEmpty) ? categoryId : null,
      amount: amount,
      month: month,
      year: year,
      createdAt: now,
      updatedAt: now,
    );
    final next = [...budgets, b];
    _persistBudgets(next);
    final uid = currentUser?.id;
    if (uid != null) {
      _executeCloudWrite(uid, () => supabaseService.saveBudget(b, uid));
    }
    _evaluateBudgetAlerts(transactions, next);
    notifyListeners();
    onToast?.call('Budget limit configured');
  }

  void updateBudget(BudgetModel updatedBudget) {
    final stamped = updatedBudget.copyWith(
      updatedAt: DateTime.now().toIso8601String(),
    );
    final next = budgets.map((b) => b.id == stamped.id ? stamped : b).toList();
    _persistBudgets(next);
    final uid = currentUser?.id;
    if (uid != null) {
      _executeCloudWrite(uid, () => supabaseService.saveBudget(stamped, uid));
    }
    _evaluateBudgetAlerts(transactions, next);
    notifyListeners();
    onToast?.call('Budget updated');
  }

  void deleteBudget(String id) {
    final next = budgets.where((b) => b.id != id).toList();
    _persistBudgets(next);
    final uid = currentUser?.id;
    if (uid != null) {
      _executeCloudWrite(
        uid,
        () => supabaseService.deleteBudget(id, uid),
        deleteBgId: id,
      );
    }
    notifyListeners();
    onToast?.call('Budget removed');
  }

  // Settings & Theme
  void updateSettings(AppSettings updated, {bool silentToast = false}) {
    _persistSettings(updated);
    final user = currentUser;
    if (user != null) {
      String? newWelcome;
      if (updated.userName.trim().isNotEmpty &&
          updated.userName.trim() != user.welcomeName) {
        newWelcome = updated.userName.trim();
        currentUser = user.copyWith(welcomeName: newWelcome);
        _prefs.setString(_authUserKey, jsonEncode(currentUser!.toJson()));
      }
      _executeCloudWrite(
        user.id,
        () => supabaseService.updateUserProfile(
          user.id,
          welcomeName: newWelcome,
          settings: updated,
        ),
      );
    }
    notifyListeners();
    if (!silentToast) onToast?.call('Settings saved');
  }

  Future<void> setThemePreference(
    ThemePreference pref,
    BuildContext context, {
    Offset? tapOrigin,
  }) async {
    final brightness = MediaQuery.platformBrightnessOf(context);
    final currentlyDark = settings.theme == ThemePreference.dark ||
        (settings.theme == ThemePreference.system && brightness == Brightness.dark);
    final targetDark = pref == ThemePreference.dark ||
        (pref == ThemePreference.system && brightness == Brightness.dark);

    if (targetDark == currentlyDark) {
      updateSettings(settings.copyWith(theme: pref), silentToast: true);
      return;
    }

    void applyTheme() {
      updateSettings(settings.copyWith(theme: pref), silentToast: true);
    }

    if (onThemeRadialTransition != null) {
      await onThemeRadialTransition!(tapOrigin, targetDark, applyTheme);
    } else {
      applyTheme();
    }
  }

  Future<void> toggleTheme(BuildContext context, {Offset? tapOrigin}) async {
    final brightness = MediaQuery.platformBrightnessOf(context);
    final currentlyDark = settings.theme == ThemePreference.dark ||
        (settings.theme == ThemePreference.system && brightness == Brightness.dark);
    final nextTheme = currentlyDark ? ThemePreference.light : ThemePreference.dark;
    await setThemePreference(nextTheme, context, tapOrigin: tapOrigin);
  }

  // Demo & Backup Data Management
  void loadDemoData({bool silent = false}) {
    final demo = generateDemoData();
    _persistTransactions(demo.transactions);
    _persistBudgets(demo.budgets);
    _persistCategories(allDefaultCategories);
    _persistAlerts([]);
    final uid = currentUser?.id;
    if (uid != null) {
      _executeCloudWrite(uid, () async {
        final a = await supabaseService.uploadLocalTransactions(demo.transactions, uid);
        final b = await supabaseService.uploadLocalBudgets(demo.budgets, uid);
        final c = await supabaseService.uploadLocalCategories(allDefaultCategories, uid);
        return a && b && c;
      });
    }
    notifyListeners();
    if (!silent) onToast?.call('Sample dataset loaded and synced');
  }

  void clearDemoDataOnly() {
    final uid = currentUser?.id;
    final remTx = transactions.where((t) => t.isDemo).toList();
    final remBg = budgets.where((b) => b.id.startsWith('demo-')).toList();
    _persistTransactions(transactions.where((t) => !t.isDemo).toList());
    _persistBudgets(budgets.where((b) => !b.id.startsWith('demo-')).toList());
    if (uid != null) {
      _executeCloudWrite(uid, () async {
        var ok = true;
        for (final t in remTx) {
          ok = ok && await supabaseService.deleteTransaction(t.id, uid);
        }
        for (final b in remBg) {
          ok = ok && await supabaseService.deleteBudget(b.id, uid);
        }
        return ok;
      });
    }
    notifyListeners();
    onToast?.call('Sample data removed without affecting your records');
  }

  void clearAllData({bool silent = false}) {
    final uid = currentUser?.id;
    _persistTransactions([]);
    _persistBudgets([]);
    _persistCategories(allDefaultCategories);
    _persistAlerts([]);
    if (uid != null) {
      _executeCloudWrite(uid, () async {
        final wiped = await supabaseService.wipeUserCloudData(uid);
        final cats = await supabaseService.uploadLocalCategories(allDefaultCategories, uid);
        return wiped && cats;
      });
    }
    notifyListeners();
    if (!silent) onToast?.call('All account financial records cleared');
  }

  Future<void> exportCsvAndShare([List<TransactionModel>? customList]) async {
    final list = customList ?? filteredTransactions;
    if (list.isEmpty) {
      onToast?.call('No transactions available to export', isError: true);
      return;
    }
    final csv = buildSanitizedCsv(list, categories);
    final dir = await getTemporaryDirectory();
    final stamp = DateTime.now().toIso8601String().split('T').first;
    final file = File('${dir.path}/pennywise_export_$stamp.csv');
    await file.writeAsString(csv);
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path)],
        subject: 'PennyWise Transactions Export ($stamp)',
      ),
    );
    onToast?.call('Exported ${list.length} transactions as CSV');
  }

  Future<void> exportJsonBackupAndShare() async {
    final backup = {
      'version': '1.0',
      'exportDate': DateTime.now().toIso8601String(),
      'settings': settings.toJson(),
      'categories': categories.map((e) => e.toJson()).toList(),
      'transactions': transactions.map((e) => e.toJson()).toList(),
      'budgets': budgets.map((e) => e.toJson()).toList(),
      'alerts': alerts.map((e) => e.toJson()).toList(),
    };
    final dir = await getTemporaryDirectory();
    final stamp = DateTime.now().toIso8601String().split('T').first;
    final file = File('${dir.path}/pennywise_backup_$stamp.json');
    await file.writeAsString(const JsonEncoder.withIndent('  ').convert(backup));
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path)],
        subject: 'PennyWise Full JSON Backup ($stamp)',
      ),
    );
    onToast?.call('Complete JSON backup prepared');
  }

  bool importBackupJson(String jsonString) {
    try {
      final parsed = jsonDecode(jsonString) as Map<String, dynamic>;
      if (parsed['transactions'] is! List || parsed['categories'] is! List) {
        onToast?.call('Invalid backup file format', isError: true);
        return false;
      }

      final nextCats = (parsed['categories'] as List<dynamic>)
          .map((e) => CategoryModel.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
      final nextTx = (parsed['transactions'] as List<dynamic>)
          .map((e) => TransactionModel.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();

      _persistCategories(nextCats);
      _persistTransactions(nextTx);

      final uid = currentUser?.id;
      List<BudgetModel>? nextBg;
      if (parsed['budgets'] is List) {
        nextBg = (parsed['budgets'] as List<dynamic>)
            .map((e) => BudgetModel.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
        _persistBudgets(nextBg);
      }
      if (uid != null) {
        final importedBg = nextBg;
        _executeCloudWrite(uid, () async {
          var ok = await supabaseService.uploadLocalCategories(nextCats, uid);
          ok = ok && await supabaseService.uploadLocalTransactions(nextTx, uid);
          if (importedBg != null) {
            ok = ok && await supabaseService.uploadLocalBudgets(importedBg, uid);
          }
          return ok;
        });
      }
      if (parsed['alerts'] is List) {
        final nextAlt = (parsed['alerts'] as List<dynamic>)
            .map((e) => BudgetAlert.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
        _persistAlerts(nextAlt);
      }
      if (parsed['settings'] is Map) {
        final importedSet = AppSettings.fromJson(
          Map<String, dynamic>.from(parsed['settings'] as Map),
        ).copyWith(hasCompletedOnboarding: true);
        updateSettings(importedSet, silentToast: true);
      }

      notifyListeners();
      onToast?.call('Backup restored and synced cleanly');
      return true;
    } catch (_) {
      onToast?.call('Failed to parse backup file', isError: true);
      return false;
    }
  }

  Future<({bool success, String message})> forceSyncToSupabase() async {
    final uid = currentUser?.id;
    if (uid == null) {
      return (success: false, message: 'No active account signed in.');
    }
    final ok = await syncPendingChangesIfOnline(showToast: false);
    if (!ok) {
      // Force full upload directly too even if queue wasn't dirty
      if (currentUser != null) {
        await supabaseService.syncOfflineAccountToCloudIfNeeded(
          _prefs,
          currentUser!,
          settings,
        );
      }
      final catOk = await supabaseService.uploadLocalCategories(categories, uid);
      final txOk = await supabaseService.uploadLocalTransactions(transactions, uid);
      final bgOk = await supabaseService.uploadLocalBudgets(budgets, uid);
      final profOk = await supabaseService.updateUserProfile(
        uid,
        welcomeName: currentUser?.welcomeName,
        settings: settings,
      );
      if (catOk && txOk && bgOk && profOk) {
        _clearPendingSyncState(uid);
        notifyListeners();
        return (
          success: true,
          message:
              'Synced ${transactions.length} transactions and ${budgets.length} budgets for @${currentUser?.username}.',
        );
      }
      return (
        success: false,
        message: 'Could not complete cloud sync. Changes remain queued locally.',
      );
    }

    return (
      success: true,
      message:
          'Synced ${transactions.length} transactions and ${budgets.length} budgets for @${currentUser?.username}.',
    );
  }

  void markAlertAsRead(String id) {
    final next = alerts.map((a) => a.id == id ? a.copyWith(read: true) : a).toList();
    _persistAlerts(next);
    notifyListeners();
  }

  void markAllAlertsAsRead() {
    final next = alerts.map((a) => a.copyWith(read: true)).toList();
    _persistAlerts(next);
    notifyListeners();
    onToast?.call('All notifications marked as read');
  }

  void clearAlerts() {
    _persistAlerts([]);
    notifyListeners();
    onToast?.call('Notifications cleared');
  }

  Future<({bool connected, String message})> updateSupabaseCredentials(
    String url,
    String anonKey,
  ) async {
    await supabaseService.updateCredentials(_prefs, url, anonKey);
    final result = await supabaseService.checkConnection();
    final uid = currentUser?.id;
    if (result.connected && uid != null) {
      unawaited(_syncUserCloudData(uid));
    }
    notifyListeners();
    return result;
  }

  @override
  void dispose() {
    _autoSyncTimer?.cancel();
    _autoSyncTimer = null;
    unawaited(supabaseService.dispose());
    super.dispose();
  }
}
