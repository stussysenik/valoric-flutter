// Onboarding — sign in and create the first workspace.
//
// Single-player first (Pieter Levels / MicroConf): no network, no friction.
// An email + name creates an account (prototype — no password; a real auth
// layer replaces this), then immediately provisions the first organization on
// the free tier. The user goes from "open the app" to "typing a prompt" with
// zero setup.

import 'package:flutter/material.dart';

import '../app_theme.dart';
import 'plans.dart';
import 'workspace_store_stub.dart' if (dart.library.html) 'workspace_store.dart';

class OnboardingScreen extends StatefulWidget {
  final SaasWorkspaceStore store;
  final VoidCallback onComplete;

  const OnboardingScreen({
    super.key,
    required this.store,
    required this.onComplete,
  });

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

enum _Step { account, plan, workspace }

class _OnboardingScreenState extends State<OnboardingScreen> {
  _Step _step = _Step.account;
  final _emailController = TextEditingController();
  final _nameController = TextEditingController();
  final _orgController = TextEditingController();
  String _selectedPlanId = PlanCatalog.freeId;
  String? _error;

  @override
  void initState() {
    super.initState();
    widget.store.addListener(_onStoreChange);
    // If already signed in (e.g. returning), skip to workspace.
    if (widget.store.isSignedIn) _step = _Step.workspace;
  }

  @override
  void dispose() {
    widget.store.removeListener(_onStoreChange);
    _emailController.dispose();
    _nameController.dispose();
    _orgController.dispose();
    super.dispose();
  }

  void _onStoreChange() {
    if (mounted) setState(() {});
  }

  void _createAccount() {
    final email = _emailController.text.trim();
    final name = _nameController.text.trim();
    if (!email.contains('@')) {
      setState(() => _error = 'Enter a valid email.');
      return;
    }
    if (name.isEmpty) {
      setState(() => _error = 'Enter your name.');
      return;
    }
    widget.store.signIn(email: email, name: name);
    setState(() {
      _error = null;
      _step = _Step.plan;
    });
  }

  void _createWorkspace() {
    final name = _orgController.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Name your workspace.');
      return;
    }
    widget.store.createOrganization(name: name);
    // Apply the selected plan (Free is the default; upgrades are instant in prototype).
    if (_selectedPlanId != PlanCatalog.freeId) {
      widget.store.upgradeTo(_selectedPlanId);
    }
    widget.onComplete();
  }

