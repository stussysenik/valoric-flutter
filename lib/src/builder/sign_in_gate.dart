// Sign-in gate — shown when a live generator is selected but the user is
// not signed in to Convex. Collects email (+ optional name), calls
// ConvexClient.signIn, and persists the resulting userId.

import 'package:flutter/material.dart';

import '../cloud/convex_client.dart';
import 'convex_session.dart';

class SignInGate extends StatefulWidget {
  final ConvexClient client;
  final ConvexSession session;
  final VoidCallback onSignedIn;

  const SignInGate({
    super.key,
    required this.client,
    required this.session,
    required this.onSignedIn,
  });

  @override
  State<SignInGate> createState() => _SignInGateState();
}

class _SignInGateState extends State<SignInGate> {
  final _emailController = TextEditingController();
  final _nameController = TextEditingController();
  bool _loading = false;
  String? _error;

  bool get _canSubmit =>
      _emailController.text.trim().isNotEmpty && !_loading;

  @override
  void dispose() {
    _emailController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final email = _emailController.text.trim();
    if (email.isEmpty) {
      setState(() => _error = 'Email is required');
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final userId = await widget.client.signIn(
        email: email,
        name: _nameController.text.trim(),
      );
      widget.session.userId = userId;
      widget.session.email = email;
      widget.onSignedIn();
    } catch (e) {
      setState(() => _error = 'Sign-in failed: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Sign in to generate',
                  style: theme.textTheme.titleLarge,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  'Live generation costs credits. Sign in with your email to '
                  'start with 3 free trial credits.',
                  style: theme.textTheme.bodySmall,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
                TextField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: InputDecoration(
                    labelText: 'Email',
                    border: const OutlineInputBorder(),
                    errorText: _error,
                  ),
                  enabled: !_loading,
                  onSubmitted: (_) => _canSubmit ? _submit() : null,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'Name (optional)',
                    border: OutlineInputBorder(),
                  ),
                  enabled: !_loading,
                  onSubmitted: (_) => _canSubmit ? _submit() : null,
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: _canSubmit ? _submit : null,
                  child: _loading
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Continue'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
