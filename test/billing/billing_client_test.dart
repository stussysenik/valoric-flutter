import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:valoric/src/billing/billing_client.dart';
import 'package:valoric/src/billing/packages.dart';

BillingClient clientThat(http.Response Function(http.Request) respond) =>
    BillingClient(
      baseUrl: Uri.parse('https://valoric.test'),
      client: MockClient((request) async => respond(request)),
    );

void main() {
  test('createCheckout posts the package id and returns the hosted URL', () async {
    final client = clientThat((request) {
      expect(request.url.path, '/api/create-checkout-session');
      expect(jsonDecode(request.body)['packageId'], 'starter');
      return http.Response(
        jsonEncode({'url': 'https://checkout.stripe.test/x'}),
        200,
      );
    });

    expect(
      (await client.createCheckout('starter')).toString(),
      'https://checkout.stripe.test/x',
    );
  });

  test('licenseForSession returns null while the webhook is pending', () async {
    final client = clientThat(
      (_) => http.Response('{"error":"pending"}', 404),
    );
    expect(await client.licenseForSession('cs_test_1'), isNull);
  });

  test('consume returns the remaining credits', () async {
    final client = clientThat(
      (_) => http.Response('{"remaining":9}', 200),
    );
    expect(await client.consume('VLR-7K3M-9QP2-XT4N'), 9);
  });

  test('consume maps 402 to InsufficientCredits', () async {
    final client = clientThat(
      (_) => http.Response('{"error":"no credits"}', 402),
    );
    expect(
      () => client.consume('VLR-7K3M-9QP2-XT4N'),
      throwsA(isA<InsufficientCredits>()),
    );
  });

  test('a 500 maps to ServerFailure, not a crash', () async {
    final client = clientThat((_) => http.Response('boom', 500));
    expect(
      () => client.balance('VLR-7K3M-9QP2-XT4N'),
      throwsA(isA<ServerFailure>()),
    );
  });

  test('a socket error maps to NetworkFailure', () async {
    final client = BillingClient(
      baseUrl: Uri.parse('https://valoric.test'),
      client: MockClient((_) async => throw const SocketException('down')),
    );
    expect(
      () => client.balance('VLR-7K3M-9QP2-XT4N'),
      throwsA(isA<NetworkFailure>()),
    );
  });

  test('the pack table matches the API amounts', () {
    expect(
      creditPackages.map((p) => '${p.id}:${p.priceCents}'),
      ['starter:900', 'pro:3900', 'team:14900'],
    );
  });
}
