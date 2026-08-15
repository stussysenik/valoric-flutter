// Plan catalog — the B2B price ladder.
//
// Spec: references/patterns/b2b-saas.md. MicroConf-style anchoring: each tier
// exists to make the next one down look like the obvious choice, with Managed as
// the high-signal enterprise anchor. The free tier is a *trial*, not a plan —
// single player, public-cloud, community support. You pay to operate with a team,
// under your own roof, with compliance.

/// The hard limits a plan imposes. `null` means unlimited.
class PlanLimits {
  final int? maxProjects;
  final int? maxSeats;
  final int? maxDeployments;
  final int? maxAiGensPerMonth;
  final bool privateProjects;
  final bool teamLibraries;
  final bool approvalWorkflow; // draft→review→approved→shipped chain
  final bool sharedComponentLibs;
  final bool auditLog;
  final bool versionHistory;
  final bool managedHosting; // Valoric-hosted
  final bool selfHosting; // VPC / on-prem deploy (the compliance wedge)
  final bool customDomains;
  final bool sso; // SCIM / SAML
  final bool prioritySupport;

  const PlanLimits({
    this.maxProjects,
    this.maxSeats,
    this.maxDeployments,
    this.maxAiGensPerMonth,
    this.privateProjects = false,
    this.teamLibraries = false,
    this.approvalWorkflow = false,
    this.sharedComponentLibs = false,
    this.auditLog = false,
    this.versionHistory = false,
    this.managedHosting = false,
    this.selfHosting = false,
    this.customDomains = false,
    this.sso = false,
    this.prioritySupport = false,
  });
}

/// A single tier in the price ladder.
class Plan {
  final String id;
  final String name;
  final String tagline;
  final int? priceMonthly; // USD/seat/mo; null = custom (contact sales)
  final PlanLimits limits;
  final List<String> highlights;

  const Plan({
    required this.id,
    required this.name,
    required this.tagline,
    required this.limits,
    this.priceMonthly,
    this.highlights = const [],
  });

  bool get isCustom => priceMonthly == null;
}

/// The canonical price ladder. Order matters — UI renders top (most expensive)
/// to bottom so each tier anchors the one below it.
class PlanCatalog {
  static const String freeId = 'free';
  static const String proId = 'pro';
  static const String businessId = 'business';
  static const String managedId = 'managed';

  static const List<Plan> tiers = [
    // ── Managed / Enterprise ──────────────────────────────────────────────
    // The anchor: makes Business look reasonable. Custom-priced, $1k+/mo floor.
    // You don't build the VPC deploy until a Business customer asks (and pays) —
    // but the tier and the architecture exist from day one.
    Plan(
      id: managedId,
      name: 'Managed',
      tagline: 'Self-hosted / VPC. Compliance, dedicated instance, SLA.',
      priceMonthly: null, // custom
      highlights: [
        'Self-hosted or VPC deploy (your cloud)',
        'SCIM / SAML SSO',
        'Dedicated single-tenant instance',
        'Asset approval workflow',
        'Shared component libraries',
        'Audit log + usage metering',
        'Custom emit targets (Three.js, glTF)',
        'SLA + white-glove onboarding',
      ],
      limits: PlanLimits(
        maxProjects: null,
        maxSeats: null,
        maxDeployments: null,
        maxAiGensPerMonth: null,
        privateProjects: true,
        teamLibraries: true,
        approvalWorkflow: true,
        sharedComponentLibs: true,
        auditLog: true,
        versionHistory: true,
        managedHosting: true,
        selfHosting: true,
        customDomains: true,
        sso: true,
        prioritySupport: true,
      ),
    ),

    // ── Business ──────────────────────────────────────────────────────────
    // The team tier. Makes Pro look essential. The asset approval workflow is
    // the feature that turns codegen into an *operating* product for teams.
    Plan(
      id: businessId,
      name: 'Business',
      tagline: 'Approval workflows, shared libraries, audit log.',
      priceMonthly: 79,
      highlights: [
        'Unlimited projects',
        'Up to 25 seats',
        'Asset approval workflow (draft → shipped)',
        'Shared component libraries',
        'Audit log',
        'Version history',
        'Priority support',
      ],
      limits: PlanLimits(
        maxProjects: null,
        maxSeats: 25,
        maxDeployments: null,
        maxAiGensPerMonth: null,
        privateProjects: true,
        teamLibraries: true,
        approvalWorkflow: true,
        sharedComponentLibs: true,
        auditLog: true,
        versionHistory: true,
        managedHosting: true,
        customDomains: true,
        prioritySupport: true,
      ),
    ),

    // ── Pro ───────────────────────────────────────────────────────────────
    // The individual pro. Makes Free feel like a real trial. Live on day one —
    // no "we'll monetize later."
    Plan(
      id: proId,
      name: 'Pro',
      tagline: 'Unlimited projects, team libraries, private work.',
      priceMonthly: 29,
      highlights: [
        'Unlimited projects',
        'Up to 5 seats',
        'Private projects',
        'Team asset libraries',
        'Version history',
        'Email support',
      ],
      limits: PlanLimits(
        maxProjects: null,
        maxSeats: 5,
        maxDeployments: null,
        maxAiGensPerMonth: 500,
        privateProjects: true,
        teamLibraries: true,
        versionHistory: true,
        managedHosting: true,
      ),
    ),

    // ── Free ──────────────────────────────────────────────────────────────
    // The trial. Single player, public-cloud, community support. The wedge that
    // gets a solo user to their first generated app in 60 seconds.
    Plan(
      id: freeId,
      name: 'Free',
      tagline: 'Try it solo. One project, public hosting.',
      priceMonthly: 0,
      highlights: [
        '1 project',
        'Single user',
        'Public-cloud hosting',
        'Community support',
      ],
      limits: PlanLimits(
        maxProjects: 1,
        maxSeats: 1,
        maxDeployments: 1,
        maxAiGensPerMonth: 5,
        managedHosting: true,
      ),
    ),
  ];

  /// Looks up a plan by id, falling back to Free.
  static Plan byId(String id) {
    for (final p in tiers) {
      if (p.id == id) return p;
    }
    return tiers.last; // Free is the last (safest) tier
  }

  /// The next tier up from [id], or null if already at the top.
  static Plan? nextTier(String id) {
    for (var i = 0; i < tiers.length; i++) {
      if (tiers[i].id == id && i > 0) return tiers[i - 1];
    }
    return null;
  }
}
