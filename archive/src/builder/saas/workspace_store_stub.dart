// Non-web stub for SaasWorkspaceStore — avoids pulling dart:html into
// non-web builds (the test runner). The full store lives in workspace_store.dart
// and is only imported on web via the conditional import throughout the
// builder surface.
//
// This stub implements the SAME public API as the full store so the views
// compile on both web (full store) and VM (this stub). Every method is a
// no-op or returns a sensible default — the web store is the only one that
// does real work.

import 'models.dart';
import 'plans.dart';

/// Stub SaaS workspace store — in-memory, no persistence, no network.
/// Used on non-web platforms where dart:html is unavailable.
class SaasWorkspaceStore {
  Account? _account;
  String? _activeOrgId;
  final List<Organization> _organizations = [];
  final List<void Function()> _listeners = [];

  Account? get account => _account;
  bool get isSignedIn => _account != null;

  // --- organizations -------------------------------------------------------

  List<Organization> get organizations => List.unmodifiable(_organizations);

  Organization? get activeOrganization {
    if (_activeOrgId == null) return null;
    for (final o in _organizations) {
      if (o.id == _activeOrgId) return o;
    }
    return null;
  }

  // ignore: unused_element
  Organization? _findOrg(String id) {
    for (final o in _organizations) {
      if (o.id == id) return o;
    }
    return null;
  }

  Plan get activePlan {
    final org = activeOrganization;
    if (org == null) return PlanCatalog.byId(PlanCatalog.freeId);
    return PlanCatalog.byId(org.planId);
  }

  void addListener(void Function() fn) => _listeners.add(fn);
  void removeListener(void Function() fn) => _listeners.remove(fn);

  void _notify() {
    for (final fn in List.of(_listeners)) {
      fn();
    }
  }

  // --- account -------------------------------------------------------------

  void signIn({required String email, required String name}) {
    _account = Account(
      id: 'a${email.hashCode.abs()}',
      email: email,
      name: name,
      createdAt: DateTime.now(),
    );
    _notify();
  }

  void signOut() {
    _account = null;
    _activeOrgId = null;
    _notify();
  }

  // --- organizations -------------------------------------------------------

  Organization createOrganization({required String name, String? slug}) {
    final now = DateTime.now();
    final org = Organization(
      id: 'o${now.microsecondsSinceEpoch}',
      name: name,
      slug: slug ?? name.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-'),
      planId: PlanCatalog.freeId,
      createdAt: now,
      updatedAt: now,
      members: [
        if (_account != null)
          OrgMember(
            accountId: _account!.id,
            email: _account!.email,
            role: OrgRole.owner,
            joinedAt: now,
          ),
      ],
    );
    _organizations.insert(0, org);
    _activeOrgId = org.id;
    _notify();
    return org;
  }

  // --- members / seats -----------------------------------------------------

  String? inviteMember({required String email, OrgRole role = OrgRole.editor}) {
    final org = activeOrganization;
    if (org == null) return 'No active organization';
    if (org.members.any((m) => m.email == email)) return 'Already a member';
    // Stub: ignore seat limits.
    _updateOrg(org.copyWith(
      members: [
        ...org.members,
        OrgMember(
          accountId: 'a${email.hashCode.abs()}',
          email: email,
          role: role,
          joinedAt: DateTime.now(),
        ),
      ],
    ));
    return null;
  }

  String? removeMember(String accountId) {
    final org = activeOrganization;
    if (org == null) return 'No active organization';
    final member = org.members.where((m) => m.accountId == accountId).firstOrNull;
    if (member == null) return 'Not a member';
    if (member.role == OrgRole.owner &&
        org.members.where((m) => m.role == OrgRole.owner).length == 1) {
      return 'Cannot remove the only owner';
    }
    _updateOrg(org.copyWith(
      members: org.members.where((m) => m.accountId != accountId).toList(),
    ));
    return null;
  }

  // --- projects ------------------------------------------------------------

  String? createProject({required String name}) {
    final org = activeOrganization;
    if (org == null) return 'No active organization';
    final now = DateTime.now();
    _updateOrg(org.copyWith(
      projects: [
        ...org.projects,
        SaasProject(
          id: 'sp${now.microsecondsSinceEpoch}',
          name: name,
          createdAt: now,
          updatedAt: now,
        ),
      ],
    ));
    return null;
  }

  void removeProject(String saasProjectId) {
    final org = activeOrganization;
    if (org == null) return;
    _updateOrg(org.copyWith(
      projects: org.projects.where((p) => p.id != saasProjectId).toList(),
    ));
  }

  /// Links a project to an existing ProjectStore project (the IR document).
  void linkProject(String saasProjectId, String projectStoreId) {
    final org = activeOrganization;
    if (org == null) return;
    _updateOrg(org.copyWith(
      projects: org.projects
          .map((p) => p.id == saasProjectId
              ? p.copyWith(projectStoreId: projectStoreId, updatedAt: DateTime.now())
              : p)
          .toList(),
      updatedAt: DateTime.now(),
    ));
  }

  // --- outputs -------------------------------------------------------------

  void addOutput(String saasProjectId, ProjectOutput output) {
    final org = activeOrganization;
    if (org == null) return;
    final status = activePlan.limits.approvalWorkflow
        ? OutputStatus.draft
        : OutputStatus.approved;
    _updateOrg(org.copyWith(
      projects: org.projects
          .map((p) => p.id == saasProjectId
              ? p.copyWith(
                  outputs: [...p.outputs, output.copyWith(status: status)],
                  updatedAt: DateTime.now(),
                )
              : p)
          .toList(),
      updatedAt: DateTime.now(),
    ));
  }

  void advanceOutput(String saasProjectId, String outputId) {
    final org = activeOrganization;
    if (org == null) return;
    OutputStatus? next(OutputStatus s) => switch (s) {
          OutputStatus.draft => OutputStatus.review,
          OutputStatus.review => OutputStatus.approved,
          OutputStatus.approved => OutputStatus.shipped,
          OutputStatus.shipped => null,
        };
    _updateOrg(org.copyWith(
      projects: org.projects
          .map((p) => p.id == saasProjectId
              ? p.copyWith(
                  outputs: p.outputs
                      .map((o) => o.id == outputId
                          ? o.copyWith(status: next(o.status) ?? o.status)
                          : o)
                      .toList(),
                )
              : p)
          .toList(),
    ));
  }

  // --- hosting -------------------------------------------------------------

  String? upgradeTo(String planId) {
    final org = activeOrganization;
    if (org == null) return 'No active organization';
    _updateOrg(org.copyWith(planId: planId));
    return null;
  }

  void setHosting(DeploymentMode mode) {
    final org = activeOrganization;
    if (org == null) return;
    _updateOrg(org.copyWith(
      hosting: org.hosting.copyWith(mode: mode, deployedAt: DateTime.now()),
    ));
  }

  // --- helpers -------------------------------------------------------------

  void _updateOrg(Organization updated) {
    final idx = _organizations.indexWhere((o) => o.id == updated.id);
    if (idx >= 0) _organizations[idx] = updated;
  }
}
