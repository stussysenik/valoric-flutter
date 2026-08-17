// Workspace dashboard — the B2B product surface.
//
// Four tabs over the active organization:
//   - Projects: the apps this team is building (scoped to the org), with the
//     approval-status chain on each output.
//   - Team: seats (members), invite-by-email, the plan's seat limit.
//   - Hosting: managed vs self-hosted, custom domain, region.
//   - Plan: the price ladder, usage vs limits, upgrade.
//
// Everything is driven by [SaasWorkspaceStore]; the generator + [ProjectStore]
// are injected so "New Project" can generate an IR document and link it to the
// SaaS project. All data is local-first — the whole surface works offline.

import 'package:flutter/material.dart';

import '../../ai/generator.dart';
import '../app_theme.dart';
import '../builder_screen.dart';
import '../decision_screen.dart';
import '../project_store.dart';
import '../../realtime/presence.dart';
import '../../realtime/realtime_bus.dart';
import '../../realtime/simulator_transport.dart';
import 'models.dart';
import 'plans.dart';
import 'workspace_store_stub.dart' if (dart.library.html) 'workspace_store.dart';

class WorkspaceDashboard extends StatefulWidget {
  final SaasWorkspaceStore saasStore;
  final ProjectStore projectStore;
  final Generator generator;

  const WorkspaceDashboard({
    super.key,
    required this.saasStore,
    required this.projectStore,
    required this.generator,
  });

  @override
  State<WorkspaceDashboard> createState() => _WorkspaceDashboardState();
}

class _WorkspaceDashboardState extends State<WorkspaceDashboard>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 4, vsync: this);
    widget.saasStore.addListener(_onStoreChange);
  }

  @override
  void dispose() {
    widget.saasStore.removeListener(_onStoreChange);
    _tabs.dispose();
    super.dispose();
  }

  void _onStoreChange() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final org = widget.saasStore.activeOrganization;
    final fg = BuilderTheme.fgOf(context);
    final fgMuted = BuilderTheme.fgMutedOf(context);
    final border = BuilderTheme.borderOf(context);

    if (org == null) {
      return Scaffold(
        body: Center(
          child: Text('No workspace selected.',
              style: TextStyle(color: fgMuted, fontSize: 14)),
        ),
      );
    }

    final plan = PlanCatalog.byId(org.planId);

    return Scaffold(
      body: Column(
        children: [
          _topBar(org, plan, fg, fgMuted, border),
          Expanded(
            child: TabBarView(
              controller: _tabs,
              children: [
                _ProjectsTab(saasStore: widget.saasStore, projectStore: widget.projectStore, generator: widget.generator),
                _TeamTab(saasStore: widget.saasStore),
                _HostingTab(saasStore: widget.saasStore),
                _PlanTab(saasStore: widget.saasStore),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _topBar(Organization org, Plan plan, Color fg, Color fgMuted, Color border) {
    return Container(
      height: 52,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: border))),
      child: Row(
        children: [
          Text(org.name,
              style: TextStyle(color: fg, fontSize: 15, fontWeight: FontWeight.w700)),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            decoration: BoxDecoration(
              color: BuilderTheme.panelRaisedOf(context),
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: border),
            ),
            child: Text(plan.name,
                style: TextStyle(color: fgMuted, fontSize: 11, fontWeight: FontWeight.w600)),
          ),
          const SizedBox(width: 12),
          TabBar(
            controller: _tabs,
            isScrollable: true,
            labelColor: fg,
            unselectedLabelColor: fgMuted,
            indicatorColor: fg,
            labelStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            unselectedLabelStyle: const TextStyle(fontSize: 13),
            tabAlignment: TabAlignment.start,
            tabs: const [
              Tab(text: 'Projects'),
              Tab(text: 'Team'),
              Tab(text: 'Hosting'),
              Tab(text: 'Plan'),
            ],
          ),
          const Spacer(),
          if (widget.saasStore.account != null)
            Text(widget.saasStore.account!.name,
                style: TextStyle(color: fgMuted, fontSize: 12)),
        ],
      ),
    );
  }
}

// --- Projects tab ──────────────────────────────────────────────────────────

class _ProjectsTab extends StatelessWidget {
  final SaasWorkspaceStore saasStore;
  final ProjectStore projectStore;
  final Generator generator;

  const _ProjectsTab({
    required this.saasStore,
    required this.projectStore,
    required this.generator,
  });

