// Transaction history: filters, type icons, trial badge, detail expansion,
// running balance, empty state. These tests drive the UI that surfaces the
// credit ledger to the user — a pure widget-level proof against the spec.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:valoric/src/builder/transaction_history.dart';
import 'package:valoric/src/cloud/convex_client.dart';
import 'package:valoric/src/builder/convex_session.dart';

/// A fake ConvexClient that returns canned transaction data. No network.
class _FakeConvexClient extends ConvexClient {
  final List<Map<String, dynamic>> transactions;

  _FakeConvexClient({this.transactions = const []})
      : super(siteUrl: 'http://localhost');

  @override
  Future<List<Map<String, dynamic>>> getTransactions({
    required String userId,
  }) async {
    return transactions;
  }
}

void main() {
  const viewport = Size(800, 600);

  setUp(() {
    final binding = TestWidgetsFlutterBinding.ensureInitialized();
    binding.platformDispatcher.views.first.physicalSize = viewport;
    binding.platformDispatcher.views.first.devicePixelRatio = 1.0;
  });

  tearDown(() {
    final binding = TestWidgetsFlutterBinding.ensureInitialized();
    binding.platformDispatcher.views.first.resetPhysicalSize;
    binding.platformDispatcher.views.first.resetDevicePixelRatio;
  });

  ConvexSession sessionWithUser(String id) {
    final s = ConvexSession();
    s.userId = id;
    s.email = 'test@example.com';
    return s;
  }

  List<Map<String, dynamic>> sampleTxs() {
    final now = DateTime.now().millisecondsSinceEpoch;
    return [
      {
        '_id': 'tx1',
        'amount': 3,
        'reason': 'welcome_trial',
        'createdAt': now - 3600000,
      },
      {
        '_id': 'tx2',
        'amount': -10,
        'reason': 'generate',
        'createdAt': now - 1800000,
      },
      {
        '_id': 'tx3',
        'amount': 100,
        'reason': 'purchase_starter',
        'createdAt': now - 900000,
      },
    ];
  }

  group('TransactionHistory — empty state', () {
    testWidgets('shows empty message when no transactions', (tester) async {
      final client = _FakeConvexClient();
      final session = sessionWithUser('user_1');

      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: TransactionHistory(client: client, session: session),
        ),
      ));
      await tester.pumpAndSettle();

      expect(
        find.textContaining('No transactions yet'),
        findsOneWidget,
      );
      expect(
        find.textContaining('Your credit activity will appear here'),
        findsOneWidget,
      );
    });
  });

  group('TransactionHistory — list + ordering', () {
    testWidgets('shows transactions reverse-chronological', (tester) async {
      final client = _FakeConvexClient(transactions: sampleTxs());
      final session = sessionWithUser('user_1');

      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: TransactionHistory(client: client, session: session),
        ),
      ));
      await tester.pumpAndSettle();

      // Purchase row visible
      expect(find.textContaining('Purchase (Starter)'), findsOneWidget);
      // Newest first: purchase row appears before usage row
      final purchaseY =
          tester.getCenter(find.textContaining('Purchase (Starter)')).dy;
      // Find a "Usage" text that's below the filter pills (y > 80)
      final usageFinder = find.textContaining('Usage');
      var rowUsageY = double.infinity;
      for (final el in usageFinder.evaluate()) {
        final y = tester.getCenter(find.byWidget(el.widget)).dy;
        if (y > 80 && y < rowUsageY) rowUsageY = y;
      }
      expect(purchaseY, lessThan(rowUsageY));
    });

    testWidgets('running balance displayed per row', (tester) async {
      final client = _FakeConvexClient(transactions: sampleTxs());
      final session = sessionWithUser('user_1');

      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: TransactionHistory(client: client, session: session),
        ),
      ));
      await tester.pumpAndSettle();

      // Running balance column: '93 cr', '-7 cr', '3 cr' (newest→oldest)
      expect(find.text('93 cr'), findsOneWidget);
      expect(find.text('-7 cr'), findsOneWidget);
      expect(find.text('3 cr'), findsOneWidget);
    });
  });

  group('TransactionHistory — filters', () {
    testWidgets('All filter shows everything', (tester) async {
      final client = _FakeConvexClient(transactions: sampleTxs());
      final session = sessionWithUser('user_1');

      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: TransactionHistory(client: client, session: session),
        ),
      ));
      await tester.pumpAndSettle();

      // All three visible by default (All filter)
      expect(find.textContaining('Purchase (Starter)'), findsOneWidget);
      expect(find.textContaining('Welcome trial'), findsOneWidget);
    });

    testWidgets('Purchases filter shows only positive amounts',
        (tester) async {
      final client = _FakeConvexClient(transactions: sampleTxs());
      final session = sessionWithUser('user_1');

      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: TransactionHistory(client: client, session: session),
        ),
      ));
      await tester.pumpAndSettle();

      // Tap "Purchases" filter pill (last occurrence to avoid ambiguity)
      await tester.tap(find.text('Purchases').last);
      await tester.pumpAndSettle();

      // Purchase and trial visible, burn hidden
      expect(find.textContaining('Purchase (Starter)'), findsOneWidget);
      expect(find.textContaining('Welcome trial'), findsOneWidget);
      // "Usage" should NOT appear as a transaction row (only as filter pill)
      expect(find.text('Usage').evaluate().length, 1);
    });

    testWidgets('Usage filter shows only negative amounts', (tester) async {
      final client = _FakeConvexClient(transactions: sampleTxs());
      final session = sessionWithUser('user_1');

      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: TransactionHistory(client: client, session: session),
        ),
      ));
      await tester.pumpAndSettle();

      // Tap "Usage" filter
      await tester.tap(find.text('Usage').last);
      await tester.pumpAndSettle();

      // Burn visible as a row (Usage type label + filter pill = 2+)
      expect(find.textContaining('Usage'), findsWidgets);
      expect(find.textContaining('Purchase (Starter)'), findsNothing);
      expect(find.textContaining('Welcome trial'), findsNothing);
    });

    testWidgets('clearing filter shows all again', (tester) async {
      final client = _FakeConvexClient(transactions: sampleTxs());
      final session = sessionWithUser('user_1');

      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: TransactionHistory(client: client, session: session),
        ),
      ));
      await tester.pumpAndSettle();

      // Apply Usage filter, then clear
      await tester.tap(find.text('Usage').last);
      await tester.pumpAndSettle();
      expect(find.textContaining('Purchase (Starter)'), findsNothing);

      await tester.tap(find.text('All').last);
      await tester.pumpAndSettle();
      expect(find.textContaining('Purchase (Starter)'), findsOneWidget);
      // Usage appears as both filter pill and transaction row
      expect(find.textContaining('Usage'), findsWidgets);
    });
  });

  group('TransactionHistory — trial badge + detail', () {
    testWidgets('trial transaction shows TRIAL badge', (tester) async {
      final now = DateTime.now().millisecondsSinceEpoch;
      final client = _FakeConvexClient(transactions: [
        {
          '_id': 'tx1',
          'amount': 3,
          'reason': 'welcome_trial',
          'createdAt': now - 3600000,
        },
      ]);
      final session = sessionWithUser('user_1');

      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: TransactionHistory(client: client, session: session),
        ),
      ));
      await tester.pumpAndSettle();

      expect(find.text('TRIAL'), findsOneWidget);
    });

    testWidgets('tapping a row expands detail, tapping again collapses',
        (tester) async {
      final now = DateTime.now().millisecondsSinceEpoch;
      final client = _FakeConvexClient(transactions: [
        {
          '_id': 'tx1',
          'amount': -10,
          'reason': 'generate',
          'createdAt': now - 900000,
          'meta': {'prompt': 'a chat app'},
        },
      ]);
      final session = sessionWithUser('user_1');

      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: TransactionHistory(client: client, session: session),
        ),
      ));
      await tester.pumpAndSettle();

      // Initially collapsed — no detail
      expect(find.text('Type'), findsNothing);

      // Tap row to expand — use the amount text to target it
      await tester.tap(find.text('-10'));
      await tester.pumpAndSettle();

      // Detail section visible ("Type", "Reason", "Balance after")
      expect(find.text('Type'), findsOneWidget);

      // Tap again to collapse
      await tester.tap(find.text('-10'));
      await tester.pumpAndSettle();

      expect(find.text('Type'), findsNothing);
    });
  });
}
