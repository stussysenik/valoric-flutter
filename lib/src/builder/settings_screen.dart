// Settings — the account + preferences leaf of the nav tree.
//
// Shows the signed-in account, theme toggle, sign-out, and the plan ladder.
// Local-first: every control mutates [SaasWorkspaceStore] and the change
// persists to localStorage on web.

import 'package:flutter/material.dart';

import 'app_theme.dart';
import 'saas/workspace_store_stub.dart' if (dart.library.html) 'saas/workspace_store.dart';

class SettingsScreen extends StatefulWidget {
  final SaasWorkspaceStore saasStore;

  const SettingsScreen({super.key, required this.saasStore});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _isDark = false;

  @override
  Widget build(BuildContext context) {
    final org = widget.saasStore.activeOrganization;
    final account = widget.saasStore.account;
    final fg = BuilderTheme.fgOf(context);
    final fgMuted = BuilderTheme.fgMutedOf(context);
    final fgFaint = BuilderTheme.fgFaintOf(context);
    final border = BuilderTheme.borderOf(context);
    final panelRaised = BuilderTheme.panelRaisedOf(context);

    return Scaffold(
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text(
            'Settings',
            style: TextStyle(
              color: fg,
              fontSize: 20,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 20),
          // Account card
          _card(
            context,
            title: 'Account',
            children: [
              if (account != null) ...[
                Row(
                  children: [
                    CircleAvatar(
                      radius: 18,
                      backgroundColor: border,
                      child: Text(
                        account.email.substring(0, 1).toUpperCase(),
                        style: TextStyle(color: fg, fontSize: 14),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(account.name,
                              style: TextStyle(
                                  color: fg,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600)),
                          Text(account.email,
                              style: TextStyle(color: fgFaint, fontSize: 12)),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
              ],
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => widget.saasStore.signOut(),
                  icon: Icon(Icons.logout_outlined, size: 16, color: fgMuted),
                  label: Text('Sign out',
                      style: TextStyle(color: fgMuted, fontSize: 13)),
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(color: border),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                ),
              ),
            ],
            fg: fg,
            fgMuted: fgMuted,
            border: border,
            panelRaised: panelRaised,
          ),
          const SizedBox(height: 16),
          // Appearance card
          _card(
            context,
            title: 'Appearance',
            children: [
              Row(
                children: [
                  Icon(
                    _isDark ? Icons.dark_mode_outlined : Icons.light_mode_outlined,
                    size: 18,
                    color: fgMuted,
                  ),
                  const SizedBox(width: 10),
                  Text('Dark mode',
                      style: TextStyle(color: fg, fontSize: 14)),
                  const Spacer(),
                  Switch(
                    value: _isDark,
                    onChanged: (v) => setState(() => _isDark = v),
                  ),
                ],
              ),
            ],
            fg: fg,
            fgMuted: fgMuted,
            border: border,
            panelRaised: panelRaised,
          ),
          const SizedBox(height: 16),
          // Workspace card
          if (org != null)
            _card(
              context,
              title: 'Workspace',
              children: [
                _row('Name', org.name, fg, fgMuted),
                const SizedBox(height: 8),
                _row('Plan', org.planId, fg, fgMuted),
                const SizedBox(height: 8),
                _row('Members', '${org.members.length}', fg, fgMuted),
                const SizedBox(height: 8),
                _row('Projects', '${org.projects.length}', fg, fgMuted),
              ],
              fg: fg,
              fgMuted: fgMuted,
              border: border,
              panelRaised: panelRaised,
            ),
        ],
      ),
    );
  }

  Widget _card(
    BuildContext context, {
    required String title,
    required List<Widget> children,
    required Color fg,
    required Color fgMuted,
    required Color border,
    required Color panelRaised,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: panelRaised,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: TextStyle(
                  color: fg,
                  fontSize: 14,
                  fontWeight: FontWeight.w600)),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }

  Widget _row(String label, String value, Color fg, Color fgMuted) {
    return Row(
      children: [
        Text(label, style: TextStyle(color: fgMuted, fontSize: 13)),
        const Spacer(),
        Text(value,
            style: TextStyle(
                color: fg, fontSize: 13, fontWeight: FontWeight.w500)),
      ],
    );
  }
}