  @override
  Widget build(BuildContext context) {
    final org = saasStore.activeOrganization!;
    final fg = BuilderTheme.fgOf(context);
    final fgMuted = BuilderTheme.fgMutedOf(context);
    final fgFaint = BuilderTheme.fgFaintOf(context);
    final border = BuilderTheme.borderOf(context);
    final panelRaised = BuilderTheme.panelRaisedOf(context);

    if (org.projects.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.widgets_outlined, size: 44, color: fgFaint),
            const SizedBox(height: 14),
            Text('No projects yet',
                style: TextStyle(color: fgMuted, fontSize: 15, fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            Text('Create a project to generate an app from a prompt.',
                style: TextStyle(color: fgFaint, fontSize: 13)),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: () => _newProject(context),
              icon: const Icon(Icons.add, size: 16),
              label: const Text('New project'),
            ),
          ],
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: FilledButton.icon(
            onPressed: () => _newProject(context),
            icon: const Icon(Icons.add, size: 16),
            label: const Text('New project'),
          ),
        ),
        const SizedBox(height: 12),
        for (final p in org.projects)
          _projectCard(context, p, fg, fgMuted, fgFaint, border, panelRaised),
      ],
    );
  }

  Widget _projectCard(BuildContext context, SaasProject p, Color fg, Color fgMuted,
      Color fgFaint, Color border, Color panelRaised) {
    final accent = BuilderTheme.accent;
    final hasOutputs = p.outputs.isNotEmpty;
    final shippedCount = p.outputs.where((o) => o.status == OutputStatus.shipped).length;
    // If this project has a linked IR document, "Open" loads it; otherwise it
    // goes to the decision screen to describe the app.
    final linkedProject = p.projectStoreId != null
        ? projectStore.findById(p.projectStoreId!)
        : null;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: panelRaised,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              // Status indicator dot
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: hasOutputs ? accent : fgFaint,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(p.name,
                    style: TextStyle(color: fg, fontSize: 14, fontWeight: FontWeight.w600)),
              ),
              FilledButton(
                onPressed: () {
                  if (linkedProject != null) {
                    // Reopen the existing IR document
                    Navigator.of(context).push<void>(
                      MaterialPageRoute<void>(
                        builder: (_) => BuilderScreen(
                          generator: generator,
                          initialRawJson: linkedProject.rawJson,
                          projectName: p.name,
                          saasStore: saasStore,
                          saasProjectId: p.id,
                          projectStore: projectStore,
                        ),
                      ),
                    );
                  } else {
                    // No IR yet — describe the app
                    Navigator.of(context).push<void>(
                      MaterialPageRoute<void>(
                        builder: (_) => DecisionScreen(
                          generator: generator,
                          projectName: p.name,
                          saasStore: saasStore,
                          saasProjectId: p.id,
                          projectStore: projectStore,
                        ),
                      ),
                    );
                  }
                },
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  minimumSize: Size.zero,
                  textStyle: const TextStyle(fontSize: 12),
                ),
                child: Text(linkedProject != null ? 'Open' : 'Describe'),
              ),
              const SizedBox(width: 8),
              IconButton(
                icon: Icon(Icons.delete_outline, size: 17, color: fgFaint),
                onPressed: () => saasStore.removeProject(p.id),
                tooltip: 'Delete project',
              ),
            ],
          ),
          if (hasOutputs) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Icon(Icons.check_circle_outline, size: 14, color: BuilderTheme.green),
                const SizedBox(width: 6),
                Text(
                  '$shippedCount/${p.outputs.length} shipped',
                  style: TextStyle(color: fgMuted, fontSize: 12),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final o in p.outputs)
                  _outputChip(context, p.id, o, fgMuted, fgFaint, border),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _outputChip(BuildContext context, String projectId, ProjectOutput o,
      Color fgMuted, Color fgFaint, Color border) {
    final accent = BuilderTheme.accent;
    final hasWorkflow = PlanCatalog.byId(saasStore.activeOrganization!.planId)
        .limits
        .approvalWorkflow;
    return GestureDetector(
      onTap: () => _showOutputDetail(context, projectId, o),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Status dot
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: _statusColor(o.status),
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 5),
            Text(o.name, style: TextStyle(color: fgMuted, fontSize: 11)),
            if (hasWorkflow) ...[
              const SizedBox(width: 4),
              _miniPipeline(o.status, fgFaint, border),
            ],
            if (hasWorkflow && o.status != OutputStatus.shipped) ...[
              const SizedBox(width: 4),
              GestureDetector(
                onTap: () => saasStore.advanceOutput(projectId, o.id),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 1),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(3),
                  ),
                  child: Icon(Icons.arrow_forward, size: 11, color: accent),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// A 4-segment mini pipeline showing where this output sits in the chain.
  Widget _miniPipeline(OutputStatus status, Color fgFaint, Color border) {
    final stages = OutputStatus.values; // draft, review, approved, shipped
    final currentIndex = stages.indexOf(status);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < stages.length; i++)
          Container(
            width: 8,
            height: 3,
            margin: EdgeInsets.only(right: i < stages.length - 1 ? 2 : 0),
            decoration: BoxDecoration(
              color: i <= currentIndex
                  ? _statusColor(status).withValues(alpha: 0.6)
                  : border,
              borderRadius: BorderRadius.circular(1),
            ),
          ),
      ],
    );
  }

  Color _statusColor(OutputStatus status) => switch (status) {
        OutputStatus.draft => const Color(0xFF8E8E99),
        OutputStatus.review => const Color(0xFFFBBF24),
        OutputStatus.approved => const Color(0xFF5C7CFF),
        OutputStatus.shipped => BuilderTheme.green,
      };

  void _showOutputDetail(
      BuildContext context, String projectId, ProjectOutput output) {
    final fg = BuilderTheme.fgOf(context);
    final fgMuted = BuilderTheme.fgMutedOf(context);
    final fgFaint = BuilderTheme.fgFaintOf(context);
    final border = BuilderTheme.borderOf(context);
    final panelRaised = BuilderTheme.panelRaisedOf(context);

    final hasWorkflow = PlanCatalog.byId(saasStore.activeOrganization!.planId)
        .limits
        .approvalWorkflow;

    showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.45),
      builder: (ctx) => Dialog(
        child: Container(
          width: 480,
          decoration: BoxDecoration(
            color: panelRaised,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: border),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: _statusColor(output.status),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(output.name,
                          style: TextStyle(
                              color: fg,
                              fontSize: 16,
                              fontWeight: FontWeight.w700)),
                    ),
                    IconButton(
                      icon: Icon(Icons.close, size: 18, color: fgMuted),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              // Approval pipeline visualization
              if (hasWorkflow)
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: _approvalPipeline(output.status, fg, fgMuted, fgFaint, border),
                ),
              // Output metadata
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _metaRow('Type', output.emitTarget, fg, fgFaint),
                    const SizedBox(height: 6),
                    _metaRow('Created', _formatDate(output.createdAt), fg, fgFaint),
                    if (output.content != null) ...[
                      const SizedBox(height: 6),
                      _metaRow('Size', '${output.content!.length} bytes', fg, fgFaint),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),
              // Content preview
              if (output.content != null) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text('Preview',
                      style: TextStyle(
                          color: fgMuted,
                          fontSize: 12,
                          fontWeight: FontWeight.w600)),
                ),
                const SizedBox(height: 6),
                Container(
                  height: 160,
                  margin: const EdgeInsets.symmetric(horizontal: 16),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E1E2E),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: border),
                  ),
                  child: SingleChildScrollView(
                    child: Text(
                      output.content!.length > 1000
                          ? '${output.content!.substring(0, 1000)}…'
                          : output.content!,
                      style: TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 11,
                          color: const Color(0xFFE5E5E8),
                          height: 1.4),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              // Actions
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  border: Border(top: BorderSide(color: border)),
                ),
                child: Row(
                  children: [
                    if (hasWorkflow &&
                        output.status != OutputStatus.shipped) ...[
                      FilledButton.icon(
                        onPressed: () {
                          saasStore.advanceOutput(projectId, output.id);
                          Navigator.pop(ctx);
                        },
                        icon: const Icon(Icons.arrow_forward, size: 14),
                        label: Text(_advanceLabel(output.status)),
                      ),
                      const SizedBox(width: 8),
                    ],
                    const Spacer(),
                    TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('Close'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _approvalPipeline(
      OutputStatus status, Color fg, Color fgMuted, Color fgFaint, Color border) {
    final stages = OutputStatus.values;
    final currentIndex = stages.indexOf(status);
    return Row(
      children: [
        for (var i = 0; i < stages.length; i++) ...[
          // Stage dot
          Column(
            children: [
              Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  color: i <= currentIndex
                      ? _statusColor(status)
                      : fgFaint.withValues(alpha: 0.2),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: i <= currentIndex
                        ? _statusColor(status)
                        : fgFaint.withValues(alpha: 0.4),
                    width: 2,
                  ),
                ),
                child: i < currentIndex
                    ? Icon(Icons.check, size: 12, color: Colors.white)
                    : i == currentIndex
                        ? Icon(Icons.circle, size: 8, color: Colors.white)
                        : null,
              ),
              const SizedBox(height: 4),
              Text(
                _stageLabel(stages[i]),
                style: TextStyle(
                  color: i <= currentIndex ? fg : fgFaint,
                  fontSize: 10,
                  fontWeight:
                      i == currentIndex ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ],
          ),
          // Connector
          if (i < stages.length - 1)
            Expanded(
              child: Container(
                height: 2,
                margin: const EdgeInsets.only(bottom: 18),
                color: i < currentIndex
                    ? _statusColor(status).withValues(alpha: 0.4)
                    : border,
              ),
            ),
        ],
      ],
    );
  }

  String _stageLabel(OutputStatus s) => switch (s) {
        OutputStatus.draft => 'Draft',
        OutputStatus.review => 'Review',
        OutputStatus.approved => 'Approved',
        OutputStatus.shipped => 'Shipped',
      };

  String _advanceLabel(OutputStatus s) => switch (s) {
        OutputStatus.draft => 'Submit for review',
        OutputStatus.review => 'Approve',
        OutputStatus.approved => 'Ship',
        OutputStatus.shipped => 'Shipped',
      };

  Widget _metaRow(String label, String value, Color fg, Color fgFaint) {
    return Row(
      children: [
        SizedBox(
          width: 60,
          child: Text(label, style: TextStyle(color: fgFaint, fontSize: 11)),
        ),
        Text(value,
            style: TextStyle(color: fg, fontSize: 11, fontWeight: FontWeight.w500)),
      ],
    );
  }

  static String _formatDate(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inHours < 1) return '${diff.inMinutes}m ago';
    if (diff.inDays < 1) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return '${dt.month}/${dt.day}/${dt.year}';
  }

  void _newProject(BuildContext context) {
    final controller = TextEditingController();
    final fg = BuilderTheme.fgOf(context);
    final fgMuted = BuilderTheme.fgMutedOf(context);
    final fgFaint = BuilderTheme.fgFaintOf(context);
    final border = BuilderTheme.borderOf(context);
    final panelRaised = BuilderTheme.panelRaisedOf(context);

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: panelRaised,
        title: Text('New project',
            style: TextStyle(color: fg, fontSize: 16, fontWeight: FontWeight.w600)),
        content: TextField(
          controller: controller,
          autofocus: true,
          style: TextStyle(color: fg),
          decoration: InputDecoration(
            hintText: 'e.g. Customer support dashboard',
            hintStyle: TextStyle(color: fgFaint.withValues(alpha: 0.5)),
            enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: border)),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Cancel', style: TextStyle(color: fgMuted)),
          ),
          FilledButton(
            onPressed: () {
              final name = controller.text.trim();
              if (name.isEmpty) return;
              final err = saasStore.createProject(name: name);
              Navigator.pop(ctx);
              if (err != null && context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(err, style: const TextStyle(fontSize: 12))),
                );
              } else if (context.mounted) {
                // Find the project we just created (most recent matching name)
                final org = saasStore.activeOrganization;
                final project = org?.projects.where((p) => p.name == name).lastOrNull;
                // Navigate to DecisionScreen with SaaS context so the builder
                // can link the generated IR back to this project.
                Navigator.of(context).push<void>(
                  MaterialPageRoute<void>(
                    builder: (_) => DecisionScreen(
                      generator: generator,
                      projectName: name,
                      saasStore: saasStore,
                      saasProjectId: project?.id,
                      projectStore: projectStore,
                    ),
                  ),
                );
              }
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }
}

