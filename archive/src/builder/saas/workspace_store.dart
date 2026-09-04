// The SaaS store — owns the signed-in account and the active organization.
//
// This is the B2B control surface, mirroring how `ProjectStore` owns the project
// list. State is an immutable snapshot; every mutation returns and persists a
// new copy, then notifies listeners. On web it survives reload via localStorage.
//
// Single-player first: an account can sign in, create one organization, and use
// the free tier with no network — the whole surface works offline. Seats,
// approval workflows, and managed hosting are data the store already models; the
// backend that enforces them comes when the first Business customer asks.

import 'dart:convert';

import 'models.dart';
import 'plans.dart';
import 'saas_persistence.dart';

/// Holds the signed-in account, all organizations the account belongs to, and
/// which one is active. Persists the whole snapshot to localStorage.
class SaasWorkspaceStore {
  Account? _account;
  String? _activeOrgId;
  final List<Organization> _organizations = [];
  final List<void Function()> _listeners = [];
  final SaasPersistence _persistence = createSaasPersistence();

  SaasWorkspaceStore() {
    _load();
  }

  // --- persistence ───────────────────────────────────────────────────────────

  void _load() {
    final json = _persistence.load();
    if (json == null || json.isEmpty) return;
    try {
      final map = jsonDecode(json) as Map<String, dynamic>;
      _account = Account.fromJson(map['account'] as Map<String, dynamic>? ?? const {});
      _activeOrgId = map['activeOrgId'] as String?;
      for (final o in (map['organizations'] as List? ?? [])) {
        final org = Organization.fromJson(o as Map<String, dynamic>);
        if (org != null) _organizations.add(org);
      }
      // If the active org id no longer exists, clear it.
      if (_activeOrgId != null && _findOrg(_activeOrgId!) == null) {
        _activeOrgId = null;
      }
    } catch (_) {
      // Corrupted data — start clean rather than crash.
    }
  }

  void _save() {
    final map = {
      'account': _account?.toJson(),
      'activeOrgId': _activeOrgId,
      'organizations': _organizations.map((o) => o.toJson()).toList(),
    };
    _persistence.save(jsonEncode(map));
  }

  void _notify() {
    _save();
    for (final fn in List.of(_listeners)) {
      fn();
    }
  }

  void addListener(void Function() fn) => _listeners.add(fn);
  void removeListener(void Function() fn) => _listeners.remove(fn);

  // --- account ───────────────────────────────────────────────────────────────

  Account? get account => _account;
  bool get isSignedIn => _account != null;

  /// Signs in (or up) — creates the account if it doesn't exist yet. Prototype:
  /// no password, the account is the identity. A real auth layer replaces this.
  void signIn({required String email, required String name}) {
    final now = DateTime.now();
    _account = Account(
      id: 'a${email.hashCode.abs()}',
      email: email,
      name: name,
      createdAt: now,
    );
    _notify();
  }

  void signOut() {
    _account = null;
    _activeOrgId = null;
    _notify();
  }

  // --- organizations ─────────────────────────────────────────────────────────

  List<Organization> get organizations => List.unmodifiable(_organizations);

  Organization? get activeOrganization {
    if (_activeOrgId == null) return null;
    return _findOrg(_activeOrgId!);
  }

  Organization? _findOrg(String id) {
    for (final o in _organizations) {
      if (o.id == id) return o;
    }
    return null;
  }

