// Onboarding + workspace store — the B2B control surface proofs.
//
// Verifies the onboarding widget flow and the store's core invariants:
// sign-in, organization creation, sign-out, plan upgrades.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:valoric/src/builder/saas/onboarding_screen.dart';
import 'package:valoric/src/builder/saas/plans.dart';
import 'package:valoric/src/builder/saas/workspace_store_stub.dart'
    if (dart.library.html) 'package:valoric/src/builder/saas/workspace_store.dart';

void main() {
  group('OnboardingScreen', () {
    testWidgets('valid credentials advance to plan step', (tester) async {
      final store = SaasWorkspaceStore();
      await tester.pumpWidget(
        MaterialApp(
          home: OnboardingScreen(
            store: store,
            onComplete: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField).at(0), 'Ada Lovelace');
      await tester.enterText(find.byType(TextField).at(1), 'ada@team.io');
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      // New step: plan selection comes after account, before workspace.
      expect(find.text('Choose your plan'), findsOneWidget);
      expect(find.text('Free'), findsOneWidget);
      expect(find.text('Pro'), findsOneWidget);
      expect(find.text('Business'), findsOneWidget);
    });

    testWidgets('creating a workspace provisions the free tier', (tester) async {
      final store = SaasWorkspaceStore();
      var completed = false;
      await tester.pumpWidget(
        MaterialApp(
          home: OnboardingScreen(
            store: store,
            onComplete: () => completed = true,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField).at(0), 'Ada Lovelace');
      await tester.enterText(find.byType(TextField).at(1), 'ada@team.io');
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      // Skip past the plan step.
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Enter workspace'));
      await tester.pumpAndSettle();

      expect(store.isSignedIn, isTrue);
      expect(store.activeOrganization, isNotNull);
      expect(store.activeOrganization!.planId, PlanCatalog.freeId);
      expect(completed, isTrue);
    });
  });

  group('SaasWorkspaceStore (core)', () {
    test('sign-in creates the account', () {
      final store = SaasWorkspaceStore();
      expect(store.isSignedIn, isFalse);

      store.signIn(email: 'ada@team.io', name: 'Ada');
      expect(store.isSignedIn, isTrue);
      expect(store.account!.email, 'ada@team.io');
    });

    test('sign-out clears account + active org', () {
      final store = SaasWorkspaceStore();
      store.signIn(email: 'ada@team.io', name: 'Ada');
      store.createOrganization(name: 'Ada Corp');
      store.signOut();

      expect(store.isSignedIn, isFalse);
      expect(store.activeOrganization, isNull);
    });

    test('createOrganization provisions the free tier with the creator as owner',
        () {
      final store = SaasWorkspaceStore();
      store.signIn(email: 'ada@team.io', name: 'Ada');
      final org = store.createOrganization(name: 'Ada Corp');

      expect(org.planId, PlanCatalog.freeId);
      expect(org.members.length, 1);
      expect(org.members.first.role.name, 'owner');
    });

    test('cannot remove the only owner', () {
      final store = SaasWorkspaceStore();
      store.signIn(email: 'ada@team.io', name: 'Ada');
      store.createOrganization(name: 'Ada Corp');

      final owner = store.activeOrganization!.members
          .firstWhere((m) => m.role.name == 'owner');
      final result = store.removeMember(owner.accountId);
      expect(result, isNotNull);
      expect(result!.contains('only owner'), isTrue);
    });

    test('upgradeTo changes the plan', () {
      final store = SaasWorkspaceStore();
      store.signIn(email: 'ada@team.io', name: 'Ada');
      store.createOrganization(name: 'Ada Corp');
      expect(store.activeOrganization!.planId, PlanCatalog.freeId);

      final result = store.upgradeTo(PlanCatalog.proId);
      expect(result, isNull); // success
      expect(store.activeOrganization!.planId, PlanCatalog.proId);
    });
  });
}