// --- Team tab ───────────────────────────────────────────────────────────────

class _TeamTab extends StatefulWidget {
  final SaasWorkspaceStore saasStore;
  const _TeamTab({required this.saasStore});

  @override
  State<_TeamTab> createState() => _TeamTabState();
}

class _TeamTabState extends State<_TeamTab> {
  RealtimeBus? _bus;

  @override
  void initState() {
    super.initState();
    final org = widget.saasStore.activeOrganization;
    if (org != null && org.members.isNotEmpty) {
      final local = org.members.first;
      _bus = RealtimeBus(
        transport: SimulatorTransport(ghostCount: 2, seed: 42),
        localUserId: local.accountId,
        localName: local.email,
      );
      _bus!.start();
    }
  }

  @override
  void dispose() {
    _bus?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final org = widget.saasStore.activeOrganization!;
    final plan = widget.saasStore.activePlan;
    final fg = BuilderTheme.fgOf(context);
    final fgMuted = BuilderTheme.fgMutedOf(context);
    final fgFaint = BuilderTheme.fgFaintOf(context);
    final border = BuilderTheme.borderOf(context);
    final panelRaised = BuilderTheme.panelRaisedOf(context);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (_bus != null) ...[
          _presenceRibbon(fg, fgMuted, fgFaint),
          const SizedBox(height: 16),
        ],
        Text('Members (${org.members.length}${plan.limits.maxSeats != null ? '/${plan.limits.maxSeats}' : ''})',
            style: TextStyle(color: fg, fontSize: 14, fontWeight: FontWeight.w600)),
        const SizedBox(height: 12),
        for (final m in org.members)
          Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: panelRaised,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: border),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 14,
                  backgroundColor: border,
                  child: Text(m.email.substring(0, 1).toUpperCase(),
                      style: TextStyle(color: fg, fontSize: 12)),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(m.email, style: TextStyle(color: fg, fontSize: 13)),
                      Text(m.role.name,
                          style: TextStyle(color: fgFaint, fontSize: 11)),
                    ],
                  ),
                ),
                if (m.role != OrgRole.owner)
                  IconButton(
                    icon: Icon(Icons.remove_circle_outline, size: 17, color: fgFaint),
                    onPressed: () => widget.saasStore.removeMember(m.accountId),
                    tooltip: 'Remove',
                  ),
              ],
            ),
          ),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: OutlinedButton.icon(
            onPressed: () => _invite(context),
            icon: const Icon(Icons.person_add, size: 16),
            label: const Text('Invite member'),
          ),
        ),
      ],
    );
  }

  Widget _presenceRibbon(Color fg, Color fgMuted, Color fgFaint) {
    return ValueListenableBuilder<Map<String, Presence>>(
      valueListenable: _bus!.presences,
      builder: (context, presences, _) {
        final online = presences.values.toList();
        return Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFF059669).withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: const Color(0xFF059669).withValues(alpha: 0.2)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: Color(0xFF059669),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text('Live',
                      style: TextStyle(
                          color: const Color(0xFF059669),
                          fontSize: 12,
                          fontWeight: FontWeight.w700)),
                  const Spacer(),
                  Text('${online.length} online',
                      style: TextStyle(color: fgFaint, fontSize: 11)),
                ],
              ),
              if (online.isNotEmpty) ...[
                const SizedBox(height: 10),
                Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    for (final p in online)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: p.color,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 5),
                          Text(p.name,
                              style: TextStyle(color: fgMuted, fontSize: 11)),
                        ],
                      ),
                  ],
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  void _invite(BuildContext context) {
    final email = TextEditingController();
    final fg = BuilderTheme.fgOf(context);
    final fgMuted = BuilderTheme.fgMutedOf(context);
    final fgFaint = BuilderTheme.fgFaintOf(context);
    final border = BuilderTheme.borderOf(context);
    final panelRaised = BuilderTheme.panelRaisedOf(context);

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: panelRaised,
        title: Text('Invite member',
            style: TextStyle(color: fg, fontSize: 16, fontWeight: FontWeight.w600)),
        content: TextField(
          controller: email,
          autofocus: true,
          style: TextStyle(color: fg),
          decoration: InputDecoration(
            hintText: 'colleague@team.io',
            hintStyle: TextStyle(color: fgFaint.withValues(alpha: 0.5)),
            enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: border)),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Cancel', style: TextStyle(color: fgMuted)),
          ),
          FilledButton(
            onPressed: () {
              final err = widget.saasStore.inviteMember(email: email.text.trim());
              Navigator.pop(ctx);
              if (err != null && context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(err, style: const TextStyle(fontSize: 12))),
                );
              }
            },
            child: const Text('Invite'),
          ),
        ],
      ),
    );
  }
}

