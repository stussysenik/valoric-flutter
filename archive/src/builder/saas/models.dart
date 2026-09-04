// B2B SaaS data model — the asset graph.
//
// Spec: references/patterns/asset-graph.md + b2b-saas.md (the recon bench).
// The asset graph is the B2B data core: every organization is a tenant, every
// project holds an IR graph + derived outputs, outputs flow through an approval
// chain, and assets live in many-to-many libraries. All types are immutable and
// JSON-serializable so the store can persist them as a single snapshot — the
// same `state = fold(ledger)` discipline the kernel uses for apps, applied to the
// SaaS surface.
//
// This layer is additive: it references the existing ProjectStore projects by id
// (the IR documents the builder already knows how to render) and adds the org /
// seat / output / library scaffolding around them.

/// A user account. Single-player first — an account can exist before it joins
/// any organization (the free tier is a solo player).
class Account {
  final String id;
  final String email;
  final String name;
  final String? avatarUrl;
  final DateTime createdAt;

  const Account({
    required this.id,
    required this.email,
    required this.name,
    required this.createdAt,
    this.avatarUrl,
  });

  Account copyWith({String? name, String? avatarUrl}) => Account(
        id: id,
        email: email,
        name: name ?? this.name,
        avatarUrl: avatarUrl ?? this.avatarUrl,
        createdAt: createdAt,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'email': email,
        'name': name,
        'avatarUrl': avatarUrl,
        'createdAt': createdAt.toIso8601String(),
      };

  static Account? fromJson(Map<String, dynamic> json) {
    try {
      return Account(
        id: json['id'] as String,
        email: json['email'] as String,
        name: json['name'] as String? ?? '',
        avatarUrl: json['avatarUrl'] as String?,
        createdAt: DateTime.parse(json['createdAt'] as String),
      );
    } catch (_) {
      return null;
    }
  }
}

/// Seat role within an organization. The B2B permission model.
enum OrgRole { owner, admin, editor, viewer }

/// A member (seat) in an organization. The edge between an account and an org.
class OrgMember {
  final String accountId;
  final String email;
  final OrgRole role;
  final DateTime joinedAt;

  const OrgMember({
    required this.accountId,
    required this.email,
    required this.role,
    required this.joinedAt,
  });

  OrgMember copyWith({OrgRole? role}) => OrgMember(
        accountId: accountId,
        email: email,
        role: role ?? this.role,
        joinedAt: joinedAt,
      );

  Map<String, dynamic> toJson() => {
        'accountId': accountId,
        'email': email,
        'role': role.name,
        'joinedAt': joinedAt.toIso8601String(),
      };

  static OrgMember? fromJson(Map<String, dynamic> json) {
    try {
      return OrgMember(
        accountId: json['accountId'] as String,
        email: json['email'] as String,
        role: OrgRole.values
            .firstWhere((r) => r.name == json['role'], orElse: () => OrgRole.viewer),
        joinedAt: DateTime.parse(json['joinedAt'] as String),
      );
    } catch (_) {
      return null;
    }
  }
}

/// Output status — the B2B approval chain (Goodreads "shelf" model).
/// Draft → review → approved → shipped. The compliance workflow enterprise buys.
enum OutputStatus { draft, review, approved, shipped }

/// A single review/approval decision on an output (Letterboxd review model).
class OutputFeedback {
  final String id;
  final String authorId;
  final String comment;
  final bool approved;
  final DateTime createdAt;

  const OutputFeedback({
    required this.id,
    required this.authorId,
    required this.comment,
    required this.approved,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'authorId': authorId,
        'comment': comment,
        'approved': approved,
        'createdAt': createdAt.toIso8601String(),
      };

  static OutputFeedback? fromJson(Map<String, dynamic> json) {
    try {
      return OutputFeedback(
        id: json['id'] as String,
        authorId: json['authorId'] as String,
        comment: json['comment'] as String? ?? '',
        approved: json['approved'] as bool,
        createdAt: DateTime.parse(json['createdAt'] as String),
      );
    } catch (_) {
      return null;
    }
  }
}

/// An emitted asset derived from a graph version. Outputs are *derived*, not
/// authored — regenerate the graph, regenerate the asset. Provenance
/// (derivedFrom + emitter + approval) is the enterprise audit trail.
class ProjectOutput {
  final String id;
  final String name;
  final String emitTarget; // 'svg' | 'html' | 'png' | 'svelte' | 'flutter' | 'three' | 'glb'
  final String derivedFromGraphVersion;
  final OutputStatus status;
  final List<OutputFeedback> feedback;
  final String? content; // rendered content or asset reference
  final DateTime createdAt;

  const ProjectOutput({
    required this.id,
    required this.name,
    required this.emitTarget,
    required this.derivedFromGraphVersion,
    required this.createdAt,
    this.status = OutputStatus.draft,
    this.feedback = const [],
    this.content,
  });