  /// Creates a new organization and makes it active. The creator becomes the
  /// owner seat on the free tier.
  Organization createOrganization({required String name, String? slug}) {
    final now = DateTime.now();
    final orgSlug = slug ?? _slugify(name);
    final org = Organization(
      id: 'o${now.microsecondsSinceEpoch}',
      name: name,
      slug: orgSlug,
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

  /// Switches the active organization.
  void setActiveOrganization(String id) {
    if (_findOrg(id) == null) return;
    _activeOrgId = id;
    _notify();
  }

  /// The plan of the active organization (falls back to Free).
  Plan get activePlan {
    final org = activeOrganization;
    if (org == null) return PlanCatalog.byId(PlanCatalog.freeId);
    return PlanCatalog.byId(org.planId);
  }

  // --- members / seats ───────────────────────────────────────────────────────

  /// Invites a member to the active org by email (prototype: immediate add, no
  /// email send). Enforces the plan's seat limit.
  String? inviteMember({required String email, OrgRole role = OrgRole.editor}) {
    final org = activeOrganization;
    if (org == null) return 'No active organization';
    final limits = activePlan.limits;
    if (limits.maxSeats != null && org.members.length >= limits.maxSeats!) {
      return 'Seat limit reached (${limits.maxSeats}). Upgrade to add more.';
    }
    if (org.members.any((m) => m.email == email)) {
      return 'Already a member';
    }
    final now = DateTime.now();
    _updateOrg(org.copyWith(
      members: [
        ...org.members,
        OrgMember(
          accountId: 'a${email.hashCode.abs()}',
          email: email,
          role: role,
          joinedAt: now,
        ),
      ],
      updatedAt: now,
    ));
    return null; // success
  }

  /// Removes a member from the active org (can't remove the last owner).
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
      updatedAt: DateTime.now(),
    ));
    return null;
  }

  // --- projects ──────────────────────────────────────────────────────────────

  /// Creates a project in the active org. Enforces the plan's project limit.
  String? createProject({required String name}) {
    final org = activeOrganization;
    if (org == null) return 'No active organization';
    final limits = activePlan.limits;
    if (limits.maxProjects != null && org.projects.length >= limits.maxProjects!) {
      return 'Project limit reached (${limits.maxProjects}). Upgrade for more.';
    }
    final now = DateTime.now();
    final project = SaasProject(
      id: 'sp${now.microsecondsSinceEpoch}',
      name: name,
      createdAt: now,
      updatedAt: now,
    );
    _updateOrg(org.copyWith(
      projects: [...org.projects, project],
      updatedAt: now,
    ));
    return null;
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

  void removeProject(String saasProjectId) {
    final org = activeOrganization;
    if (org == null) return;
    _updateOrg(org.copyWith(
      projects: org.projects.where((p) => p.id != saasProjectId).toList(),
      updatedAt: DateTime.now(),
    ));
  }

  // --- outputs (emitted assets) ──────────────────────────────────────────────

  /// Adds a derived output to a project. If the plan has no approval workflow,
  /// the output ships straight to approved; otherwise it starts as draft.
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

  /// Advances an output along the approval chain. Ignored if the plan has no
  /// approval workflow (outputs are auto-approved).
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
                  updatedAt: DateTime.now(),
                )
              : p)
          .toList(),
      updatedAt: DateTime.now(),
    ));
  }

  // --- libraries ─────────────────────────────────────────────────────────────

  String? createLibrary({required String name}) {
    final org = activeOrganization;
    if (org == null) return 'No active organization';
    if (!activePlan.limits.teamLibraries) {
      return 'Team libraries require Pro or above.';
    }
    final now = DateTime.now();
    _updateOrg(org.copyWith(
      libraries: [
        ...org.libraries,
        AssetLibrary(id: 'al${now.microsecondsSinceEpoch}', name: name, createdAt: now),
      ],
      updatedAt: now,
    ));
    return null;
  }

  // --- hosting ───────────────────────────────────────────────────────────────

  /// Upgrades the active org to a plan. Prototype: instant, no payment. A real
  /// Stripe integration replaces this when Pro goes live.
  String? upgradeTo(String planId) {
    final org = activeOrganization;
    if (org == null) return 'No active organization';
    _updateOrg(org.copyWith(planId: planId, updatedAt: DateTime.now()));
    return null;
  }

  /// Sets the hosting mode (managed vs self-hosted) for the active org.
  void setHosting(DeploymentMode mode) {
    final org = activeOrganization;
    if (org == null) return;
    final now = DateTime.now();
    _updateOrg(org.copyWith(
      hosting: org.hosting.copyWith(mode: mode, deployedAt: now),
      updatedAt: now,
    ));
  }

  // --- helpers ───────────────────────────────────────────────────────────────

  void _updateOrg(Organization updated) {
    final idx = _organizations.indexWhere((o) => o.id == updated.id);
    if (idx >= 0) _organizations[idx] = updated;
  }

  static String _slugify(String name) =>
      name.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-').replaceAll(RegExp(r'^-|-\$'), '');
}
