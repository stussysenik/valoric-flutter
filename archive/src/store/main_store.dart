// ignore: deprecated_member_use
import 'dart:html' as html;

import 'package:flutter/material.dart';

import '../ai/enhanced_mock_generator.dart';
import '../ai/generator.dart';
import '../cloud/convex_client.dart';
import '../cloud/credit_system.dart';
import '../emit/emit.dart';
import '../emit/web_emit.dart';
import '../eval/eval.dart';
import '../ir/ir.dart' hide App;
import '../ir/parse.dart';
import 'success_screen.dart';

/// The Valoric Web Store — a single-page, sellable product.
///
/// Convex-backed: auth, credits, and checkout all flow through the Convex
/// backend. The mock generator runs offline so the demo works without a key;
/// credits and purchases are real.
///
/// Run with: flutter run -d chrome lib/src/store/main_store.dart
void main() {
  runApp(const ValoricStoreApp());
}

class ValoricStoreApp extends StatelessWidget {
  const ValoricStoreApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Valoric — AI Landing Page Generator',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF5C7CFF),
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: const Color(0xFFFFFFFF),
      ),
      home: const StorePage(),
    );
  }
}

class StorePage extends StatefulWidget {
  const StorePage({super.key});

  @override
  State<StorePage> createState() => _StorePageState();
}

class _StorePageState extends State<StorePage> {
  final _promptController = TextEditingController();
  static const _generator = EnhancedMockGenerator();

  // Convex client — talks to the Convex backend for auth/credits/checkout.
  // In production, set CONVEX_SITE_URL via --dart-define.
  late final ConvexClient _convex;

  GenerationStatus _status = GenerationStatus.idle;
  PApp? _parsed;
  String? _error;

  // Auth state — Convex user ID stored in localStorage (ephemeral session).
  String? _userId;
  String? _userEmail;

  // Credits — fetched from Convex.
  int _balance = 0;
  bool _creditsLoading = true;

  // Generation history.
  final List<_GenerationRecord> _history = [];

  @override
  void initState() {
    super.initState();
    final convexUrl = const String.fromEnvironment(
      'CONVEX_SITE_URL',
      defaultValue: 'http://127.0.0.1:3211',
    );
    _convex = ConvexClient(siteUrl: convexUrl);
    _loadSession();
  }

  // ── Session ──────────────────────────────────────────────────────────────

  void _loadSession() {
    final userId = html.window.localStorage['valoric_user_id'];
    final email = html.window.localStorage['valoric_email'];
    if (userId != null && userId.isNotEmpty) {
      setState(() {
        _userId = userId;
        _userEmail = email;
      });
      _refreshBalance();
    } else {
      setState(() => _creditsLoading = false);
    }
  }

  Future<void> _signIn(String email, String name) async {
    try {
      final userId = await _convex.signIn(email: email, name: name);
      html.window.localStorage['valoric_user_id'] = userId;
      html.window.localStorage['valoric_email'] = email;
      setState(() {
        _userId = userId;
        _userEmail = email;
      });
      await _refreshBalance();
    } catch (e) {
      setState(() => _error = 'Sign in failed: $e');
    }
  }

  void _signOut() {
    html.window.localStorage.remove('valoric_user_id');
    html.window.localStorage.remove('valoric_email');
    setState(() {
      _userId = null;
      _userEmail = null;
      _balance = 0;
    });
  }

  // ── Credits ──────────────────────────────────────────────────────────────

  Future<void> _refreshBalance() async {
    if (_userId == null) return;
    setState(() => _creditsLoading = true);
    try {
      final balance = await _convex.getBalance(userId: _userId!);
      setState(() {
        _balance = balance;
        _creditsLoading = false;
      });
    } catch (e) {
      setState(() => _creditsLoading = false);
    }
  }

  // ── Generation ───────────────────────────────────────────────────────────

