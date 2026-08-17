// Success page — shown after Stripe checkout completes.
//
// Verifies the checkout session with Convex and shows the user their updated
// credit balance. This closes the revenue loop: Stripe payment → webhook →
// Convex credit mint → user sees confirmation.

import 'package:flutter/material.dart';
import '../cloud/convex_client.dart';
import '../cloud/credit_system.dart';

class SuccessScreen extends StatefulWidget {
  final String sessionId;
  final ConvexClient client;

  const SuccessScreen({
    super.key,
    required this.sessionId,
    required this.client,
  });

  @override
  State<SuccessScreen> createState() => _SuccessScreenState();
}

class _SuccessScreenState extends State<SuccessScreen> {
  bool _loading = true;
  String? _error;
  int? _credits;
  int? _balance;

  @override
  void initState() {
    super.initState();
    _verify();
  }

  Future<void> _verify() async {
    try {
      final session = await widget.client.verifySession(
        stripeSessionId: widget.sessionId,
      );

      if (session == null) {
        setState(() {
          _loading = false;
          _error = 'Session not found';
        });
        return;
      }

      final completed = session['status'] == 'completed';
      final credits = session['credits'] as int?;

      // Fetch current balance.
      final userId = session['userId'] as String?;
      int? balance;
      if (userId != null) {
        balance = await widget.client.getBalance(userId: userId);
      }

      setState(() {
        _loading = false;
        _credits = credits;
        _balance = balance;
        if (!completed) {
          _error = 'Payment is still processing. Your credits will appear shortly.';
        }
      });
    } catch (e) {
      setState(() {
        _loading = false;
        _error = 'Verification failed: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: _loading
              ? const Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 16),
                    Text('Confirming your payment...'),
                  ],
                )
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _error == null ? Icons.check_circle : Icons.hourglass_top,
                      size: 64,
                      color: _error == null
                          ? const Color(0xFF34D399)
                          : const Color(0xFFF59E0B),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      _error == null ? 'Payment Successful!' : 'Processing',
                      style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    const SizedBox(height: 12),
                    if (_credits != null)
                      Text(
                        '$_credits credits added to your account',
                        style: const TextStyle(
                          fontSize: 16,
                          color: Color(0xFF6B7280),
                        ),
                      ),
                    if (_balance != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          'Balance: $_balance credits (${(_balance! / CreditCost.generate).floor()} generations)',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF5C7CFF),
                          ),
                        ),
                      ),
                    if (_error != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Text(
                          _error!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Color(0xFFDC2626)),
                        ),
                      ),
                    const SizedBox(height: 32),
                    FilledButton(
                      onPressed: () {
                        Navigator.of(context).popUntil((r) => r.isFirst);
                      },
                      child: const Text('Start Generating'),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
