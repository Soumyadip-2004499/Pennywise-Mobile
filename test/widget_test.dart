import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:pennywise_app/constants/default_data.dart';
import 'package:pennywise_app/main.dart';
import 'package:pennywise_app/models/models.dart';
import 'package:pennywise_app/screens/settings_screen.dart';
import 'package:pennywise_app/services/auth_crypto.dart';
import 'package:pennywise_app/services/financial_engine.dart';
import 'package:pennywise_app/services/formatters.dart';
import 'package:pennywise_app/state/app_state.dart';

void main() {
  group('auth_crypto tests', () {
    test('hashes and verifies cross-platform sha256\$1024 format', () {
      const secret = 'PennyWise@2026';
      final hash = hashPassword(secret);

      expect(hash.startsWith('sha256\$1024\$'), isTrue);
      expect(hash.split('\$').length, equals(4));
      expect(verifyPassword(secret, hash), isTrue);
      expect(verifyPassword('WrongPassword', hash), isFalse);
      expect(verifyPassword(secret, ''), isFalse);
    });

    test('generateUuidV4 returns valid v4 UUID string', () {
      final uuid = generateUuidV4();
      final re = RegExp(
        r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
      );
      expect(re.hasMatch(uuid), isTrue);
    });
  });

  group('formatters tests', () {
    test('formats INR in lakh/crore grouping and USD cleanly', () {
      expect(formatCurrency(125430), equals('₹1,25,430'));
      expect(formatCurrency(-975), equals('-₹975'));
      expect(formatCurrency(1250.5, currencyCode: 'USD', symbol: '\$'), equals('\$1,250.5'));
    });

    test('buildSanitizedCsv neutralizes CSV formula injection characters', () {
      final tx = [
        TransactionModel(
          id: 'tx-1',
          title: '=SUM(A1:A2)',
          amount: 500,
          type: TransactionType.expense,
          categoryId: 'cat-food',
          date: '2026-11-15',
          paymentMethod: PaymentMethod.upi,
          notes: '+cmd|"quoted"',
          createdAt: '2026-11-15T10:00:00Z',
          updatedAt: '2026-11-15T10:00:00Z',
        ),
      ];

      final csv = buildSanitizedCsv(tx, allDefaultCategories);
      final lines = csv.trim().split('\n');
      expect(lines.length, equals(2));
      expect(lines[1], contains('"\'=SUM(A1:A2)"'));
      expect(lines[1], contains('"\'+cmd|""quoted"""'));
      expect(lines[1], contains('"Food & Dining"'));
    });
  });

  group('financial_engine tests', () {
    test('handles zero income without NaN and computes period savings', () {
      final ref = DateTime(2026, 11, 20);
      final tx = [
        const TransactionModel(
          id: 'tx-1',
          title: 'Dinner',
          amount: 975,
          type: TransactionType.expense,
          categoryId: 'cat-food',
          date: '2026-11-12',
          paymentMethod: PaymentMethod.upi,
          createdAt: '2026-11-12T10:00:00Z',
          updatedAt: '2026-11-12T10:00:00Z',
        ),
      ];

      final summary = calculateSummaryMetrics(
        tx,
        TimePeriod.thisMonth,
        refDate: ref,
      );

      expect(summary.totalIncome, equals(0));
      expect(summary.totalExpenses, equals(975));
      expect(summary.periodSavings, equals(-975));
      expect(summary.savingsRate, equals(0));
      expect(summary.availableBalance, equals(-975));
    });

    test('computes budget utilization status across thresholds', () {
      final tx = [
        const TransactionModel(
          id: 'tx-1',
          title: 'Groceries',
          amount: 5500,
          type: TransactionType.expense,
          categoryId: 'cat-food',
          date: '2026-11-05',
          paymentMethod: PaymentMethod.upi,
          createdAt: '2026-11-05T10:00:00Z',
          updatedAt: '2026-11-05T10:00:00Z',
        ),
        const TransactionModel(
          id: 'tx-2',
          title: 'Cab',
          amount: 4000,
          type: TransactionType.expense,
          categoryId: 'cat-trans',
          date: '2026-11-06',
          paymentMethod: PaymentMethod.creditCard,
          createdAt: '2026-11-06T10:00:00Z',
          updatedAt: '2026-11-06T10:00:00Z',
        ),
      ];

      final budgets = [
        const BudgetModel(
          id: 'bg-all',
          amount: 10000,
          month: 11,
          year: 2026,
          createdAt: '2026-11-01T00:00:00Z',
          updatedAt: '2026-11-01T00:00:00Z',
        ),
        const BudgetModel(
          id: 'bg-food',
          categoryId: 'cat-food',
          amount: 5000,
          month: 11,
          year: 2026,
          createdAt: '2026-11-01T00:00:00Z',
          updatedAt: '2026-11-01T00:00:00Z',
        ),
      ];

      final utils = calculateBudgetUtilization(
        budgets,
        tx,
        allDefaultCategories,
        targetMonth: 11,
        targetYear: 2026,
      );

      expect(utils.length, equals(2));
      expect(utils[0].spent, equals(9500));
      expect(utils[0].status, equals(BudgetStatus.high));
      expect(utils[1].spent, equals(5500));
      expect(utils[1].status, equals(BudgetStatus.exceeded));

      final insights = generateSmartInsights(
        tx,
        budgets,
        allDefaultCategories,
        refDate: DateTime(2026, 11, 15),
      );
      expect(insights, isNotEmpty);
      expect(insights.any((i) => i.id.contains('budget-exceeded')), isTrue);
    });
  });

  group('offline sync queue tests', () {
    test('queues offline mutations durably across app restarts', () async {
      SharedPreferences.setMockInitialValues({});
      final state1 = AppState(enableAutoSyncTimer: false);
      await state1.init();

      final reg = await state1.register(
        firstName: 'Soumyadip',
        lastName: 'Chattopadhyay',
        welcomeName: 'Soumyadip',
        username: 'offline_tester',
        password: 'password123',
        useOffline: true,
      );
      expect(reg.success, isTrue);
      expect(state1.hasPendingSync, isTrue);

      state1.addTransaction(
        title: 'Offline Coffee',
        amount: 240,
        type: TransactionType.expense,
        categoryId: 'cat-food',
        date: '2026-12-27',
        paymentMethod: PaymentMethod.upi,
      );
      expect(state1.transactions.length, equals(1));
      expect(state1.hasPendingSync, isTrue);
      state1.dispose();

      // Re-open app from fresh SharedPreferences state
      final state2 = AppState(enableAutoSyncTimer: false);
      await state2.init();
      expect(state2.currentUser?.username, equals('offline_tester'));
      expect(state2.transactions.length, equals(1));
      expect(state2.transactions.first.title, equals('Offline Coffee'));
      expect(state2.hasPendingSync, isTrue);
      state2.dispose();
    });
  });

  group('PennyWiseApp widget smoke test', () {
    testWidgets('shows persistent auth gate on fresh install and switches smoothly to Create Account',
        (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.reset);

      final appState = AppState(enableAutoSyncTimer: false);
      addTearDown(appState.dispose);
      await appState.init();

      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: appState,
          child: const PennyWiseApp(),
        ),
      );
      await tester.pumpAndSettle();

      // Starts on Login mode when no local session exists
      expect(find.text('Login'), findsWidgets);
      expect(find.text('Create Account'), findsOneWidget);
      expect(find.text('First Name'), findsNothing);

      // Switch to Create Account
      await tester.tap(find.text('Create Account'));
      await tester.pumpAndSettle();

      expect(find.text('First Name'), findsOneWidget);
      expect(find.text('Last Name'), findsOneWidget);
      expect(find.text('Name to be shown in welcome page'), findsOneWidget);
      expect(find.text('Confirm Password'), findsOneWidget);
    });

    testWidgets('persisted user session opens Welcome back screen then single circle reveals Overview',
        (WidgetTester tester) async {
      final persistedUser = AuthUser(
        id: '11111111-1111-4111-8111-111111111111',
        username: 'soumyadip_chattopadhyay',
        firstName: 'Soumyadip',
        lastName: 'Chattopadhyay',
        welcomeName: 'Soumyadip',
        createdAt: '2026-12-26T00:00:00Z',
        isOfflineAccount: true,
      );

      SharedPreferences.setMockInitialValues({
        'pennywise_v1_auth_user': jsonEncode(persistedUser.toJson()),
      });
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(tester.view.reset);

      final appState = AppState(enableAutoSyncTimer: false);
      addTearDown(appState.dispose);
      await appState.init();

      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: appState,
          child: const PennyWiseApp(),
        ),
      );

      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Welcome back'), findsOneWidget);
      expect(find.text('Soumyadip'), findsOneWidget);

      // Advance past loading (1900ms) + single circle expansion (950ms)
      await tester.pump(const Duration(milliseconds: 1950));
      await tester.pump(const Duration(milliseconds: 1050));
      await tester.pump(const Duration(milliseconds: 120));

      expect(find.text('Overview'), findsWidgets);
      expect(find.text('Welcome back, Soumyadip'), findsOneWidget);
      expect(find.text('Welcome'), findsNothing); // Welcome tab removed from nav

      // Dismiss onboarding card using "Explore with Sample Data" and verify ledger updates
      await tester.tap(find.text('Explore with Sample Data'));
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.text('Explore with Sample Data'), findsNothing);

      // Navigate across bottom nav tabs to test origin-based circle reveal transitions
      await tester.tap(find.text('Ledger'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text('Transactions'), findsWidgets);

      await tester.tap(find.text('Budgets'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text('Budgets & Limits'), findsWidgets);

      await tester.tap(find.text('Analytics'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text('Analytics'), findsWidgets);

      // Tap Inspect on the Analytics chart card to verify in-place expansion
      await tester.tap(find.text('Inspect').first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 520));
      expect(find.textContaining('Tap any'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.close_rounded).last);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 420));

      // Tap TopBar Theme Toggle and verify single-circle switch to Dark Mode
      await tester.tap(find.byIcon(Icons.nightlight_round).first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 750));
      expect(appState.settings.theme, equals(ThemePreference.dark));

      // Open "+ Add" smooth transaction modal and verify Expense/Income toggle renders
      await tester.tap(find.text('Add'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('New Transaction'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.close_rounded).last);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      await tester.tap(find.text('More'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(find.text('Categories').last);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text('Categories'), findsWidgets);

      await tester.tap(find.text('More'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(find.text('Settings').last);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text('Supabase Cloud Database'), findsOneWidget);

      final settingsList = find.descendant(
        of: find.byType(SettingsScreen),
        matching: find.byType(ListView),
      );
      await tester.drag(settingsList, const Offset(0, -1200));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.drag(settingsList, const Offset(0, -1200));
      await tester.pump(const Duration(milliseconds: 200));
      expect(
        find.text('© 2026 PennyWise. All rights reserved. Owned by Soumyadip & Kavya'),
        findsWidgets,
      );
    });
  });
}