  Future<void> _generate() async {
    final prompt = _promptController.text.trim();
    if (prompt.isEmpty) return;

    // Check credits via Convex (server-side).
    if (_userId != null) {
      try {
        final canAfford = await _convex.canAfford(
          userId: _userId!,
          operation: 'generate',
        );
        if (!canAfford) {
          setState(() {
            _error =
                'Not enough credits. You have $_balance credits. Generation costs ${CreditCost.generate} credits.';
          });
          _showBuyCreditsDialog();
          return;
        }
      } catch (e) {
        // If Convex is unreachable, fall through to local check.
        if (_balance < CreditCost.generate) {
          setState(() {
            _error =
                'Not enough credits. You have $_balance credits. Generation costs ${CreditCost.generate} credits.';
          });
          _showBuyCreditsDialog();
          return;
        }
      }
    } else {
      // Not signed in — allow demo generation (no credit cost).
      // In production, require sign-in.
    }

    setState(() {
      _status = GenerationStatus.generating;
      _error = null;
    });

    try {
      final generated = await _generator.generate(Prompt(prompt));
      final parsed = parseApp(generated.json);

      if (!mounted) return;

      switch (parsed) {
        case PApp(app: final app):
          // Burn credits via Convex (server-side).
          if (_userId != null) {
            try {
              final result = await _convex.burnCredits(
                userId: _userId!,
                operation: 'generate',
              );
              _balance = result['newBalance'] as int;
            } catch (e) {
              setState(() {
                _status = GenerationStatus.error;
                _error = 'Credit deduction failed: $e';
              });
              return;
            }
          }
          _recordGeneration(prompt);
          setState(() {
            _status = GenerationStatus.ready;
            _parsed = PApp(app);
          });
        case PRefusal(refusal: final r):
          setState(() {
            _status = GenerationStatus.refused;
            _error = r.render();
          });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _status = GenerationStatus.error;
        _error = e.toString();
      });
    }
  }

  void _recordGeneration(String prompt) {
    _history.insert(
      0,
      _GenerationRecord(
        prompt: prompt,
        at: DateTime.now(),
        creditsUsed: CreditCost.generate,
      ),
    );
  }

  // ── Checkout ─────────────────────────────────────────────────────────────

  Future<void> _buyCredits(String packageId) async {
    final pkg = CreditPackages.byId(packageId);
    if (pkg == null) return;

    // Require sign-in for purchase.
    if (_userId == null) {
      _showSignInDialog(onSignIn: () => _buyCredits(packageId));
      return;
    }

    try {
      final baseUrl = html.window.location.origin;
      final result = await _convex.createCheckoutSession(
        packageId: packageId,
        userId: _userId!,
        customerEmail: _userEmail ?? '',
        baseUrl: baseUrl,
      );
      final url = result['url'] as String?;
      if (url != null) {
        html.window.location.href = url;
        return;
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Checkout failed: $e'),
            backgroundColor: const Color(0xFFDC2626),
          ),
        );
      }
    }
  }

  void _showBuyCreditsDialog() {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Buy Credits'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Your balance: $_balance credits'),
            const SizedBox(height: 16),
            for (final pkg in CreditPackages.all)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () {
                      Navigator.pop(context);
                      _buyCredits(pkg.id);
                    },
                    child: Text(
                        '${pkg.name}: ${pkg.credits} credits for \$${pkg.priceDollars.toStringAsFixed(0)}'),
                  ),
                ),
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _showSignInDialog({VoidCallback? onSignIn}) {
    final emailController = TextEditingController();
    final nameController = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sign In'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(
                labelText: 'Name',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: emailController,
              decoration: const InputDecoration(
                labelText: 'Email',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              final email = emailController.text.trim();
              final name = nameController.text.trim();
              if (email.isNotEmpty && name.isNotEmpty) {
                Navigator.pop(context);
                await _signIn(email, name);
                onSignIn?.call();
              }
            },
            child: const Text('Sign In'),
          ),
        ],
      ),
    );
  }

  // ── Export ───────────────────────────────────────────────────────────────

  void _exportHtml() {
    final app = _parsed?.app;
    if (app == null) return;
    final htmlOutput = WebEmit.render(app);
    // Trigger download.
    final blob = html.Blob([htmlOutput], 'text/html');
    final url = html.Url.createObjectUrlFromBlob(blob);
    // ignore: unused_local_variable
    final anchor = html.document.createElement('a') as html.AnchorElement
      ..href = url
      ..download = 'valoric-app.html'
      ..click();
    html.Url.revokeObjectUrl(url);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('HTML exported (${htmlOutput.length} bytes)'),
        backgroundColor: const Color(0xFF34D399),
      ),
    );
  }

  // ── Build ────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    // Check for success route.
    final uri = Uri.tryParse(html.window.location.href);
    final sessionId = uri?.queryParameters['session_id'];
    if (sessionId != null && sessionId.isNotEmpty) {
      return SuccessScreen(sessionId: sessionId, client: _convex);
    }

    return Scaffold(
      body: SingleChildScrollView(
        child: Column(
          children: [
            _buildHero(context),
            _buildGenerateSection(context),
            if (_parsed != null) _buildPreviewSection(context),
            _buildPricingSection(context),
            _buildFooter(context),
          ],
        ),
      ),
    );
  }

  Widget _buildHero(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 80, horizontal: 24),
      child: Column(
        children: [
          Text(
            'Valoric',
            style: Theme.of(context).textTheme.displayLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: -2,
                ),
          ),
          const SizedBox(height: 16),
          Text(
            'Generate beautiful one-pager landing pages with AI.\nDescribe your app. Get a production-ready page in seconds.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: const Color(0xFF6B7280),
                  height: 1.5,
                ),
          ),
          const SizedBox(height: 24),
          // Credit balance + auth chip.
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFFF3F4F6),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.bolt, size: 16, color: Color(0xFF5C7CFF)),
                    const SizedBox(width: 6),
                    _creditsLoading
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(
                            '$_balance credits',
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF374151),
                            ),
                          ),
                    const SizedBox(width: 8),
                    TextButton(
                      onPressed: _showBuyCreditsDialog,
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: const Text('Buy'),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              if (_userId != null)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF0FDF4),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFBBF7D0)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _userEmail ?? '',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF166534),
                        ),
                      ),
                      const SizedBox(width: 6),
                      GestureDetector(
                        onTap: _signOut,
                        child: const Icon(Icons.close,
                            size: 14, color: Color(0xFF166534)),
                      ),
                    ],
                  ),
                )
              else
                OutlinedButton(
                  onPressed: () => _showSignInDialog(),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 8),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: const Text('Sign In'),
                ),
            ],
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: () {
              // Scroll to generate section
            },
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
            ),
            child: const Text('Start Generating — Free'),
          ),
        ],
      ),
    );
  }

  Widget _buildGenerateSection(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
      color: const Color(0xFFF9FAFB),
      child: Column(
        children: [
          Text(
            'Generate Your Landing Page',
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: 600,
            child: TextField(
              controller: _promptController,
              maxLines: 3,
              decoration: InputDecoration(
                hintText:
                    'Describe your landing page (e.g., "A coffee shop called Brew & Bean with a menu, location, and reviews")',
                border: const OutlineInputBorder(),
                filled: true,
                fillColor: Colors.white,
                suffixIcon: _status == GenerationStatus.generating
                    ? const Padding(
                        padding: EdgeInsets.all(12),
                        child: SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      )
                    : null,
              ),
            ),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed:
                _status == GenerationStatus.generating ? null : _generate,
            child: Text(
              _status == GenerationStatus.generating
                  ? 'Generating...'
                  : 'Generate (${CreditCost.generate} credits)',
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 16),
            Text(_error!, style: const TextStyle(color: Colors.red)),
          ],
        ],
      ),
    );
  }

  Widget _buildPreviewSection(BuildContext context) {
    final app = _parsed?.app;
    if (app == null) return const SizedBox.shrink();

    final rt = Eval.init(app);

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
      child: Column(
        children: [
          Text(
            'Preview',
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 24),
          Container(
            constraints: const BoxConstraints(maxWidth: 900),
            decoration: BoxDecoration(
              border: Border.all(color: const Color(0xFFE5E7EB)),
              borderRadius: BorderRadius.circular(12),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  color: const Color(0xFFF9FAFB),
                  child: Row(
                    children: [
                      const Text('Live Preview',
                          style: TextStyle(fontWeight: FontWeight.w600)),
                      const Spacer(),
                      TextButton.icon(
                        onPressed: _exportHtml,
                        icon: const Icon(Icons.download_outlined, size: 16),
                        label: const Text('Export HTML'),
                      ),
                    ],
                  ),
                ),
                SizedBox(
                  height: 500,
                  child: SingleChildScrollView(
                    child: ValoricApp(
                      app: app,
                      rt: rt,
                      brightness: Brightness.light,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPricingSection(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 64, horizontal: 24),
      color: const Color(0xFFF9FAFB),
      child: Column(
        children: [
          Text(
            'Simple Pricing',
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 32),
          Wrap(
            spacing: 24,
            runSpacing: 24,
            alignment: WrapAlignment.center,
            children: [
              _buildPricingCard(
                context,
                'Starter',
                '\$9',
                '10 generations',
                'Perfect for trying Valoric',
                'starter',
              ),
              _buildPricingCard(
                context,
                'Pro',
                '\$39',
                '50 generations',
                'For regular use',
                'pro',
              ),
              _buildPricingCard(
                context,
                'Team',
                '\$149',
                '200 generations',
                'For teams and agencies',
                'team',
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPricingCard(BuildContext context, String name, String price,
      String description, String subtext, String packageId) {
    return Container(
      width: 260,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Column(
        children: [
          Text(name,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  )),
          const SizedBox(height: 8),
          Text(price,
              style: Theme.of(context).textTheme.displaySmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  )),
          const SizedBox(height: 4),
          Text(description,
              style: const TextStyle(color: Color(0xFF6B7280))),
          const SizedBox(height: 4),
          Text(subtext,
              style: const TextStyle(color: Color(0xFF9CA3AF), fontSize: 12)),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: () => _buyCredits(packageId),
              child: const Text('Buy Credits'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFooter(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 24),
      child: Column(
        children: [
          Text(
            '© 2026 Valoric — The open-source substrate where invalid software is unrepresentable.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: const Color(0xFF9CA3AF),
                ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              TextButton(
                onPressed: () {},
                child: const Text('Terms'),
              ),
              TextButton(
                onPressed: () {},
                child: const Text('Privacy'),
              ),
              TextButton(
                onPressed: () {},
                child: const Text('GitHub'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// A record of one generation — for the dashboard history.
class _GenerationRecord {
  final String prompt;
  final DateTime at;
  final int creditsUsed;
  const _GenerationRecord({
    required this.prompt,
    required this.at,
    required this.creditsUsed,
  });
}
