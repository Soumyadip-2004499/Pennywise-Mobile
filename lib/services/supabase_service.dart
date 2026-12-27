import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase/supabase.dart' hide AuthUser;
import '../constants/default_data.dart';
import '../models/models.dart';
import 'auth_crypto.dart';

const String defaultSupabaseUrl = 'https://mlipqwtjeztaqftpnjht.supabase.co';
const String defaultSupabaseAnonKey =
    'sb_publishable_uTxGf5EfWs770Uo1F8ufxg_1STNmV_j';

const String pennywiseSqlSchema = '''-- Run this once in your Supabase SQL Editor:
create table if not exists app_users (
  id uuid primary key,
  username text unique not null,
  first_name text not null,
  last_name text not null,
  welcome_name text not null,
  password_hash text not null,
  settings jsonb default '{}'::jsonb,
  created_at timestamptz default now(),
  updated_at timestamptz default now()
);

create table if not exists categories (
  id text primary key,
  user_id uuid,
  name text not null,
  type text check (type in ('income', 'expense')) not null,
  color text not null,
  icon text not null,
  is_default boolean default false,
  created_at timestamptz default now()
);

create table if not exists transactions (
  id text primary key,
  user_id uuid,
  title text not null,
  amount numeric(12,2) not null,
  type text check (type in ('income', 'expense')) not null,
  category_id text not null,
  date date not null,
  payment_method text not null,
  description text,
  is_demo boolean default false,
  created_at timestamptz default now()
);

create table if not exists budgets (
  id text primary key,
  user_id uuid,
  category_id text,
  monthly_limit numeric(12,2) not null,
  month int default 11,
  year int default 2026,
  created_at timestamptz default now()
);

create index if not exists idx_categories_user_id on categories(user_id);
create index if not exists idx_transactions_user_id on transactions(user_id);
create index if not exists idx_budgets_user_id on budgets(user_id);

alter table app_users enable row level security;
alter table categories enable row level security;
alter table transactions enable row level security;
alter table budgets enable row level security;

do \$\$
begin
  if not exists (select 1 from pg_policies where tablename = 'app_users' and policyname = 'Allow all access to app_users') then
    create policy "Allow all access to app_users" on app_users for all using (true) with check (true);
  end if;
  if not exists (select 1 from pg_policies where tablename = 'categories' and policyname = 'Allow all access to categories') then
    create policy "Allow all access to categories" on categories for all using (true) with check (true);
  end if;
  if not exists (select 1 from pg_policies where tablename = 'transactions' and policyname = 'Allow all access to transactions') then
    create policy "Allow all access to transactions" on transactions for all using (true) with check (true);
  end if;
  if not exists (select 1 from pg_policies where tablename = 'budgets' and policyname = 'Allow all access to budgets') then
    create policy "Allow all access to budgets" on budgets for all using (true) with check (true);
  end if;
end \$\$;''';

class SupabaseService {
  static const _urlKey = 'pennywise_v1_supabase_url';
  static const _anonKey = 'pennywise_v1_supabase_anon_key';
  static const _localAccountsKey = 'pennywise_v1_local_accounts';

  String supabaseUrl = defaultSupabaseUrl;
  String supabaseAnonKey = defaultSupabaseAnonKey;
  late SupabaseClient _client;
  RealtimeChannel? _activeChannel;

  SupabaseService() {
    _client = _createClient();
  }

  SupabaseClient _createClient() => SupabaseClient(
        supabaseUrl,
        supabaseAnonKey,
        authOptions: const AuthClientOptions(autoRefreshToken: false),
      );

  Future<void> initConfig(SharedPreferences prefs) async {
    final savedUrl = prefs.getString(_urlKey);
    final savedKey = prefs.getString(_anonKey);
    if (savedUrl != null && savedUrl.trim().isNotEmpty) {
      supabaseUrl = savedUrl.trim();
    }
    if (savedKey != null && savedKey.trim().isNotEmpty) {
      supabaseAnonKey = savedKey.trim();
    }
    _rebuildClient();
  }