  ProjectOutput copyWith({
    OutputStatus? status,
    List<OutputFeedback>? feedback,
    String? content,
  }) =>
      ProjectOutput(
        id: id,
        name: name,
        emitTarget: emitTarget,
        derivedFromGraphVersion: derivedFromGraphVersion,
        status: status ?? this.status,
        feedback: feedback ?? this.feedback,
        content: content ?? this.content,
        createdAt: createdAt,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'emitTarget': emitTarget,
        'derivedFromGraphVersion': derivedFromGraphVersion,
        'status': status.name,
        'feedback': feedback.map((f) => f.toJson()).toList(),
        'content': content,
        'createdAt': createdAt.toIso8601String(),
      };

  static ProjectOutput? fromJson(Map<String, dynamic> json) {
    try {
      return ProjectOutput(
        id: json['id'] as String,
        name: json['name'] as String? ?? 'Untitled',
        emitTarget: json['emitTarget'] as String? ?? 'html',
        derivedFromGraphVersion: json['derivedFromGraphVersion'] as String? ?? '',
        status: OutputStatus.values
            .firstWhere((s) => s.name == json['status'], orElse: () => OutputStatus.draft),
        feedback: (json['feedback'] as List? ?? [])
            .map((f) => OutputFeedback.fromJson(f as Map<String, dynamic>))
            .whereType<OutputFeedback>()
            .toList(),
        content: json['content'] as String?,
        createdAt: DateTime.parse(json['createdAt'] as String),
      );
    } catch (_) {
      return null;
    }
  }
}

/// A valoric project scoped to an organization. Wraps an IR document (referenced
/// by [projectStoreId] into the existing ProjectStore) plus its derived outputs.
class SaasProject {
  final String id;
  final String name;
  final String? projectStoreId;
  final List<ProjectOutput> outputs;
  final DateTime createdAt;
  final DateTime updatedAt;

  const SaasProject({
    required this.id,
    required this.name,
    required this.createdAt,
    required this.updatedAt,
    this.projectStoreId,
    this.outputs = const [],
  });

  SaasProject copyWith({
    String? name,
    String? projectStoreId,
    List<ProjectOutput>? outputs,
    DateTime? updatedAt,
  }) =>
      SaasProject(
        id: id,
        name: name ?? this.name,
        projectStoreId: projectStoreId ?? this.projectStoreId,
        outputs: outputs ?? this.outputs,
        createdAt: createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'projectStoreId': projectStoreId,
        'outputs': outputs.map((o) => o.toJson()).toList(),
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  static SaasProject? fromJson(Map<String, dynamic> json) {
    try {
      return SaasProject(
        id: json['id'] as String,
        name: json['name'] as String? ?? 'Untitled',
        projectStoreId: json['projectStoreId'] as String?,
        outputs: (json['outputs'] as List? ?? [])
            .map((o) => ProjectOutput.fromJson(o as Map<String, dynamic>))
            .whereType<ProjectOutput>()
            .toList(),
        createdAt: DateTime.parse(json['createdAt'] as String),
        updatedAt: DateTime.parse(json['updatedAt'] as String),
      );
    } catch (_) {
      return null;
    }
  }
}

/// A library entry — the many-to-many membership (are.na model). An output can
/// live in many libraries; a library holds many entries.
class LibraryEntry {
  final String outputId;
  final List<String> tags;
  final String addedBy;
  final DateTime addedAt;

  const LibraryEntry({
    required this.outputId,
    required this.addedBy,
    required this.addedAt,
    this.tags = const [],
  });

  Map<String, dynamic> toJson() => {
        'outputId': outputId,
        'tags': tags,
        'addedBy': addedBy,
        'addedAt': addedAt.toIso8601String(),
      };

  static LibraryEntry? fromJson(Map<String, dynamic> json) {
    try {
      return LibraryEntry(
        outputId: json['outputId'] as String,
        tags: (json['tags'] as List? ?? []).cast<String>(),
        addedBy: json['addedBy'] as String,
        addedAt: DateTime.parse(json['addedAt'] as String),
      );
    } catch (_) {
      return null;
    }
  }
}

/// A cross-project asset collection (Eagle library / are.na channel).
class AssetLibrary {
  final String id;
  final String name;
  final List<LibraryEntry> entries;
  final DateTime createdAt;

  const AssetLibrary({
    required this.id,
    required this.name,
    required this.createdAt,
    this.entries = const [],
  });

  AssetLibrary copyWith({String? name, List<LibraryEntry>? entries}) => AssetLibrary(
        id: id,
        name: name ?? this.name,
        entries: entries ?? this.entries,
        createdAt: createdAt,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'entries': entries.map((e) => e.toJson()).toList(),
        'createdAt': createdAt.toIso8601String(),
      };