// --- Hosting tab ────────────────────────────────────────────────────────────

class _HostingTab extends StatelessWidget {
  final SaasWorkspaceStore saasStore;
  const _HostingTab({required this.saasStore});

  @override
  Widget build(BuildContext context) {
    final org = saasStore.activeOrganization!;
    final plan = saasStore.activePlan;
    final fg = BuilderTheme.fgOf(context);
    final fgFaint = BuilderTheme.fgFaintOf(context);
    final border = BuilderTheme.borderOf(context);
    final panelRaised = BuilderTheme.panelRaisedOf(context);

    final selfHostOk = plan.limits.selfHosting;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('Hosting',
            style: TextStyle(color: fg, fontSize: 14, fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        Text(
            'Managed hosting runs your apps on Valoric\'s cloud. Self-hosting '
            'deploys to your own infrastructure (Enterprise).',
            style: TextStyle(color: fgFaint, fontSize: 12)),
        const SizedBox(height: 16),
        for (final mode in DeploymentMode.values)
          _hostingOption(context, mode, org.hosting.mode == mode, selfHostOk || mode == DeploymentMode.managed,
              fg, fgFaint, border, panelRaised),
        if (org.hosting.deployedAt != null) ...[
          const SizedBox(height: 16),
          Text(
              'Deployed ${org.hosting.mode.name} · ${org.hosting.region ?? 'us-east-1'}',
              style: TextStyle(color: fgFaint, fontSize: 12)),
        ],
      ],
    );
  }

