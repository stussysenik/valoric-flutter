import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:valoric/src/ai/mock_generator.dart';
import 'package:valoric/src/billing/billing_client.dart';
import 'package:valoric/src/billing/credit_store.dart';
import 'package:valoric/src/builder/builder_screen.dart';
import 'package:valoric/src/emit/emit.dart';

const key = 'VLR-7K3M-9QP2-XT4N';

Widget galleryWith(List<http.Request> requests) {
  final client = BillingClient(
    baseUrl: Uri.parse('https://valoric.test'),
    client: MockClient((request) async {
      requests.add(request);
      return http.Response('{"remaining":10,"status":"active"}', 200);
    }),
  );
  return MaterialApp(
    home: BuilderScreen(
      generator: const MockGenerator(),
      billingClient: client,
      creditStore: InMemoryCreditStore(key),
    ),
  );
}

void main() {
  testWidgets('idle surface offers every template as a tappable card',
      (tester) async {
    await tester.pumpWidget(galleryWith(<http.Request>[]));
    await tester.pumpAndSettle();

    expect(find.text('Start from a template'), findsOneWidget);
    expect(find.text('Todo List'), findsOneWidget);
    expect(find.text('Expense Tracker'), findsOneWidget);
    expect(find.text('Product Store'), findsOneWidget);
  });

  testWidgets('tapping a template opens a live preview without spending a credit',
      (tester) async {
    final requests = <http.Request>[];
    await tester.pumpWidget(galleryWith(requests));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Todo List'));
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 60));
    }

    expect(find.byType(ValoricApp), findsOneWidget);
    expect(
      requests.where((r) => r.method == 'POST' && r.url.path == '/api/consume'),
      isEmpty,
    );
    expect(find.text('10 credits'), findsOneWidget);
  });

  testWidgets('Templates returns to the gallery after opening an app',
      (tester) async {
    await tester.pumpWidget(galleryWith(<http.Request>[]));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Todo List'));
    await tester.pumpAndSettle();
    expect(find.byType(ValoricApp), findsOneWidget);

    await tester.tap(find.byTooltip('Templates'));
    await tester.pumpAndSettle();

    expect(find.text('Start from a template'), findsOneWidget);
    expect(find.byType(ValoricApp), findsNothing);
  });

  testWidgets('the template prompt lands in the rail for editing', (tester) async {
    await tester.pumpWidget(galleryWith(<http.Request>[]));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Todo List'));
    await tester.pumpAndSettle();

    final field = tester.widget<TextField>(find.byType(TextField).first);
    expect(field.controller!.text, contains('A todo list app'));
  });
}
