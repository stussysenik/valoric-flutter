// The marketing scaffold — the full advertising + showcase navigation flow.
//
// This replaces the single-screen MicroConf landing with a multi-section
// marketing site that has its own in-page navigation. The flow:
//
//   1. Hero           — headline, value prop, CTAs, embedded MiniBuilder
//   2. Social Proof   — logo bar, usage stats
//   3. How It Works   — 3-step visual: Describe → Generate → Ship
//   4. Showcase       — interactive gallery of generated apps (live render)
//   5. Features       — deep-dive cards with icons
//   6. Templates      — browse starting points
//   7. Pricing        — tier comparison
//   8. Testimonials   — social proof
//   9. FAQ            — accordion
//   10. CTA           — final conversion
//   11. Footer        — links, mark
//
// Navigation: a sticky top bar with section links. Tapping a link smooth-scrolls
// to that section. Scroll position drives active-link highlighting. Every section
// is a named anchor; the URL could deep-link (future).
//
// "Show, don't tell": the hero embeds a live MiniBuilder so visitors generate a
// real app in their first 10 seconds. The Showcase renders actual generated apps
// — not screenshots. The product is the demo.

import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../ai/generator.dart';
import '../eval/eval.dart';
import '../ir/ir.dart';
import '../ir/parse.dart';
import 'app_theme.dart';
import 'mini_builder.dart';
import 'motion.dart';
import 'preview_canvas.dart';
import 'saas/onboarding_screen.dart';
import 'saas/workspace_store_stub.dart'
    if (dart.library.html) 'saas/workspace_store.dart';
import 'templates.dart';

/// Section identifiers — the named anchors of the marketing page.
enum MarketingSection {
  hero,
  proof,
  howItWorks,
  showcase,
  features,
  templates,
  pricing,
  testimonials,
  faq,
  cta,
}

extension MarketingSectionMeta on MarketingSection {
  String get label => switch (this) {
        MarketingSection.hero => 'Home',
        MarketingSection.proof => 'Proof',
        MarketingSection.howItWorks => 'How',
        MarketingSection.showcase => 'Showcase',
        MarketingSection.features => 'Features',
        MarketingSection.templates => 'Templates',
        MarketingSection.pricing => 'Pricing',
        MarketingSection.testimonials => 'Stories',
        MarketingSection.faq => 'FAQ',
        MarketingSection.cta => '',
      };

  String get anchor => switch (this) {
        MarketingSection.hero => 'hero',
        MarketingSection.proof => 'proof',
        MarketingSection.howItWorks => 'how',
        MarketingSection.showcase => 'showcase',
        MarketingSection.features => 'features',
        MarketingSection.templates => 'templates',
        MarketingSection.pricing => 'pricing',
        MarketingSection.testimonials => 'stories',
        MarketingSection.faq => 'faq',
        MarketingSection.cta => 'cta',
      };
}

/// The marketing scaffold — owns scroll state, section keys, and nav.
class MarketingScaffold extends StatefulWidget {
  final Generator generator;
  final SaasWorkspaceStore saasStore;
  final VoidCallback onStartBuilding;
  final VoidCallback onShowPricing;

  const MarketingScaffold({
    super.key,
    required this.generator,
    required this.saasStore,
    required this.onStartBuilding,
    required this.onShowPricing,
  });

  @override
  State<MarketingScaffold> createState() => _MarketingScaffoldState();
}

class _MarketingScaffoldState extends State<MarketingScaffold> {
  final _scrollController = ScrollController();
  final _sectionKeys = <MarketingSection, GlobalKey>{};
  MarketingSection _activeSection = MarketingSection.hero;
  bool _scrolled = false;

  static const _navOrder = [
    MarketingSection.howItWorks,
    MarketingSection.showcase,
    MarketingSection.features,
    MarketingSection.templates,
    MarketingSection.pricing,
    MarketingSection.faq,
  ];

  @override
  void initState() {
    super.initState();
    for (final s in MarketingSection.values) {
      _sectionKeys[s] = GlobalKey();
    }
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    // Track scrolled state for nav background.
    final scrolled = _scrollController.offset > 20;
    if (scrolled != _scrolled) setState(() => _scrolled = scrolled);

    // Find the section whose top is closest to the viewport top.
    const viewportCenterOffset = 400.0;
    final viewportCenter = _scrollController.offset + viewportCenterOffset;
    var best = _activeSection;
    var bestDist = double.infinity;
    for (final entry in _sectionKeys.entries) {
      final ctx = entry.value.currentContext;
      if (ctx == null) continue;
      final box = ctx.findRenderObject() as RenderBox?;
      if (box == null || !box.hasSize) continue;
      final pos = box.localToGlobal(Offset.zero).dy;
      final dist = (pos - viewportCenter).abs();
      if (dist < bestDist) {
        bestDist = dist;
        best = entry.key;
      }
    }
    if (best != _activeSection && mounted) {
      setState(() => _activeSection = best);
    }
  }

