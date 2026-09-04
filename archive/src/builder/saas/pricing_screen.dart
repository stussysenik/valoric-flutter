// Public pricing page — the price ladder, visible to unsigned users.
//
// Spec: references/patterns/b2b-saas.md. MicroConf-style anchoring: each tier
// exists to make the next one down look like the obvious choice, with Managed as
// the high-signal enterprise anchor. The free tier is a *trial*, not a plan —
// single player, public-cloud, community support. You pay to operate with a team,
// under your own roof, with compliance.
//
// Renders the same [PlanCatalog] data the dashboard's Plan tab uses, so the
// public ladder and the in-product upgrade UI never drift.

import 'package:flutter/material.dart';

import '../../ai/generator.dart';
import '../app_theme.dart';
import '../builder_screen.dart';
import 'plans.dart';

class PricingScreen extends StatelessWidget {
  final VoidCallback? onStartBuilding;
  final ValueChanged<Plan>? onSelectPlan;

  const PricingScreen({super.key, this.onStartBuilding, this.onSelectPlan});

  @override
  Widget build(BuildContext context) {
    final fg = BuilderTheme.fgOf(context);
    final fgMuted = BuilderTheme.fgMutedOf(context);
    final fgFaint = BuilderTheme.fgFaintOf(context);
    final border = BuilderTheme.borderOf(context);
    final panelRaised = BuilderTheme.panelRaisedOf(context);
    final accent = BuilderTheme.accent;

    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 32),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1080),
            child: Column(
              children: [
                // ── Header ────────────────────────────────────────────
                Text(
                  'Simple, transparent pricing',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: fg,
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.8,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Start free. Upgrade when you need a team, compliance, or your own '
                  'infrastructure. Every tier includes the full builder.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: fgMuted, fontSize: 15, height: 1.5),
                ),
                const SizedBox(height: 40),
                // ── Plan cards ───────────────────────────────────────
                _planCards(fg, fgMuted, fgFaint, border, panelRaised, accent),
                const SizedBox(height: 48),
                // ── FAQ ─────────────────────────────────────────────
                _faq(fg, fgMuted, fgFaint, border),
                const SizedBox(height: 40),
                // ── CTA ─────────────────────────────────────────────
                if (onStartBuilding != null)
                  SizedBox(
                    width: 320,
                    child: FilledButton(
                      onPressed: onStartBuilding,
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                      child: const Text('Start building — free',
                          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                    ),
                  ),
                const SizedBox(height: 48),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _planCards(Color fg, Color fgMuted, Color fgFaint, Color border,
      Color panelRaised, Color accent) {
    // Desktop: side-by-side. Mobile: vertical.
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 720) {
          return Column(
            children: [
              for (final p in PlanCatalog.tiers)
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: _planCard(p, fg, fgMuted, fgFaint, border, panelRaised, accent),
                ),
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final p in PlanCatalog.tiers)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: _planCard(p, fg, fgMuted, fgFaint, border, panelRaised, accent),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _planCard(Plan plan, Color fg, Color fgMuted, Color fgFaint,
      Color border, Color panelRaised, Color accent) {
    final isPopular = plan.id == PlanCatalog.proId;
    final isEnterprise = plan.id == PlanCatalog.managedId;
    final price = plan.isCustom ? 'Custom' : '\$${plan.priceMonthly}';
    final period = plan.isCustom ? '' : '/seat/mo';

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: panelRaised,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isPopular ? accent : border,
          width: isPopular ? 2 : 1,
        ),
        boxShadow: isPopular
            ? [BoxShadow(color: accent.withValues(alpha: 0.1), blurRadius: 20, offset: const Offset(0, 6))]
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Badge row
          Row(
            children: [
              Text(plan.name,
                  style: TextStyle(
                      color: fg, fontSize: 18, fontWeight: FontWeight.w700)),
              if (isPopular) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text('Popular',
                      style: TextStyle(color: accent, fontSize: 10, fontWeight: FontWeight.w600)),
                ),
              ],
              if (isEnterprise) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: const Color(0xFF5C7CFF).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: const Text('Enterprise',
                      style: TextStyle(color: Color(0xFF5C7CFF), fontSize: 10, fontWeight: FontWeight.w600)),
                ),
              ],
            ],
          ),
          const SizedBox(height: 8),
          Text(plan.tagline,
              style: TextStyle(color: fgFaint, fontSize: 13, height: 1.4)),
          const SizedBox(height: 20),
          // Price
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(price,
                  style: TextStyle(
                      color: fg, fontSize: 32, fontWeight: FontWeight.w800, letterSpacing: -1)),
              if (period.isNotEmpty) ...[
                const SizedBox(width: 4),
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text(period,
                      style: TextStyle(color: fgFaint, fontSize: 13)),
                ),
              ],
            ],
          ),
          const SizedBox(height: 20),
          // Highlights
          for (final h in plan.highlights)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.check_circle, size: 14, color: BuilderTheme.green),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(h,
                        style: TextStyle(color: fgMuted, fontSize: 12, height: 1.4)),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 24),
          // CTA
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () => onSelectPlan?.call(plan),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 12),
                backgroundColor: isPopular ? accent : fg,
              ),
              child: Text(
                plan.isCustom
                    ? 'Contact sales'
                    : plan.id == PlanCatalog.freeId
                        ? 'Get started'
                        : 'Start free trial',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _faq(Color fg, Color fgMuted, Color fgFaint, Color border) {
    return Column(
      children: [
        Text('Frequently asked questions',
            style: TextStyle(color: fg, fontSize: 20, fontWeight: FontWeight.w700)),
        const SizedBox(height: 24),
        _faqItem(
          'Can I start for free?',
          'Yes. The Free tier gives you one project, full builder access, and public '
              'hosting. No credit card required. Upgrade when you need more.',
          fg,
          fgMuted,
          border,
        ),
        _faqItem(
          'What is the approval workflow?',
          'On Business and Managed plans, every emitted asset flows through a '
              'draft → review → approved → shipped chain. Your team can sign off '
              'before anything ships. Free and Pro plans auto-approve outputs.',
          fg,
          fgMuted,
          border,
        ),
        _faqItem(
          'Can I self-host?',
          'Managed plans support VPC or on-prem deployment to your own '
              'infrastructure. Business plans include managed hosting on '
              'Valoric\'s cloud. Pro and Free are public-cloud only.',
          fg,
          fgMuted,
          border,
        ),
        _faqItem(
          'Do I need to lock in?',
          'No annual contracts. Cancel any time. Your IR documents are plain '
              'JSON — you can always take your work elsewhere.',
          fg,
          fgMuted,
          border,
        ),
      ],
    );
  }

  Widget _faqItem(
      String question, String answer, Color fg, Color fgMuted, Color border) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(question,
              style: TextStyle(
                  color: fg, fontSize: 14, fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          Text(answer,
              style: TextStyle(
                  color: fgMuted, fontSize: 13, height: 1.5)),
        ],
      ),
    );
  }
}

/// Convenience: opens the pricing screen as a full page, with a "Start building"
/// CTA that drops the user into the builder.
void openPricingPage(BuildContext context, Generator generator) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => PricingScreen(
        onStartBuilding: () {
          Navigator.of(context).pushReplacement(
            MaterialPageRoute<void>(
              builder: (_) => BuilderScreen(generator: generator),
            ),
          );
        },
        onSelectPlan: (plan) {
          // For a prototype, drop into the builder. A real flow would route to
          // onboarding with the plan pre-selected.
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => BuilderScreen(generator: generator),
            ),
          );
        },
      ),
    ),
  );
}