  @override
  Widget build(BuildContext context) {
    final fg = BuilderTheme.fgOf(context);
    final fgMuted = BuilderTheme.fgMutedOf(context);
    final fgFaint = BuilderTheme.fgFaintOf(context);
    final border = BuilderTheme.borderOf(context);
    final panelRaised = BuilderTheme.panelRaisedOf(context);

    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: switch (_step) {
              _Step.account => _accountStep(fg, fgMuted, fgFaint, border, panelRaised),
              _Step.plan => _planStep(fg, fgMuted, fgFaint, border, panelRaised),
              _Step.workspace =>
                _workspaceStep(fg, fgMuted, fgFaint, border, panelRaised),
            },
          ),
        ),
      ),
    );
  }

  Widget _accountStep(Color fg, Color fgMuted, Color fgFaint, Color border,
          Color panelRaised) =>
      Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Welcome to Valoric',
              style: TextStyle(
                  color: fg, fontSize: 24, fontWeight: FontWeight.w700, letterSpacing: -0.5)),
          const SizedBox(height: 6),
          Text('Generate deployable apps from a prompt. Sign in to start.',
              style: TextStyle(color: fgFaint, fontSize: 13)),
          const SizedBox(height: 28),
          _field('Name', _nameController, 'Ada Lovelace', fg, fgMuted, fgFaint, border, panelRaised),
          const SizedBox(height: 12),
          _field('Email', _emailController, 'ada@team.io', fg, fgMuted, fgFaint, border, panelRaised),
          if (_error != null) ...[
            const SizedBox(height: 10),
            Text(_error!, style: TextStyle(color: BuilderTheme.red, fontSize: 12)),
          ],
          const SizedBox(height: 20),
          FilledButton(
            onPressed: _createAccount,
            style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 12)),
            child: const Text('Continue'),
          ),
        ],
      );

  Widget _planStep(Color fg, Color fgMuted, Color fgFaint, Color border,
          Color panelRaised) =>
      Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Choose your plan',
              style: TextStyle(
                  color: fg, fontSize: 24, fontWeight: FontWeight.w700, letterSpacing: -0.5)),
          const SizedBox(height: 6),
          Text('Start free, upgrade anytime. Your workspace gets the plan\'s features.',
              style: TextStyle(color: fgFaint, fontSize: 13)),
          const SizedBox(height: 20),
          for (final plan in PlanCatalog.tiers)
            if (plan.id != PlanCatalog.managedId) // Managed is contact-sales only
              _planOption(plan, fg, fgMuted, fgFaint, border, panelRaised),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: () => setState(() {
              _error = null;
              _step = _Step.workspace;
              _orgController.text =
                  "${_nameController.text.trim().isEmpty ? 'My' : _nameController.text.trim()}'s team";
            }),
            style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 12)),
            child: const Text('Continue'),
          ),
        ],
      );

  Widget _planOption(Plan plan, Color fg, Color fgMuted, Color fgFaint,
      Color border, Color panelRaised) {
    final selected = _selectedPlanId == plan.id;
    final isPopular = plan.id == PlanCatalog.proId;
    final price = plan.isCustom ? 'Custom' : '\$${plan.priceMonthly}';
    final period = plan.isCustom ? '' : '/seat/mo';
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => setState(() => _selectedPlanId = plan.id),
          borderRadius: BorderRadius.circular(8),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: selected ? BuilderTheme.accent : border,
                width: selected ? 2 : 1,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  selected ? Icons.radio_button_checked : Icons.radio_button_off,
                  size: 18,
                  color: selected ? BuilderTheme.accent : fgFaint,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(plan.name,
                              style: TextStyle(
                                  color: fg,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600)),
                          if (isPopular) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 5, vertical: 1),
                              decoration: BoxDecoration(
                                color: BuilderTheme.accent.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(3),
                              ),
                              child: Text('Popular',
                                  style: TextStyle(
                                      color: BuilderTheme.accent,
                                      fontSize: 9,
                                      fontWeight: FontWeight.w600)),
                            ),
                          ],
                        ],
                      ),
                      Text(plan.tagline,
                          style: TextStyle(color: fgFaint, fontSize: 11)),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(price,
                        style: TextStyle(
                            color: fg,
                            fontSize: 16,
                            fontWeight: FontWeight.w700)),
                    if (period.isNotEmpty)
                      Text(period,
                          style: TextStyle(color: fgFaint, fontSize: 10)),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _workspaceStep(Color fg, Color fgMuted, Color fgFaint, Color border,
          Color panelRaised) =>
      Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Create your workspace',
              style: TextStyle(
                  color: fg, fontSize: 24, fontWeight: FontWeight.w700, letterSpacing: -0.5)),
          const SizedBox(height: 6),
          Text(
              'A workspace is where your team builds and hosts apps. You can invite others later.',
              style: TextStyle(color: fgFaint, fontSize: 13)),
          const SizedBox(height: 28),
          _field('Workspace name', _orgController, "Ada's team", fg, fgMuted, fgFaint, border,
              panelRaised),
          if (_error != null) ...[
            const SizedBox(height: 10),
            Text(_error!, style: TextStyle(color: BuilderTheme.red, fontSize: 12)),
          ],
          const SizedBox(height: 20),
          FilledButton(
            onPressed: _createWorkspace,
            style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 12)),
            child: const Text('Enter workspace'),
          ),
        ],
      );

  Widget _field(
          String label,
          TextEditingController controller,
          String hint,
          Color fg,
          Color fgMuted,
          Color fgFaint,
          Color border,
          Color panelRaised) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: TextStyle(color: fgMuted, fontSize: 12, fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          Container(
            decoration: BoxDecoration(
              color: panelRaised,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: border),
            ),
            child: TextField(
              controller: controller,
              style: TextStyle(color: fg, fontSize: 14),
              decoration: InputDecoration(
                hintText: hint,
                hintStyle: TextStyle(color: fgFaint.withValues(alpha: 0.5), fontSize: 14),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.all(12),
              ),
            ),
          ),
        ],
      );
}