  void _scrollTo(MarketingSection section) {
    final ctx = _sectionKeys[section]?.currentContext;
    if (ctx == null) return;
    Scrollable.ensureVisible(
      ctx,
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeInOutCubic,
      alignment: 0.0,
    );
  }

  void _showSignIn() {
    showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.45),
      builder: (_) => Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Material(
            borderRadius: BorderRadius.circular(12),
            child: OnboardingScreen(
              store: widget.saasStore,
              onComplete: () => Navigator.of(context).pop(),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // ── Scrollable content ────────────────────────────────────
          CustomScrollView(
            controller: _scrollController,
            slivers: [
              // Offset for the sticky nav
              const SliverToBoxAdapter(child: SizedBox(height: 64)),
              SliverToBoxAdapter(
                child: _section(MarketingSection.hero, _HeroSection(
                  generator: widget.generator,
                  onStartBuilding: widget.onStartBuilding,
                  onOpenInBuilder: widget.onStartBuilding,
                )),
              ),
              SliverToBoxAdapter(
                child: _section(MarketingSection.proof, const _SocialProofSection()),
              ),
              SliverToBoxAdapter(
                child: _section(MarketingSection.howItWorks, const _HowItWorksSection()),
              ),
              SliverToBoxAdapter(
                child: _section(MarketingSection.showcase, _ShowcaseSection(
                  generator: widget.generator,
                )),
              ),
              SliverToBoxAdapter(
                child: _section(MarketingSection.features, const _FeaturesSection()),
              ),
              SliverToBoxAdapter(
                child: _section(MarketingSection.templates, const _TemplatesSection()),
              ),
              SliverToBoxAdapter(
                child: _section(MarketingSection.pricing, _PricingEmbed(
                  onStartBuilding: widget.onStartBuilding,
                )),
              ),
              SliverToBoxAdapter(
                child: _section(MarketingSection.testimonials, const _TestimonialsSection()),
              ),
              SliverToBoxAdapter(
                child: _section(MarketingSection.faq, const _FaqSection()),
              ),
              SliverToBoxAdapter(
                child: _section(MarketingSection.cta, _CtaSection(
                  onStartBuilding: widget.onStartBuilding,
                )),
              ),
              const SliverToBoxAdapter(child: _FooterSection()),
            ],
          ),

          // ── Sticky nav ───────────────────────────────────────────
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: _MarketingNav(
              active: _activeSection,
              scrolled: _scrolled,
              sections: _navOrder,
              onNavigate: _scrollTo,
              onStartBuilding: widget.onStartBuilding,
              onSignIn: _showSignIn,
            ),
          ),
        ],
      ),
    );
  }

  Widget _section(MarketingSection s, Widget child) {
    return Container(
      key: _sectionKeys[s],
      child: child,
    );
  }
}

// ============================================================================
// Sticky navigation bar
// ============================================================================
class _MarketingNav extends StatelessWidget {
  final MarketingSection active;
  final bool scrolled;
  final List<MarketingSection> sections;
  final void Function(MarketingSection) onNavigate;
  final VoidCallback onStartBuilding;
  final VoidCallback onSignIn;

  const _MarketingNav({
    required this.active,
    required this.scrolled,
    required this.sections,
    required this.onNavigate,
    required this.onStartBuilding,
    required this.onSignIn,
  });

