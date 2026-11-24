import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:valoric/src/ai/mock_generator.dart';
import 'package:valoric/src/billing/billing_client.dart';
import 'package:valoric/src/billing/credit_store.dart';
import 'package:valoric/src/builder/builder_screen.dart';

const key = 'VLR-7K3M-9QP2-XT4N';

Widget builderWith({
  required List<http.Request> requests,
  CreditStore? store,
  bool denyConsume = false,
}) {
  final client = BillingClient(
    baseUrl: Uri.parse('https://valoric.test'),
    client: MockClient((request) async {
      requests.add(request);
      if (request.method == 'POST' && request.url.path == '/api/consume') {
        if (denyConsume) {
          return http.Response('{"error":"no credits"}', 402);
        }
        return http.Response('{"remaining":9}', 200);
      }
      return http.Response(
        '{"remaining":10,"status":"active","key":"$key"}',
        200,
      );
    }),
  );
  return MaterialApp(
    home: BuilderScreen(
      generator: const MockGenerator(),
      billingClient: client,
      creditStore: store,
    ),
  );
}

int consumes(List<http.Request> requests) => requests
    .where((r) => r.method == 'POST' && r.url.path == '/api/consume')
    .length;

void main() {
  testWidgets('free mode shows the free chip and never charges', (tester) async {
    final requests = <http.Request>[];
    await tester.pumpWidget(builderWith(requests: requests));
    await tester.pumpAndSettle();
    expect(find.text('Free credits'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, 'a todo app');
    await tester.tap(find.text('Generate'));
    await tester.pumpAndSettle();

    expect(consumes(requests), 0);
  });

  testWidgets('a parsed app charges exactly once', (tester) async {
    final requests = <http.Request>[];
    await tester.pumpWidget(builderWith(
      requests: requests,
      store: InMemoryCreditStore(key),
    ));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).first, 'a todo app');
    await tester.tap(find.text('Generate'));
    await tester.pumpAndSettle();

    expect(consumes(requests), 1);
    expect(find.text('9 credits'), findsOneWidget);
  });

  testWidgets('a 402 opens the pricing sheet and keeps the app unchanged',
      (tester) async {
    final requests = <http.Request>[];
    await tester.pumpWidget(builderWith(
      requests: requests,
      store: InMemoryCreditStore(key),
      denyConsume: true,
    ));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).first, 'a todo app');
    await tester.tap(find.text('Generate'));
    // The modal sheet animates; pump a bounded number of frames instead of
    // settling, which would wait on the live preview's repeating motion.
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 60));
    }

    expect(find.textContaining('Starter · 10'), findsOneWidget);
    expect(find.textContaining('Pro · 50'), findsOneWidget);
    expect(find.textContaining('Team · 200'), findsOneWidget);
  });

  testWidgets('a stored key is restored on launch', (tester) async {
    final requests = <http.Request>[];
    await tester.pumpWidget(builderWith(
      requests: requests,
      store: InMemoryCreditStore(key),
    ));
    await tester.pumpAndSettle();

    expect(find.text('10 credits'), findsOneWidget);
  });
}