  static AssetLibrary? fromJson(Map<String, dynamic> json) {
    try {
      return AssetLibrary(
        id: json['id'] as String,
        name: json['name'] as String? ?? 'Untitled',
        entries: (json['entries'] as List? ?? [])
            .map((e) => LibraryEntry.fromJson(e as Map<String, dynamic>))
            .whereType<LibraryEntry>()
            .toList(),
        createdAt: DateTime.parse(json['createdAt'] as String),
      );
    } catch (_) {
      return null;
    }
  }
}

/// Deployment mode — the managed-hosting wedge.
enum DeploymentMode { managed, selfHosted }

/// Hosting configuration for an organization (the managed-hosting surface).
class HostingConfig {
  final DeploymentMode mode;
  final String? domain; // custom domain (managed tier)
  final String? region; // cloud region (managed tier)
  final DateTime? deployedAt;

  const HostingConfig({
    this.mode = DeploymentMode.managed,
    this.domain,
    this.region,
    this.deployedAt,
  });

  HostingConfig copyWith({
    DeploymentMode? mode,
    String? domain,
    String? region,
    DateTime? deployedAt,
  }) =>
      HostingConfig(
        mode: mode ?? this.mode,
        domain: domain ?? this.domain,
        region: region ?? this.region,
        deployedAt: deployedAt ?? this.deployedAt,
      );

  Map<String, dynamic> toJson() => {
        'mode': mode.name,
        'domain': domain,
        'region': region,
        'deployedAt': deployedAt?.toIso8601String(),
      };

  static HostingConfig? fromJson(Map<String, dynamic> json) {
    try {
      return HostingConfig(
        mode: DeploymentMode.values
            .firstWhere((m) => m.name == json['mode'], orElse: () => DeploymentMode.managed),
        domain: json['domain'] as String?,
        region: json['region'] as String?,
        deployedAt: json['deployedAt'] != null
            ? DateTime.parse(json['deployedAt'] as String)
            : null,
      );
    } catch (_) {
      return null;
    }
  }
}

/// The organization — the tenant, the managed-hosting customer, the unit the
/// whole B2B surface is built around.
class Organization {
  final String id;
  final String name;
  final String slug;
  final String planId;
  final List<OrgMember> members;
  final List<SaasProject> projects;
  final List<AssetLibrary> libraries;
  final HostingConfig hosting;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Organization({
    required this.id,
    required this.name,
    required this.slug,
    required this.planId,
    required this.createdAt,
    required this.updatedAt,
    this.members = const [],
    this.projects = const [],
    this.libraries = const [],
    this.hosting = const HostingConfig(),
  });

  Organization copyWith({
    String? name,
    String? slug,
    String? planId,
    List<OrgMember>? members,
    List<SaasProject>? projects,
    List<AssetLibrary>? libraries,
    HostingConfig? hosting,
    DateTime? updatedAt,
  }) =>
      Organization(
        id: id,
        name: name ?? this.name,
        slug: slug ?? this.slug,
        planId: planId ?? this.planId,
        members: members ?? this.members,
        projects: projects ?? this.projects,
        libraries: libraries ?? this.libraries,
        hosting: hosting ?? this.hosting,
        createdAt: createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'slug': slug,
        'planId': planId,
        'members': members.map((m) => m.toJson()).toList(),
        'projects': projects.map((p) => p.toJson()).toList(),
        'libraries': libraries.map((l) => l.toJson()).toList(),
        'hosting': hosting.toJson(),
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  static Organization? fromJson(Map<String, dynamic> json) {
    try {
      return Organization(
        id: json['id'] as String,
        name: json['name'] as String? ?? 'Untitled',
        slug: json['slug'] as String? ?? 'org',
        planId: json['planId'] as String? ?? 'free',
        members: (json['members'] as List? ?? [])
            .map((m) => OrgMember.fromJson(m as Map<String, dynamic>))
            .whereType<OrgMember>()
            .toList(),
        projects: (json['projects'] as List? ?? [])
            .map((p) => SaasProject.fromJson(p as Map<String, dynamic>))
            .whereType<SaasProject>()
            .toList(),
        libraries: (json['libraries'] as List? ?? [])
            .map((l) => AssetLibrary.fromJson(l as Map<String, dynamic>))
            .whereType<AssetLibrary>()
            .toList(),
        hosting: HostingConfig.fromJson((json['hosting'] as Map<String, dynamic>?) ??
                const {}) ??
            const HostingConfig(),
        createdAt: DateTime.parse(json['createdAt'] as String),
        updatedAt: DateTime.parse(json['updatedAt'] as String),
      );
    } catch (_) {
      return null;
    }
  }
}