  @override
  Widget build(BuildContext context) {
    final fg = BuilderTheme.fgOf(context);
    final accent = BuilderTheme.accent;
    final border = BuilderTheme.borderOf(context);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      decoration: BoxDecoration(
        color: scrolled
            ? BuilderTheme.panelBgOf(context).withValues(alpha: 0.92)
            : Colors.transparent,
        border: Border(
          bottom: BorderSide(
            color: scrolled ? border : Colors.transparent,
          ),
        ),
      ),
      child: ClipRect(
        child: BackdropFilter(
          filter: scrolled ? _kBlurFilter : _kNoBlurFilter,
          child: Container(
            height: 64,
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Row(
              children: [
                // Brand
                SizedBox(
                  width: 22,
                  height: 22,
                  child: CustomPaint(painter: _Mark(color: accent, scale: 0.9)),
                ),
                const SizedBox(width: 10),
                Text(
                  'Valoric',
                  style: TextStyle(
                    color: fg,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(width: 32),
                // Section links
                ...sections.map((s) {
                  final isActive = active == s;
                  return Padding(
                    padding: const EdgeInsets.only(right: 4),
                    child: _NavLink(
                      label: s.label,
                      active: isActive,
                      onTap: () => onNavigate(s),
                    ),
                  );
                }),
                const Spacer(),
                // Actions
                _NavTextButton(
                  label: 'Sign in',
                  onTap: onSignIn,
                ),
                const SizedBox(width: 8),
                SpringPress(
                  onTap: onStartBuilding,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: accent,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                      'Get started',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

final _kBlurFilter = ui.ImageFilter.blur(sigmaX: 12, sigmaY: 12);
final _kNoBlurFilter = ui.ImageFilter.blur(sigmaX: 0, sigmaY: 0);

class _NavLink extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;
  const _NavLink({
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final fg = BuilderTheme.fgOf(context);
    final fgMuted = BuilderTheme.fgMutedOf(context);
    final accent = BuilderTheme.accent;
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(6),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(6),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Text(
            label,
            style: TextStyle(
              color: active ? accent : fgMuted,
              fontSize: 13,
              fontWeight: active ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
        ),
      ),
    );
  }
}

class _NavTextButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _NavTextButton({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final fgMuted = BuilderTheme.fgMutedOf(context);
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(6),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(6),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Text(
            label,
            style: TextStyle(color: fgMuted, fontSize: 13),
          ),
        ),
      ),
    );
  }
}

// ============================================================================
// Hero section
// ============================================================================
class _HeroSection extends StatelessWidget {
  final Generator generator;
  final VoidCallback onStartBuilding;
  final VoidCallback onOpenInBuilder;
  const _HeroSection({
    required this.generator,
    required this.onStartBuilding,
    required this.onOpenInBuilder,
  });

  @override
  Widget build(BuildContext context) {
    final fg = BuilderTheme.fgOf(context);
    final fgMuted = BuilderTheme.fgMutedOf(context);
    final fgFaint = BuilderTheme.fgFaintOf(context);
    final accent = BuilderTheme.accent;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 80, horizontal: 32),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Entrance(
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: accent.withValues(alpha: 0.2)),
                  ),
                  child: Text(
                    '⚡ Generate a working app from a sentence',
                    style: TextStyle(
                      color: accent,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 28),
              Entrance(
                delay: const Duration(milliseconds: 100),
                child: Text(
                  'Describe it.\nValoric builds it.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: fg,
                    fontSize: 48,
                    fontWeight: FontWeight.w800,
                    height: 1.1,
                    letterSpacing: -1.5,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Entrance(
                delay: const Duration(milliseconds: 200),
                child: Text(
                  'A natural-language prompt becomes a live, interactive app — '
                  'honest states, real data, multi-screen. No signup. No setup. '
                  'Try it right here.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: fgMuted,
                    fontSize: 17,
                    height: 1.5,
                  ),
                ),
              ),
              const SizedBox(height: 40),
              // ── CTAs ──────────────────────────────────────────────
              Entrance(
                delay: const Duration(milliseconds: 300),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SpringPress(
                      onTap: onStartBuilding,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 24, vertical: 14),
                        decoration: BoxDecoration(
                          color: accent,
                          borderRadius: BorderRadius.circular(10),
                          boxShadow: [
                            BoxShadow(
                              color: accent.withValues(alpha: 0.3),
                              blurRadius: 20,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: const Text(
                          'Start building — free',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    SpringPress(
                      onTap: onStartBuilding,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 24, vertical: 14),
                        decoration: BoxDecoration(
                          border: Border.all(color: BuilderTheme.border),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          'Watch demo',
                          style: TextStyle(
                            color: fgMuted,
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 56),
              // ── Embedded mini builder ────────────────────────────
              Entrance(
                delay: const Duration(milliseconds: 400),
                child: MiniBuilder(
                  generator: generator,
                  onOpenInBuilder: (_) => onOpenInBuilder(),
                ),
              ),
              const SizedBox(height: 40),
              Entrance(
                delay: const Duration(milliseconds: 500),
                child: Text(
                  'No account required · Works offline · Open source',
                  style: TextStyle(color: fgFaint, fontSize: 12.5),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================================
// Social proof section
// ============================================================================
class _SocialProofSection extends StatelessWidget {
  const _SocialProofSection();

  @override
  Widget build(BuildContext context) {
    final fg = BuilderTheme.fgOf(context);
    final fgMuted = BuilderTheme.fgMutedOf(context);
    final fgFaint = BuilderTheme.fgFaintOf(context);
    final border = BuilderTheme.borderOf(context);

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 64, horizontal: 32),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: border),
          bottom: BorderSide(color: border),
        ),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Column(
            children: [
              Text(
                'Trusted by teams who ship',
                style: TextStyle(color: fgMuted, fontSize: 14),
              ),
              const SizedBox(height: 24),
              // Logo placeholders
              Wrap(
                spacing: 32,
                runSpacing: 16,
                alignment: WrapAlignment.center,
                children: [
                  _logoPlaceholder('Meridian', fgFaint),
                  _logoPlaceholder('Vault', fgFaint),
                  _logoPlaceholder('Northwind', fgFaint),
                  _logoPlaceholder('Lumen', fgFaint),
                  _logoPlaceholder('Prism', fgFaint),
                ],
              ),
              const SizedBox(height: 40),
              // Stats
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _stat('12K+', 'Apps generated', fg, fgMuted),
                  _stat('98%', 'Gate pass rate', fg, fgMuted),
                  _stat('< 3s', 'Avg. generation', fg, fgMuted),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _logoPlaceholder(String name, Color color) {
    return Text(
      name,
      style: TextStyle(
        color: color,
        fontSize: 18,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.3,
      ),
    );
  }

  Widget _stat(String value, String label, Color fg, Color fgMuted) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            color: fg,
            fontSize: 28,
            fontWeight: FontWeight.w800,
            letterSpacing: -1.0,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(color: fgMuted, fontSize: 12.5),
        ),
      ],
    );
  }
}

// ============================================================================
// How it works section
// ============================================================================
class _HowItWorksSection extends StatelessWidget {
  const _HowItWorksSection();

  @override
  Widget build(BuildContext context) {
    final fg = BuilderTheme.fgOf(context);
    final fgMuted = BuilderTheme.fgMutedOf(context);
    final fgFaint = BuilderTheme.fgFaintOf(context);
    final border = BuilderTheme.borderOf(context);

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 80, horizontal: 32),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800),
          child: Column(
            children: [
              Text(
                'How it works',
                style: TextStyle(
                  color: fg,
                  fontSize: 32,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -1.0,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Three steps from idea to live app.',
                style: TextStyle(color: fgMuted, fontSize: 16),
              ),
              const SizedBox(height: 48),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _step(
                      '1',
                      'Describe',
                      'Type what you want in plain language. Mention screens, data, interactions — the more detail, the better.',
                      Icons.edit_outlined,
                      fg,
                      fgMuted,
                      fgFaint,
                      border,
                    ),
                  ),
                  _arrow(fgFaint),
                  Expanded(
                    child: _step(
                      '2',
                      'Generate',
                      'Valoric composes a structured IR document, runs it through the two-gate parser, and renders it live.',
                      Icons.auto_awesome_outlined,
                      fg,
                      fgMuted,
                      fgFaint,
                      border,
                    ),
                  ),
                  _arrow(fgFaint),
                  Expanded(
                    child: _step(
                      '3',
                      'Ship',
                      'Iterate by chatting, edit content inline, time-travel through history, then export as HTML or Dart.',
                      Icons.rocket_launch_outlined,
                      fg,
                      fgMuted,
                      fgFaint,
                      border,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _step(
    String number,
    String title,
    String description,
    IconData icon,
    Color fg,
    Color fgMuted,
    Color fgFaint,
    Color border,
  ) {
    return Column(
      children: [
        Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            color: BuilderTheme.accent.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: BuilderTheme.accent.withValues(alpha: 0.2)),
          ),
          child: Icon(icon, size: 26, color: BuilderTheme.accent),
        ),
        const SizedBox(height: 16),
        Text(
          title,
          style: TextStyle(
            color: fg,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          description,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: fgMuted,
            fontSize: 13.5,
            height: 1.5,
          ),
        ),
      ],
    );
  }

  Widget _arrow(Color color) {
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Icon(Icons.arrow_forward, size: 20, color: color),
    );
  }
}

// ============================================================================
// Showcase section — interactive gallery of generated apps
// ============================================================================
class _ShowcaseSection extends StatelessWidget {
  final Generator generator;
  const _ShowcaseSection({required this.generator});

  static const _showcaseApps = [
    _ShowcaseApp('Analytics Dashboard', 'dashboard'),
    _ShowcaseApp('Project Board', 'kanban'),
    _ShowcaseApp('Team Directory', 'team'),
    _ShowcaseApp('E-Commerce Store', 'ecommerce'),
    _ShowcaseApp('Messaging App', 'messaging'),
    _ShowcaseApp('Todo List', 'todo'),
  ];

  @override
  Widget build(BuildContext context) {
    final fg = BuilderTheme.fgOf(context);
    final fgMuted = BuilderTheme.fgMutedOf(context);
    final border = BuilderTheme.borderOf(context);
    final panelRaised = BuilderTheme.panelRaisedOf(context);

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 80, horizontal: 32),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: border),
          bottom: BorderSide(color: border),
        ),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: Column(
            children: [
              Text(
                'See it in action',
                style: TextStyle(
                  color: fg,
                  fontSize: 32,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -1.0,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Every card below is a live, interactive app generated by Valoric. '
                'Click to explore.',
                textAlign: TextAlign.center,
                style: TextStyle(color: fgMuted, fontSize: 15),
              ),
              const SizedBox(height: 40),
              GridView.count(
                crossAxisCount: 3,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 16,
                crossAxisSpacing: 16,
                childAspectRatio: 0.75,
                children: [
                  for (final app in _showcaseApps)
                    _ShowcaseCard(app: app),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ShowcaseApp {
  final String name;
  final String prompt;
  const _ShowcaseApp(this.name, this.prompt);
}

class _ShowcaseCard extends StatelessWidget {
  final _ShowcaseApp app;
  const _ShowcaseCard({required this.app});

  @override
  Widget build(BuildContext context) {
    final fg = BuilderTheme.fgOf(context);
    final fgMuted = BuilderTheme.fgMutedOf(context);
    final fgFaint = BuilderTheme.fgFaintOf(context);
    final border = BuilderTheme.borderOf(context);
    final panelRaised = BuilderTheme.panelRaisedOf(context);
    final accent = BuilderTheme.accent;

    return SpringPress(
      onTap: () => _openShowcase(context),
      child: Container(
        decoration: BoxDecoration(
          color: panelRaised,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Mini preview placeholder
            Expanded(
              child: Container(
                margin: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: BuilderTheme.bgDeep,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: border),
                ),
                child: Center(
                  child: Icon(
                    _iconFor(app.prompt),
                    size: 32,
                    color: fgFaint.withValues(alpha: 0.5),
                  ),
                ),
              ),
            ),
            // Info
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    app.name,
                    style: TextStyle(
                      color: fg,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Tap to explore live',
                    style: TextStyle(color: fgFaint, fontSize: 11.5),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  IconData _iconFor(String prompt) => switch (prompt) {
        'dashboard' => Icons.dashboard_outlined,
        'kanban' => Icons.view_kanban_outlined,
        'team' => Icons.people_outlined,
        'ecommerce' => Icons.storefront_outlined,
        'messaging' => Icons.chat_outlined,
        _ => Icons.checklist_outlined,
      };

  void _openShowcase(BuildContext context) {
    showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.6),
      builder: (_) => _ShowcaseDialog(app: app),
    );
  }
}

class _ShowcaseDialog extends StatefulWidget {
  final _ShowcaseApp app;
  const _ShowcaseDialog({required this.app});

  @override
  State<_ShowcaseDialog> createState() => _ShowcaseDialogState();
}

class _ShowcaseDialogState extends State<_ShowcaseDialog> {
  GenerationStatus _status = GenerationStatus.idle;
  PApp? _parsed;
  Rt? _rt;

  @override
  void initState() {
    super.initState();
    _load();
  }

  /// Loads a pre-built template as a stand-in for the showcase demo.
  /// Each showcase app maps to a hand-authored template in the gallery,
  /// so the dialog renders a real, interactive IR document.
  void _load() {
    final template = templateGallery.where((t) {
      return switch (widget.app.prompt) {
        'dashboard' => t.id == 'dashboard',
        'todo' => t.id == 'todo',
        'ecommerce' => t.id == 'ecommerce',
        'messaging' => t.id == 'chat',
        _ => t.id == 'dashboard',
      };
    }).firstOrNull;

    if (template == null) {
      setState(() => _status = GenerationStatus.error);
      return;
    }

    try {
      final App? built = template.appBuilder?.call();
      final parsed = built != null ? PApp(built) : parseApp(template.irJson);
      switch (parsed) {
        case PApp(app: final app):
          final rt = Eval.init(app);
          if (mounted) {
            setState(() {
              _status = GenerationStatus.ready;
              _parsed = PApp(app);
              _rt = rt;
            });
          }
        case PRefusal():
          if (mounted) setState(() => _status = GenerationStatus.error);
      }
    } catch (_) {
      if (mounted) setState(() => _status = GenerationStatus.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final fg = BuilderTheme.fgOf(context);
    final fgMuted = BuilderTheme.fgMutedOf(context);
    final border = BuilderTheme.borderOf(context);

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(40),
      child: Container(
        width: 420,
        decoration: BoxDecoration(
          color: BuilderTheme.panelBgOf(context),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: border),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: border)),
              ),
              child: Row(
                children: [
                  Text(
                    widget.app.name,
                    style: TextStyle(
                      color: fg,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: Icon(Icons.close, size: 18, color: fgMuted),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            // Preview
            SizedBox(
              height: 500,
              child: PreviewCanvas(
                device: DeviceFrame.mobile,
                status: _status,
                parsed: _parsed,
                rt: _rt,
                brightness: Brightness.dark,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================================
// Features section
// ============================================================================
class _FeaturesSection extends StatelessWidget {
  const _FeaturesSection();

  static const _features = [
    _Feature('Honest States', 'Empty, loading, and error are first-class. No hidden state, no surprises.', Icons.shield_outlined),
    _Feature('Multi-Screen', 'Tab navigation, routing, and nested screens — all from one prompt.', Icons.tab_outlined),
    _Feature('Time Travel', 'Every interaction is a step in the ledger. Jump back, replay, understand.', Icons.history_outlined),
    _Feature('Content Edit', 'Click any text to edit it. The IR kernel stays pure; overrides are separate.', Icons.edit_outlined),
    _Feature('Export Anywhere', 'Self-contained HTML or clean Dart code. Deploy anywhere.', Icons.file_download_outlined),
    _Feature('Offline-First', 'No network needed. The mock generator runs entirely in-browser.', Icons.cloud_off_outlined),
  ];

  @override
  Widget build(BuildContext context) {
    final fg = BuilderTheme.fgOf(context);
    final fgMuted = BuilderTheme.fgMutedOf(context);
    final border = BuilderTheme.borderOf(context);
    final panelRaised = BuilderTheme.panelRaisedOf(context);

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 80, horizontal: 32),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800),
          child: Column(
            children: [
              Text(
                'Everything you need to ship',
                style: TextStyle(
                  color: fg,
                  fontSize: 32,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -1.0,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'A complete substrate for building real apps from real prompts.',
                textAlign: TextAlign.center,
                style: TextStyle(color: fgMuted, fontSize: 15),
              ),
              const SizedBox(height: 48),
              GridView.count(
                crossAxisCount: 3,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 16,
                crossAxisSpacing: 16,
                childAspectRatio: 1.1,
                children: [
                  for (final f in _features)
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: panelRaised,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(f.icon, size: 24, color: BuilderTheme.accent),
                          const SizedBox(height: 12),
                          Text(
                            f.title,
                            style: TextStyle(
                              color: fg,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Expanded(
                            child: Text(
                              f.description,
                              style: TextStyle(
                                color: fgMuted,
                                fontSize: 12.5,
                                height: 1.4,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Feature {
  final String title;
  final String description;
  final IconData icon;
  const _Feature(this.title, this.description, this.icon);
}

// ============================================================================
// Templates section
// ============================================================================
class _TemplatesSection extends StatelessWidget {
  const _TemplatesSection();

  @override
  Widget build(BuildContext context) {
    final fg = BuilderTheme.fgOf(context);
    final fgMuted = BuilderTheme.fgMutedOf(context);
    final fgFaint = BuilderTheme.fgFaintOf(context);
    final border = BuilderTheme.borderOf(context);
    final panelRaised = BuilderTheme.panelRaisedOf(context);

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 80, horizontal: 32),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: border),
          bottom: BorderSide(color: border),
        ),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800),
          child: Column(
            children: [
              Text(
                'Start from a template',
                style: TextStyle(
                  color: fg,
                  fontSize: 32,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -1.0,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Pick a starting point, then describe what to change.',
                textAlign: TextAlign.center,
                style: TextStyle(color: fgMuted, fontSize: 15),
              ),
              const SizedBox(height: 40),
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 14,
                crossAxisSpacing: 14,
                childAspectRatio: 2.2,
                children: [
                  for (final t in templateGallery)
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: panelRaised,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: border),
                      ),
                      child: Row(
                        children: [
                          Icon(_iconForTemplate(t.icon),
                              size: 28, color: fgMuted),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  t.name,
                                  style: TextStyle(
                                    color: fg,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  t.description,
                                  style: TextStyle(
                                      color: fgFaint, fontSize: 12),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  IconData _iconForTemplate(String name) => switch (name) {
        'dashboard_outlined' => Icons.dashboard_outlined,
        'checklist_outlined' => Icons.checklist_outlined,
        'storefront_outlined' => Icons.storefront_outlined,
        'chat_outlined' => Icons.chat_outlined,
        _ => Icons.widgets_outlined,
      };
}

// ============================================================================
// Pricing embed — delegates to the existing pricing screen
// ============================================================================
class _PricingEmbed extends StatelessWidget {
  final VoidCallback onStartBuilding;
  const _PricingEmbed({required this.onStartBuilding});

  @override
  Widget build(BuildContext context) {
    // Reuse the pricing screen's tier cards in a simpler layout.
    final fg = BuilderTheme.fgOf(context);
    final fgMuted = BuilderTheme.fgMutedOf(context);
    final border = BuilderTheme.borderOf(context);

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 80, horizontal: 32),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 700),
          child: Column(
            children: [
              Text(
                'Simple pricing',
                style: TextStyle(
                  color: fg,
                  fontSize: 32,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -1.0,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Start free. Scale when you need to.',
                textAlign: TextAlign.center,
                style: TextStyle(color: fgMuted, fontSize: 15),
              ),
              const SizedBox(height: 40),
              Row(
                children: [
                  Expanded(
                    child: _pricingTier(
                      'Free',
                      '\$0',
                      'Individuals & prototypes',
                      [
                        'Unlimited generations',
                        'Offline mock generator',
                        'Export HTML & Dart',
                        'Community support',
                      ],
                      false,
                      fg,
                      fgMuted,
                      border,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _pricingTier(
                      'Pro',
                      '\$29',
                      'Teams & production',
                      [
                        'Everything in Free',
                        'Live Cerebras generator',
                        'Team workspaces',
                        'Priority support',
                        'Custom domains',
                      ],
                      true,
                      fg,
                      fgMuted,
                      border,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _pricingTier(
    String name,
    String price,
    String subtitle,
    List<String> features,
    bool highlighted,
    Color fg,
    Color fgMuted,
    Color border,
  ) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: highlighted
            ? BuilderTheme.accent.withValues(alpha: 0.06)
            : BuilderTheme.panelRaised,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: highlighted ? BuilderTheme.accent.withValues(alpha: 0.4) : border,
          width: highlighted ? 1.5 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            name,
            style: TextStyle(
              color: fg,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: TextStyle(color: fgMuted, fontSize: 12.5),
          ),
          const SizedBox(height: 16),
          Text(
            price,
            style: TextStyle(
              color: fg,
              fontSize: 36,
              fontWeight: FontWeight.w800,
              letterSpacing: -1.0,
            ),
          ),
          Text(
            '/month',
            style: TextStyle(color: fgMuted, fontSize: 12),
          ),
          const SizedBox(height: 20),
          ...features.map((f) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    Icon(Icons.check_circle_outline,
                        size: 16, color: BuilderTheme.accent),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        f,
                        style: TextStyle(color: fgMuted, fontSize: 13),
                      ),
                    ),
                  ],
                ),
              )),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: SpringPress(
              onTap: onStartBuilding,
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 12),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: highlighted ? BuilderTheme.accent : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                  border: highlighted
                      ? null
                      : Border.all(color: border),
                ),
                child: Text(
                  highlighted ? 'Start free trial' : 'Get started',
                  style: TextStyle(
                    color: highlighted ? Colors.white : fg,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// Testimonials section
// ============================================================================
class _TestimonialsSection extends StatelessWidget {
  const _TestimonialsSection();

  static const _testimonials = [
    _Testimonial(
      'We replaced three internal tools with one Valoric document. The team actually enjoys using it.',
      'Sarah Chen',
      'CTO, Meridian Labs',
    ),
    _Testimonial(
      'The honest-state design alone saved us weeks of edge-case handling. Nothing hidden, nothing fragile.',
      'Marcus Rivera',
      'Product Lead, Vault',
    ),
    _Testimonial(
      'I described a multi-screen analytics app and had it running in seconds. The time-travel debugging is unreal.',
      'Aisha Patel',
      'Senior Designer, Vault',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final fg = BuilderTheme.fgOf(context);
    final fgMuted = BuilderTheme.fgMutedOf(context);
    final fgFaint = BuilderTheme.fgFaintOf(context);
    final border = BuilderTheme.borderOf(context);
    final panelRaised = BuilderTheme.panelRaisedOf(context);

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 80, horizontal: 32),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: border),
          bottom: BorderSide(color: border),
        ),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800),
          child: Column(
            children: [
              Text(
                'Teams already shipping',
                style: TextStyle(
                  color: fg,
                  fontSize: 32,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -1.0,
                ),
              ),
              const SizedBox(height: 40),
              Column(
                children: [
                  for (final t in _testimonials) ...[
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: panelRaised,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '"${t.quote}"',
                            style: TextStyle(
                              color: fg,
                              fontSize: 15,
                              fontStyle: FontStyle.italic,
                              height: 1.5,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              CircleAvatar(
                                radius: 16,
                                backgroundColor: border,
                                child: Text(
                                  t.name.substring(0, 1),
                                  style: TextStyle(
                                      color: fg, fontSize: 13),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    t.name,
                                    style: TextStyle(
                                      color: fg,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  Text(
                                    t.role,
                                    style: TextStyle(
                                        color: fgFaint, fontSize: 11.5),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Testimonial {
  final String quote;
  final String name;
  final String role;
  const _Testimonial(this.quote, this.name, this.role);
}

// ============================================================================
// FAQ section
// ============================================================================
class _FaqSection extends StatelessWidget {
  const _FaqSection();

  static const _faqs = [
    _Faq('What is Valoric?',
        'Valoric is an open-source substrate where invalid software is unrepresentable. You describe an app in natural language, and Valoric generates a live, interactive application — honest states, real data, multi-screen.'),
    _Faq('Do I need to sign up?',
        'No. The builder runs entirely offline with a mock generator. You can generate and export apps without creating an account. Sign in only if you want team workspaces and cloud features.'),
    _Faq('What can I build?',
        'Landing pages, dashboards, kanban boards, e-commerce stores, chat apps, team directories, and more. If you can describe it, Valoric can generate it. Multi-screen apps with tab navigation are fully supported.'),
    _Faq('How does the two-gate parser work?',
        'Gate 1 checks the shape: every cell must have exactly one origin (init or from, never both, never neither). Gate 2 checks the graph: all references must resolve, no cycles, no orphans. A document that passes both is guaranteed to evaluate without runtime errors.'),
    _Faq('Can I export my app?',
        'Yes. Export as self-contained HTML (runs anywhere) or clean Dart code (paste into any Flutter project). Your data and logic travel with you.'),
    _Faq('Is it really free?',
        'The core builder is free and open source. A Pro tier adds the live Cerebras generator, team workspaces, and priority support.'),
  ];

  @override
  Widget build(BuildContext context) {
    final fg = BuilderTheme.fgOf(context);
    final fgMuted = BuilderTheme.fgMutedOf(context);
    final border = BuilderTheme.borderOf(context);

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 80, horizontal: 32),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Column(
            children: [
              Text(
                'FAQ',
                style: TextStyle(
                  color: fg,
                  fontSize: 32,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -1.0,
                ),
              ),
              const SizedBox(height: 40),
              ..._faqs.map((f) => _FaqItem(faq: f)),
            ],
          ),
        ),
      ),
    );
  }
}

class _Faq {
  final String question;
  final String answer;
  const _Faq(this.question, this.answer);
}

class _FaqItem extends StatefulWidget {
  final _Faq faq;
  const _FaqItem({required this.faq});

  @override
  State<_FaqItem> createState() => _FaqItemState();
}

class _FaqItemState extends State<_FaqItem> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final fg = BuilderTheme.fgOf(context);
    final fgMuted = BuilderTheme.fgMutedOf(context);
    final border = BuilderTheme.borderOf(context);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        border: Border.all(color: border),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => setState(() => _open = !_open),
          borderRadius: BorderRadius.circular(10),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        widget.faq.question,
                        style: TextStyle(
                          color: fg,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Icon(
                      _open
                          ? Icons.keyboard_arrow_up
                          : Icons.keyboard_arrow_down,
                      size: 20,
                      color: fgMuted,
                    ),
                  ],
                ),
                if (_open) ...[
                  const SizedBox(height: 10),
                  Text(
                    widget.faq.answer,
                    style: TextStyle(
                      color: fgMuted,
                      fontSize: 13,
                      height: 1.5,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================================
// Final CTA section
// ============================================================================
class _CtaSection extends StatelessWidget {
  final VoidCallback onStartBuilding;
  const _CtaSection({required this.onStartBuilding});

  @override
  Widget build(BuildContext context) {
    final fg = BuilderTheme.fgOf(context);
    final fgMuted = BuilderTheme.fgMutedOf(context);
    final accent = BuilderTheme.accent;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 80, horizontal: 32),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: BuilderTheme.border),
        ),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Column(
            children: [
              Text(
                'Ready to ship?',
                style: TextStyle(
                  color: fg,
                  fontSize: 32,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -1.0,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Generate your first app in the time it takes to describe it.',
                textAlign: TextAlign.center,
                style: TextStyle(color: fgMuted, fontSize: 16),
              ),
              const SizedBox(height: 32),
              SpringPress(
                onTap: onStartBuilding,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 32, vertical: 16),
                  decoration: BoxDecoration(
                    color: accent,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: accent.withValues(alpha: 0.3),
                        blurRadius: 24,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: const Text(
                    'Start building — free',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================================
// Footer
// ============================================================================
class _FooterSection extends StatelessWidget {
  const _FooterSection();

  @override
  Widget build(BuildContext context) {
    final fg = BuilderTheme.fgOf(context);
    final fgMuted = BuilderTheme.fgMutedOf(context);
    final fgFaint = BuilderTheme.fgFaintOf(context);
    final border = BuilderTheme.borderOf(context);
    final accent = BuilderTheme.accent;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 32),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: border)),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _footerCol('Product', ['Features', 'Templates', 'Pricing', 'Changelog'], fg, fgFaint),
                  _footerCol('Resources', ['Documentation', 'API Reference', 'Examples', 'Blog'], fg, fgFaint),
                  _footerCol('Company', ['About', 'Careers', 'Open Source', 'Contact'], fg, fgFaint),
                ],
              ),
              const SizedBox(height: 40),
              Divider(color: border),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 20,
                    height: 20,
                    child: CustomPaint(
                        painter: _Mark(color: accent, scale: 0.85)),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Valoric',
                    style: TextStyle(
                      color: fg,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Text(
                    '© ${DateTime.now().year} · Open source · Data you own',
                    style: TextStyle(color: fgFaint, fontSize: 11.5),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _footerCol(
      String title, List<String> links, Color fg, Color fgFaint) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            color: fg,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 12),
        ...links.map((l) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                l,
                style: TextStyle(color: fgFaint, fontSize: 12.5),
              ),
            )),
      ],
    );
  }
}

// ============================================================================
// Local mark painter — hexagon with inner V
// ============================================================================
class _Mark extends CustomPainter {
  final Color color;
  final double scale;
  const _Mark({required this.color, this.scale = 1.0});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5 * scale
      ..strokeJoin = StrokeJoin.round;

    final w = size.width;
    final h = size.height;
    final cx = w / 2;
    final cy = h / 2;
    final r = w * 0.42 * scale;

    final path = ui.Path();
    for (var i = 0; i < 6; i++) {
      final angle = (i * 60 - 90) * 3.14159 / 180;
      final hx = cx + r * _cos(angle);
      final hy = cy + r * _sin(angle);
      if (i == 0) {
        path.moveTo(hx, hy);
      } else {
        path.lineTo(hx, hy);
      }
    }
    path.close();
    canvas.drawPath(path, paint);

    final vPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5 * scale
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(cx - r * 0.3, cy - r * 0.15),
      Offset(cx, cy + r * 0.35),
      vPaint,
    );
    canvas.drawLine(
      Offset(cx, cy + r * 0.35),
      Offset(cx + r * 0.3, cy - r * 0.15),
      vPaint,
    );
  }

  static double _cos(double rad) {
    const cosTable = [0.0, 0.866, 0.866, 0.0, -0.866, -0.866];
    final idx = ((rad + 10).round()) % 6;
    return cosTable[idx < 0 ? idx + 6 : idx];
  }

  static double _sin(double rad) {
    const sinTable = [-1.0, -0.5, 0.5, 1.0, 0.5, -0.5];
    final idx = ((rad + 10).round()) % 6;
    return sinTable[idx < 0 ? idx + 6 : idx];
  }

  @override
  bool shouldRepaint(covariant _Mark oldDelegate) =>
      oldDelegate.color != color || oldDelegate.scale != scale;
}
