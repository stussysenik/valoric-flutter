// SaaS ↔ builder linking — the bridge that makes the B2B surface work end to
// end. Verifies that generating an app in the builder links the IR back to the
// SaaS project, that exports create outputs, and that reopening a project loads
// its linked document.

import 'package:flutter_test/flutter_test.dart';
import 'package:valoric/src/builder/project_store.dart';
import 'package:valoric/src/builder/saas/models.dart';
import 'package:valoric/src/builder/saas/plans.dart';
import 'package:valoric/src/builder/saas/workspace_store_stub.dart'
    if (dart.library.html) 'package:valoric/src/builder/saas/workspace_store.dart';

void main() {
  group('SaasWorkspaceStore.linkProject', () {
    test('links a SaaS project to a ProjectStore project id', () {
      final store = SaasWorkspaceStore();
      store.signIn(email: 'ada@team.io', name: 'Ada');
      store.createOrganization(name: 'Ada Corp');

      final err = store.createProject(name: 'My App');
      expect(err, isNull);

      final projectId = store.activeOrganization!.projects.first.id;
      expect(store.activeOrganization!.projects.first.projectStoreId, isNull);

      store.linkProject(projectId, 'p123456');
      expect(store.activeOrganization!.projects.first.projectStoreId, 'p123456');
    });

    test('is a no-op when not signed in', () {
      final store = SaasWorkspaceStore();
      // No sign-in — should not throw.
      store.linkProject('nonexistent', 'p123456');
      expect(store.activeOrganization, isNull);
    });
  });

  group('SaasWorkspaceStore.addOutput', () {
    test('adds an output to the project (auto-approved without workflow)', () {
      final store = SaasWorkspaceStore();
      store.signIn(email: 'ada@team.io', name: 'Ada');
      store.createOrganization(name: 'Ada Corp');
      store.createProject(name: 'My App');

      final projectId = store.activeOrganization!.projects.first.id;
      final output = ProjectOutput(
        id: 'out1',
        name: 'HTML export',
        emitTarget: 'html',
        derivedFromGraphVersion: '{}',
        createdAt: DateTime.now(),
        content: '<html></html>',
      );
      store.addOutput(projectId, output);

      final project = store.activeOrganization!.projects.first;
      expect(project.outputs.length, 1);
      expect(project.outputs.first.name, 'HTML export');
      // Free tier has no approval workflow → auto-approved.
      expect(project.outputs.first.status, OutputStatus.approved);
    });

    test('starts as draft when plan has approval workflow', () {
      final store = SaasWorkspaceStore();
      store.signIn(email: 'ada@team.io', name: 'Ada');
      store.createOrganization(name: 'Ada Corp');
      store.upgradeTo(PlanCatalog.businessId);
      store.createProject(name: 'My App');

      final projectId = store.activeOrganization!.projects.first.id;
      final output = ProjectOutput(
        id: 'out1',
        name: 'HTML export',
        emitTarget: 'html',
        derivedFromGraphVersion: '{}',
        createdAt: DateTime.now(),
      );
      store.addOutput(projectId, output);

      final project = store.activeOrganization!.projects.first;
      expect(project.outputs.first.status, OutputStatus.draft);
    });
  });

  group('ProjectStore.create', () {
    test('creates a project with the given IR and metadata', () {
      final store = ProjectStore();
      final project = store.create(
        name: 'Dashboard',
        prompt: 'A project management dashboard',
        rawJson: '{"v":0,"cells":[],"edges":[],"root":{}}',
      );

      expect(project.name, 'Dashboard');
      expect(project.prompt, 'A project management dashboard');
      expect(project.status.name, 'ready');
      expect(store.projects.length, 1);
    });

    test('findById returns the created project', () {
      final store = ProjectStore();
      final created = store.create(
        name: 'Test',
        prompt: 'test prompt',
        rawJson: '{}',
      );
      expect(store.findById(created.id), isNotNull);
      expect(store.findById(created.id)!.name, 'Test');
    });
  });
}
