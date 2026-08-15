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
import 'models.dart';
import 'plans.dart';
import 'workspace_store.dart';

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
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: panelRaised,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(p.name,
                    style: TextStyle(color: fg, fontSize: 14, fontWeight: FontWeight.w600)),
              ),
              if (p.projectStoreId != null)
                TextButton(
                  onPressed: () => Navigator.of(context).push<void>(
                    MaterialPageRoute<void>(
                      builder: (_) => BuilderScreen(generator: generator),
                    ),
                  ),
                  child: const Text('Open', style: TextStyle(fontSize: 12)),
                ),
              IconButton(
                icon: Icon(Icons.delete_outline, size: 17, color: fgFaint),
                onPressed: () => saasStore.removeProject(p.id),
                tooltip: 'Delete project',
              ),
            ],
          ),
          if (p.outputs.isNotEmpty) ...[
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
    final label = switch (o.status) {
      OutputStatus.draft => 'Draft',
      OutputStatus.review => 'In review',
      OutputStatus.approved => 'Approved',
      OutputStatus.shipped => 'Shipped',
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('${o.name} · $label',
              style: TextStyle(color: fgMuted, fontSize: 11)),
          if (PlanCatalog.byId(saasStore.activeOrganization!.planId)
              .limits
              .approvalWorkflow &&
              o.status != OutputStatus.shipped) ...[
            const SizedBox(width: 4),
            GestureDetector(
              onTap: () => saasStore.advanceOutput(projectId, o.id),
              child: Icon(Icons.chevron_right, size: 14, color: fgFaint),
            ),
          ],
        ],
      ),
    );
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
                // Navigate to DecisionScreen to describe the app
                Navigator.of(context).push<void>(
                  MaterialPageRoute<void>(
                    builder: (_) => DecisionScreen(
                      generator: generator,
                      projectName: name,
                      saasStore: saasStore,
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

class _TeamTab extends StatelessWidget {
  final SaasWorkspaceStore saasStore;
  const _TeamTab({required this.saasStore});

  @override
  Widget build(BuildContext context) {
    final org = saasStore.activeOrganization!;
    final plan = saasStore.activePlan;
    final fg = BuilderTheme.fgOf(context);
    final fgFaint = BuilderTheme.fgFaintOf(context);
    final border = BuilderTheme.borderOf(context);
    final panelRaised = BuilderTheme.panelRaisedOf(context);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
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
                    onPressed: () => saasStore.removeMember(m.accountId),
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
              final err = saasStore.inviteMember(email: email.text.trim());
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

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        for (final plan in PlanCatalog.tiers)
          _planCard(context, plan, plan.id == org.planId, fg, fgMuted, fgFaint, border, panelRaised),
      ],
    );
  }

  Widget _planCard(BuildContext context, Plan plan, bool current, Color fg,
      Color fgMuted, Color fgFaint, Color border, Color panelRaised) {
    final price = plan.isCustom ? 'Custom' : '\$${plan.priceMonthly}/seat/mo';
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: panelRaised,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: current ? fg : border, width: current ? 1.5 : 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(plan.name,
                  style: TextStyle(color: fg, fontSize: 16, fontWeight: FontWeight.w700)),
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
              Text(price,
                  style: TextStyle(color: fg, fontSize: 15, fontWeight: FontWeight.w600)),
            ],
          ),
          const SizedBox(height: 4),
          Text(plan.tagline, style: TextStyle(color: fgFaint, fontSize: 12)),
          const SizedBox(height: 12),
          for (final h in plan.highlights)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                children: [
                  Icon(Icons.check, size: 14, color: fgMuted),
                  const SizedBox(width: 6),
                  Text(h, style: TextStyle(color: fgMuted, fontSize: 12)),
                ],
              ),
            ),
          if (!current) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () => saasStore.upgradeTo(plan.id),
                child: Text(plan.isCustom ? 'Contact sales' : 'Upgrade'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