  Widget _hostingOption(BuildContext context, DeploymentMode mode, bool selected,
      bool enabled, Color fg, Color fgFaint, Color border, Color panelRaised) {
    final label = switch (mode) {
      DeploymentMode.managed => 'Managed hosting',
      DeploymentMode.selfHosted => 'Self-hosting',
    };
    final desc = switch (mode) {
      DeploymentMode.managed => 'Valoric-hosted. Instant deploys, automatic SSL.',
      DeploymentMode.selfHosted => 'Deploy to your VPC / on-prem. Enterprise only.',
    };
    return GestureDetector(
      onTap: enabled ? () => saasStore.setHosting(mode) : null,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: panelRaised,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: selected ? fg : border, width: selected ? 1.5 : 1),
        ),
        child: Row(
          children: [
            Icon(selected ? Icons.radio_button_checked : Icons.radio_button_off,
                size: 18, color: enabled ? fg : fgFaint),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label,
                      style: TextStyle(
                          color: enabled ? fg : fgFaint,
                          fontSize: 14,
                          fontWeight: FontWeight.w600)),
                  Text(desc, style: TextStyle(color: fgFaint, fontSize: 12)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// --- Plan tab ───────────────────────────────────────────────────────────────

class _PlanTab extends StatelessWidget {
  final SaasWorkspaceStore saasStore;
  const _PlanTab({required this.saasStore});

  @override
  Widget build(BuildContext context) {
    final org = saasStore.activeOrganization!;
    final fg = BuilderTheme.fgOf(context);
    final fgMuted = BuilderTheme.fgMutedOf(context);
    final fgFaint = BuilderTheme.fgFaintOf(context);
    final border = BuilderTheme.borderOf(context);
    final panelRaised = BuilderTheme.panelRaisedOf(context);
    final accent = BuilderTheme.accent;

    final plan = saasStore.activePlan;
    final limits = plan.limits;

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text('Plans',
            style: TextStyle(color: fg, fontSize: 18, fontWeight: FontWeight.w700)),
        const SizedBox(height: 4),
        Text('Choose the plan that fits your team.',
            style: TextStyle(color: fgFaint, fontSize: 13)),
        const SizedBox(height: 20),
        // Usage meter — current plan vs limits
        _usageMeter(org, plan, limits, fg, fgMuted, fgFaint, border, panelRaised),
        const SizedBox(height: 24),
        for (final p in PlanCatalog.tiers)
          _planCard(context, p, p.id == org.planId, fg, fgMuted, fgFaint, border, panelRaised, accent),
      ],
    );
  }

  Widget _planCard(BuildContext context, Plan plan, bool current, Color fg,
      Color fgMuted, Color fgFaint, Color border, Color panelRaised, Color accent) {
    final price = plan.isCustom ? 'Custom' : '\$${plan.priceMonthly}';
    final period = plan.isCustom ? '' : '/seat/mo';
    final isPopular = plan.id == PlanCatalog.proId;
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: panelRaised,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: current ? accent : border,
          width: current ? 2 : 1,
        ),
        boxShadow: current
            ? [BoxShadow(color: accent.withValues(alpha: 0.1), blurRadius: 16, offset: const Offset(0, 4))]
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header with plan name and badge
          Container(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: border)),
            ),
            child: Row(
              children: [
                Text(plan.name,
                    style: TextStyle(
                        color: fg, fontSize: 16, fontWeight: FontWeight.w700)),
                if (isPopular) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text('Popular',
                        style: TextStyle(color: accent, fontSize: 10, fontWeight: FontWeight.w600)),
                  ),
                ],
                if (current) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(
                      color: fg.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text('Current',
                        style: TextStyle(color: fg, fontSize: 10, fontWeight: FontWeight.w600)),
                  ),
                ],
                const Spacer(),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(price,
                        style: TextStyle(color: fg, fontSize: 20, fontWeight: FontWeight.w700)),
                    if (period.isNotEmpty)
                      Text(period, style: TextStyle(color: fgFaint, fontSize: 11)),
                  ],
                ),
              ],
            ),
          ),
          // Body with tagline and highlights
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(plan.tagline, style: TextStyle(color: fgMuted, fontSize: 13)),
                const SizedBox(height: 12),
                for (final h in plan.highlights)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 5),
                    child: Row(
                      children: [
                        Icon(Icons.check_circle, size: 14, color: BuilderTheme.green),
                        const SizedBox(width: 8),
                        Expanded(child: Text(h, style: TextStyle(color: fgMuted, fontSize: 12))),
                      ],
                    ),
                  ),
                if (!current) ...[
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () => saasStore.upgradeTo(plan.id),
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        backgroundColor: isPopular ? accent : fg,
                      ),
                      child: Text(plan.isCustom ? 'Contact sales' : 'Upgrade'),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _usageMeter(Organization org, Plan plan, PlanLimits limits, Color fg,
      Color fgMuted, Color fgFaint, Color border, Color panelRaised) {
    final accent = BuilderTheme.accent;
    final items = <_UsageItem>[];

    if (limits.maxProjects != null) {
      items.add(_UsageItem(label: 'Projects', current: org.projects.length, limit: limits.maxProjects!));
    }
    if (limits.maxSeats != null) {
      items.add(_UsageItem(label: 'Seats', current: org.members.length, limit: limits.maxSeats!));
    }
    if (limits.maxAiGensPerMonth != null) {
      items.add(_UsageItem(label: 'AI Gens', current: 0, limit: limits.maxAiGensPerMonth!));
    }

    if (items.isEmpty) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: panelRaised,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.bar_chart_outlined, size: 16, color: accent),
              const SizedBox(width: 8),
              Text('Current Usage', style: TextStyle(color: fg, fontSize: 13, fontWeight: FontWeight.w600)),
              const Spacer(),
              Text(plan.name, style: TextStyle(color: fgFaint, fontSize: 11)),
            ],
          ),
          const SizedBox(height: 14),
          for (final item in items) ...[
            _usageBar(item, fg, fgMuted, fgFaint, accent),
            if (item != items.last) const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }

  Widget _usageBar(_UsageItem item, Color fg, Color fgMuted, Color fgFaint, Color accent) {
    final ratio = item.limit > 0 ? (item.current / item.limit).clamp(0.0, 1.0) : 0.0;
    final isWarning = ratio > 0.7;
    final isCritical = ratio > 0.9;
    final barColor = isCritical ? BuilderTheme.red : (isWarning ? const Color(0xFFFBBF24) : accent);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(item.label, style: TextStyle(color: fgMuted, fontSize: 11)),
            const Spacer(),
            Text('${item.current}/${item.limit}', style: TextStyle(color: fg, fontSize: 11, fontWeight: FontWeight.w600)),
          ],
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: ratio,
            minHeight: 6,
            backgroundColor: fgFaint.withValues(alpha: 0.15),
            valueColor: AlwaysStoppedAnimation(barColor),
          ),
        ),
      ],
    );
  }
}

class _UsageItem {
  final String label;
  final int current;
  final int limit;
  const _UsageItem({required this.label, required this.current, required this.limit});
}