  Future<void> updateCredentials(
    SharedPreferences prefs,
    String url,
    String anonKey,
  ) async {
    supabaseUrl = url.trim().isEmpty ? defaultSupabaseUrl : url.trim();
    supabaseAnonKey = anonKey.trim().isEmpty ? defaultSupabaseAnonKey : anonKey.trim();
    await prefs.setString(_urlKey, supabaseUrl);
    await prefs.setString(_anonKey, supabaseAnonKey);
    await unsubscribeRealtime();
    _rebuildClient();
  }

  void _rebuildClient() {
    unawaited(_client.dispose());
    _client = _createClient();
  }

  Future<void> dispose() async {
    await unsubscribeRealtime();
    await _client.dispose();
  }

  /// Lightweight DNS check before attempting background auto-sync flushes.
  Future<bool> hasHostReachability() async {
    try {
      final host = Uri.tryParse(supabaseUrl)?.host ?? '';
      if (host.isEmpty) return false;
      final res = await InternetAddress.lookup(host)
          .timeout(const Duration(seconds: 2));
      return res.isNotEmpty && res.first.rawAddress.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  String _toCloudId(String userId, String localId) {
    final prefix = '${userId}__';
    return localId.startsWith(prefix) ? localId : '$prefix$localId';
  }

  String _toLocalId(String userId, String cloudId) {
    final prefix = '${userId}__';
    return cloudId.startsWith(prefix) ? cloudId.substring(prefix.length) : cloudId;
  }

  bool _isMissingTable(Object? error) {
    final msg = error?.toString().toLowerCase() ?? '';
    return msg.contains('42p01') ||
        msg.contains('pgrst205') ||
        msg.contains('pgrst116') ||
        msg.contains('does not exist') ||
        msg.contains('could not find the table');
  }

  bool _isNetworkError(Object? error) {
    final msg = error?.toString().toLowerCase() ?? '';
    return msg.contains('socketexception') ||
        msg.contains('failed host lookup') ||
        msg.contains('clientexception') ||
        msg.contains('handshake') ||
        msg.contains('connection refused') ||
        msg.contains('timed out') ||
        msg.contains('failed to fetch') ||
        msg.contains('network');
  }

  Future<List<Map<String, dynamic>>> _readLocalAccounts(
    SharedPreferences prefs,
  ) async {
    try {
      final raw = prefs.getString(_localAccountsKey);
      if (raw == null || raw.isEmpty) return [];
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded.map((e) => Map<String, dynamic>.from(e as Map)).toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> _upsertLocalAccount(
    SharedPreferences prefs, {
    required AuthUser user,
    required String passwordHash,
    required AppSettings settings,
  }) async {
    final accounts = await _readLocalAccounts(prefs);
    final idx = accounts.indexWhere(
      (a) => (a['user'] as Map?)?['username'] == user.username,
    );
    final entry = {
      'user': user.toJson(),
      'passwordHash': passwordHash,
      'settings': settings.toJson(),
    };
    if (idx >= 0) {
      accounts[idx] = entry;
    } else {
      accounts.add(entry);
    }
    await prefs.setString(_localAccountsKey, jsonEncode(accounts));
  }

  Future<({bool connected, String message})> checkConnection() async {
    try {
      await _client.from('transactions').select('id').limit(1);
      await _client.from('app_users').select('id').limit(1);
      return (
        connected: true,
        message: 'Connected to Supabase PostgreSQL database with multi-user sync.',
      );
    } catch (e) {
      if (_isNetworkError(e)) {
        return (
          connected: false,
          message:
              'Supabase URL ($supabaseUrl) is unreachable or paused. Restore the project or update URL/Key below.',
        );
      }
      if (_isMissingTable(e)) {
        return (
          connected: false,
          message:
              "Connected, but PennyWise tables (such as 'app_users') are not created yet. Run the SQL schema below.",
        );
      }
      return (connected: false, message: e.toString());
    }
  }

  Future<AuthResult> registerOfflineUser(
    SharedPreferences prefs, {
    required String firstName,
    required String lastName,
    required String welcomeName,
    required String username,
    required String password,
  }) async {
    final normUser = username.trim().toLowerCase();
    final f = firstName.trim();
    final l = lastName.trim();
    final w = welcomeName.trim();

    if (f.isEmpty || l.isEmpty || w.isEmpty || normUser.isEmpty || password.isEmpty) {
      return const AuthResult(success: false, error: 'Please fill in all required fields.');
    }

    final existingList = await _readLocalAccounts(prefs);
    final dup = existingList.any(
      (a) => (a['user'] as Map?)?['username'] == normUser,
    );
    if (dup) {
      return const AuthResult(
        success: false,
        error: 'That username already exists locally. Please pick another or Login.',
      );
    }

    final userId = generateUuidV4();
    final pwdHash = hashPassword(password);
    final now = DateTime.now().toIso8601String();
    final settings = AppSettings(userName: w, hasCompletedOnboarding: false);
    final user = AuthUser(
      id: userId,
      username: normUser,
      firstName: f,
      lastName: l,
      welcomeName: w,
      createdAt: now,
      isOfflineAccount: true,
    );

    await _upsertLocalAccount(
      prefs,
      user: user,
      passwordHash: pwdHash,
      settings: settings,
    );
    return AuthResult(success: true, user: user, settings: settings);
  }

  Future<AuthResult> loginOfflineUser(
    SharedPreferences prefs, {
    required String username,
    required String password,
  }) async {
    final normUser = username.trim().toLowerCase();
    if (normUser.isEmpty || password.isEmpty) {
      return const AuthResult(
        success: false,
        error: 'Please enter both username and password.',
      );
    }

    final accounts = await _readLocalAccounts(prefs);
    Map<String, dynamic>? match;
    for (final a in accounts) {
      if ((a['user'] as Map?)?['username'] == normUser) {
        match = a;
        break;
      }
    }

    if (match == null) {
      return const AuthResult(
        success: false,
        error: 'No saved offline account found for this username on this phone.',
      );
    }

    final storedHash = match['passwordHash']?.toString() ?? '';
    if (!verifyPassword(password, storedHash)) {
      return const AuthResult(
        success: false,
        error: 'Invalid username or password.',
      );
    }

    final user = AuthUser.fromJson(
      Map<String, dynamic>.from(match['user'] as Map),
    );
    final settings = match['settings'] is Map
        ? AppSettings.fromJson(
            Map<String, dynamic>.from(match['settings'] as Map),
          )
        : AppSettings(userName: user.welcomeName);

    return AuthResult(success: true, user: user, settings: settings);
  }

  Future<AuthResult> registerCloudUser(
    SharedPreferences prefs, {
    required String firstName,
    required String lastName,
    required String welcomeName,
    required String username,
    required String password,
  }) async {
    final normUser = username.trim().toLowerCase();
    final f = firstName.trim();
    final l = lastName.trim();
    final w = welcomeName.trim();

    if (f.isEmpty || l.isEmpty || w.isEmpty || normUser.isEmpty || password.isEmpty) {
      return const AuthResult(success: false, error: 'Please fill in all required fields.');
    }

    try {
      final existing = await _client
          .from('app_users')
          .select('id')
          .eq('username', normUser)
          .maybeSingle();

      if (existing != null) {
        return const AuthResult(
          success: false,
          error: 'That username is already taken. Please choose another or Login.',
        );
      }

      final userId = generateUuidV4();
      final pwdHash = hashPassword(password);
      final now = DateTime.now().toIso8601String();

      final initialSettings = AppSettings(
        userName: w,
        hasCompletedOnboarding: false,
      );

      await _client.from('app_users').insert({
        'id': userId,
        'username': normUser,
        'first_name': f,
        'last_name': l,
        'welcome_name': w,
        'password_hash': pwdHash,
        'settings': initialSettings.toJson(),
        'created_at': now,
        'updated_at': now,
      });

      final user = AuthUser(
        id: userId,
        username: normUser,
        firstName: f,
        lastName: l,
        welcomeName: w,
        createdAt: now,
        isOfflineAccount: false,
      );

      await _upsertLocalAccount(
        prefs,
        user: user,
        passwordHash: pwdHash,
        settings: initialSettings,
      );
      unawaited(uploadLocalCategories(allDefaultCategories, userId));

      return AuthResult(success: true, user: user, settings: initialSettings);
    } catch (e) {
      if (_isNetworkError(e)) {
        return const AuthResult(
          success: false,
          networkUnreachable: true,
          error:
              'Cannot reach Supabase right now (your project may be paused or offline). Check Supabase Settings or continue locally on this phone.',
        );
      }
      if (_isMissingTable(e)) {
        return const AuthResult(
          success: false,
          tableMissing: true,
          error:
              'Your Supabase database needs a quick one-time table setup before creating accounts.',
        );
      }
      return AuthResult(success: false, error: e.toString());
    }
  }

  Future<AuthResult> loginCloudUser(
    SharedPreferences prefs, {
    required String username,
    required String password,
  }) async {
    final normUser = username.trim().toLowerCase();
    if (normUser.isEmpty || password.isEmpty) {
      return const AuthResult(
        success: false,
        error: 'Please enter both username and password.',
      );
    }

    try {
      final data = await _client
          .from('app_users')
          .select()
          .eq('username', normUser)
          .maybeSingle();

      if (data == null) {
        return const AuthResult(
          success: false,
          error: 'Invalid username or password.',
        );
      }

      final pwdHash = data['password_hash']?.toString() ?? '';
      if (!verifyPassword(password, pwdHash)) {
        return const AuthResult(
          success: false,
          error: 'Invalid username or password.',
        );
      }

      final user = AuthUser(
        id: data['id'].toString(),
        username: data['username'].toString(),
        firstName: data['first_name']?.toString() ?? '',
        lastName: data['last_name']?.toString() ?? '',
        welcomeName: data['welcome_name']?.toString() ?? 'Friend',
        createdAt: data['created_at']?.toString() ?? DateTime.now().toIso8601String(),
        isOfflineAccount: false,
      );

      final rawSettings = data['settings'];
      final hydratedSettings = rawSettings is Map
          ? AppSettings.fromJson(Map<String, dynamic>.from(rawSettings))
              .copyWith(userName: user.welcomeName)
          : AppSettings(userName: user.welcomeName);

      await _upsertLocalAccount(
        prefs,
        user: user,
        passwordHash: pwdHash,
        settings: hydratedSettings,
      );
      return AuthResult(success: true, user: user, settings: hydratedSettings);
    } catch (e) {
      if (_isNetworkError(e)) {
        final offlineAttempt = await loginOfflineUser(
          prefs,
          username: normUser,
          password: password,
        );
        if (offlineAttempt.success) return offlineAttempt;
        return const AuthResult(
          success: false,
          networkUnreachable: true,
          error:
              'Cannot reach Supabase right now (the project may be paused or offline). Check Supabase Settings or use a local account.',
        );
      }
      if (_isMissingTable(e)) {
        return const AuthResult(
          success: false,
          tableMissing: true,
          error:
              'Your Supabase database needs a quick one-time table setup before logging in.',
        );
      }
      return AuthResult(success: false, error: e.toString());
    }
  }

  /// Attempt to push an offline-created account to Supabase once connectivity/URL is active.
  Future<bool> syncOfflineAccountToCloudIfNeeded(
    SharedPreferences prefs,
    AuthUser user,
    AppSettings settings,
  ) async {
    try {
      final accounts = await _readLocalAccounts(prefs);
      Map<String, dynamic>? match;
      for (final a in accounts) {
        if ((a['user'] as Map?)?['id'] == user.id) {
          match = a;
          break;
        }
      }
      if (match == null) return false;
      final existing = await _client
          .from('app_users')
          .select('id')
          .eq('id', user.id)
          .maybeSingle();
      if (existing == null) {
        await _client.from('app_users').upsert({
          'id': user.id,
          'username': user.username,
          'first_name': user.firstName,
          'last_name': user.lastName,
          'welcome_name': user.welcomeName,
          'password_hash': match['passwordHash'],
          'settings': settings.toJson(),
          'created_at': user.createdAt,
          'updated_at': DateTime.now().toIso8601String(),
        });
      }
      if (user.isOfflineAccount) {
        await _upsertLocalAccount(
          prefs,
          user: user.copyWith(isOfflineAccount: false),
          passwordHash: match['passwordHash']?.toString() ?? '',
          settings: settings,
        );
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<({AuthUser user, AppSettings settings})?> fetchUserProfile(
    String userId,
  ) async {
    try {
      final data = await _client
          .from('app_users')
          .select()
          .eq('id', userId)
          .maybeSingle();
      if (data == null) return null;

      final user = AuthUser(
        id: data['id'].toString(),
        username: data['username'].toString(),
        firstName: data['first_name']?.toString() ?? '',
        lastName: data['last_name']?.toString() ?? '',
        welcomeName: data['welcome_name']?.toString() ?? 'Friend',
        createdAt: data['created_at']?.toString() ?? DateTime.now().toIso8601String(),
        isOfflineAccount: false,
      );

      final rawSettings = data['settings'];
      final settings = rawSettings is Map
          ? AppSettings.fromJson(Map<String, dynamic>.from(rawSettings))
              .copyWith(userName: user.welcomeName)
          : AppSettings(userName: user.welcomeName);

      return (user: user, settings: settings);
    } catch (_) {
      return null;
    }
  }

  Future<bool> updateUserProfile(
    String userId, {
    String? welcomeName,
    AppSettings? settings,
  }) async {
    try {
      final payload = <String, dynamic>{
        'updated_at': DateTime.now().toIso8601String(),
      };
      if (welcomeName != null) payload['welcome_name'] = welcomeName;
      if (settings != null) payload['settings'] = settings.toJson();
      await _client.from('app_users').update(payload).eq('id', userId);
      return true;
    } catch (_) {
      return false;
    }
  }

  // Categories
  Future<List<CategoryModel>?> fetchCategories(String userId) async {
    try {
      final data = await _client
          .from('categories')
          .select()
          .eq('user_id', userId);
      return (data as List<dynamic>).map((raw) {
        final m = Map<String, dynamic>.from(raw as Map);
        return CategoryModel.fromJson({
          ...m,
          'id': _toLocalId(userId, m['id'].toString()),
        });
      }).toList();
    } catch (_) {
      return null;
    }
  }

  Future<bool> uploadLocalCategories(
    List<CategoryModel> categories,
    String userId,
  ) async {
    if (categories.isEmpty) return true;
    try {
      final payload = categories
          .map((c) => {
                'id': _toCloudId(userId, c.id),
                'user_id': userId,
                'name': c.name,
                'type': c.type.name,
                'color': c.colorHex,
                'icon': c.icon,
                'is_default': c.isDefault,
              })
          .toList();
      await _client.from('categories').upsert(payload, onConflict: 'id');
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> saveCategory(CategoryModel c, String userId) async {
    try {
      await _client.from('categories').upsert({
        'id': _toCloudId(userId, c.id),
        'user_id': userId,
        'name': c.name,
        'type': c.type.name,
        'color': c.colorHex,
        'icon': c.icon,
        'is_default': c.isDefault,
      }, onConflict: 'id');
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> deleteCategory(String id, String userId) async {
    try {
      await _client
          .from('categories')
          .delete()
          .eq('user_id', userId)
          .inFilter('id', [_toCloudId(userId, id), id]);
      return true;
    } catch (_) {
      return false;
    }
  }

  // Transactions
  Future<List<TransactionModel>?> fetchTransactions(String userId) async {
    try {
      final data = await _client
          .from('transactions')
          .select()
          .eq('user_id', userId)
          .order('date', ascending: false);
      return (data as List<dynamic>).map((raw) {
        final m = Map<String, dynamic>.from(raw as Map);
        return TransactionModel.fromJson({
          ...m,
          'id': _toLocalId(userId, m['id'].toString()),
        });
      }).toList();
    } catch (_) {
      return null;
    }
  }

  Future<bool> uploadLocalTransactions(
    List<TransactionModel> txs,
    String userId,
  ) async {
    if (txs.isEmpty) return true;
    try {
      final payload = txs
          .map((t) => {
                'id': _toCloudId(userId, t.id),
                'title': t.title,
                'amount': t.amount,
                'type': t.type.name,
                'category_id': t.categoryId,
                'date': t.date,
                'payment_method': t.paymentMethod.wireValue,
                'description': t.notes ?? '',
                'is_demo': t.isDemo,
                'created_at': t.createdAt,
                'user_id': userId,
              })
          .toList();
      await _client.from('transactions').upsert(payload, onConflict: 'id');
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> saveTransaction(TransactionModel t, String userId) async {
    try {
      await _client.from('transactions').upsert({
        'id': _toCloudId(userId, t.id),
        'title': t.title,
        'amount': t.amount,
        'type': t.type.name,
        'category_id': t.categoryId,
        'date': t.date,
        'payment_method': t.paymentMethod.wireValue,
        'description': t.notes ?? '',
        'is_demo': t.isDemo,
        'created_at': t.createdAt,
        'user_id': userId,
      }, onConflict: 'id');
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> deleteTransaction(String id, String userId) async {
    try {
      await _client
          .from('transactions')
          .delete()
          .eq('user_id', userId)
          .inFilter('id', [_toCloudId(userId, id), id]);
      return true;
    } catch (_) {
      return false;
    }
  }

  // Budgets
  Future<List<BudgetModel>?> fetchBudgets(String userId) async {
    try {
      final data = await _client
          .from('budgets')
          .select()
          .eq('user_id', userId);
      return (data as List<dynamic>).map((raw) {
        final m = Map<String, dynamic>.from(raw as Map);
        return BudgetModel.fromJson({
          ...m,
          'id': _toLocalId(userId, m['id'].toString()),
        });
      }).toList();
    } catch (_) {
      return null;
    }
  }

  Future<bool> uploadLocalBudgets(List<BudgetModel> budgets, String userId) async {
    if (budgets.isEmpty) return true;
    try {
      final payload = budgets
          .map((b) => {
                'id': _toCloudId(userId, b.id),
                'category_id': b.categoryId,
                'monthly_limit': b.amount,
                'month': b.month,
                'year': b.year,
                'user_id': userId,
                'created_at': b.createdAt,
              })
          .toList();
      await _client.from('budgets').upsert(payload, onConflict: 'id');
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> saveBudget(BudgetModel b, String userId) async {
    try {
      await _client.from('budgets').upsert({
        'id': _toCloudId(userId, b.id),
        'category_id': b.categoryId,
        'monthly_limit': b.amount,
        'month': b.month,
        'year': b.year,
        'user_id': userId,
        'created_at': b.createdAt,
      }, onConflict: 'id');
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> deleteBudget(String id, String userId) async {
    try {
      await _client
          .from('budgets')
          .delete()
          .eq('user_id', userId)
          .inFilter('id', [_toCloudId(userId, id), id]);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> wipeUserCloudData(String userId) async {
    try {
      await Future.wait([
        _client.from('transactions').delete().eq('user_id', userId),
        _client.from('budgets').delete().eq('user_id', userId),
        _client.from('categories').delete().eq('user_id', userId),
      ]);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> unsubscribeRealtime() async {
    if (_activeChannel != null) {
      try {
        await _client.removeChannel(_activeChannel!);
      } catch (_) {}
      _activeChannel = null;
    }
  }

  void subscribeToUserChanges(
    String userId, {
    required void Function() onTransactionsChange,
    required void Function() onBudgetsChange,
    required void Function() onCategoriesChange,
    required void Function() onProfileChange,
  }) {
    unawaited(unsubscribeRealtime());
    try {
      final ch = _client.channel('cloud_realtime_$userId');
      ch
          .onPostgresChanges(
            event: PostgresChangeEvent.all,
            schema: 'public',
            table: 'transactions',
            filter: PostgresChangeFilter(
              type: PostgresChangeFilterType.eq,
              column: 'user_id',
              value: userId,
            ),
            callback: (_) => onTransactionsChange(),
          )
          .onPostgresChanges(
            event: PostgresChangeEvent.all,
            schema: 'public',
            table: 'budgets',
            filter: PostgresChangeFilter(
              type: PostgresChangeFilterType.eq,
              column: 'user_id',
              value: userId,
            ),
            callback: (_) => onBudgetsChange(),
          )
          .onPostgresChanges(
            event: PostgresChangeEvent.all,
            schema: 'public',
            table: 'categories',
            filter: PostgresChangeFilter(
              type: PostgresChangeFilterType.eq,
              column: 'user_id',
              value: userId,
            ),
            callback: (_) => onCategoriesChange(),
          )
          .onPostgresChanges(
            event: PostgresChangeEvent.update,
            schema: 'public',
            table: 'app_users',
            filter: PostgresChangeFilter(
              type: PostgresChangeFilterType.eq,
              column: 'id',
              value: userId,
            ),
            callback: (_) => onProfileChange(),
          )
          .subscribe();
      _activeChannel = ch;
    } catch (_) {}
  }
}
