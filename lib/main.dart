// Valoric for Flutter — launch surface. Loads the canonical todos corpus,
// runs it through both gates, and either renders the live app or surfaces the
// refusal honestly. No fake success: a refused document shows *why*, not a blank
// screen.
//
// The corpus is embedded at compile time (see lib/src/corpus/todos_corpus.dart)
// so the demo is self-contained — no server or asset-pipeline dependency.

import 'package:flutter/material.dart';

import 'src/corpus/todos_corpus.dart';
import 'src/ir/ir.dart';
import 'src/ir/parse.dart';
import 'src/emit/emit.dart';

void main() {
  runApp(const ValoricRoot());
}

class ValoricRoot extends StatefulWidget {
  const ValoricRoot({super.key});

  @override
  State<ValoricRoot> createState() => _ValoricRootState();
}

class _ValoricRootState extends State<ValoricRoot> {
  late final Future<Parsed> _loaded;

  @override
  void initState() {
    super.initState();
    _loaded = _load();
  }

  Future<Parsed> _load() async {
    // The embed is a compile-time const, but we still route through the async
    // FutureBuilder so a refused document (PRefusal) renders the refusal view
    // rather than throwing.
    return parseApp(kTodosCorpus);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Valoric',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: const Color(0xFF2563EB)),
      home: FutureBuilder<Parsed>(
        future: _loaded,
        builder: (context, snap) {
          if (snap.hasError) {
            return Scaffold(
              body: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text('Load error: ${snap.error}',
                      style: const TextStyle(color: Colors.red, fontSize: 14)),
                ),
              ),
            );
          }
          if (!snap.hasData) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }
          final parsed = snap.data!;
          return switch (parsed) {
            PApp(app: final app) => ValoricApp(app: app),
            PRefusal(refusal: final r) => _RefusalView(refusal: r),
          };
        },
      ),
    );
  }
}

class _RefusalView extends StatelessWidget {
  final Refusal refusal;
  const _RefusalView({required this.refusal});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Refused — gate ${refusal.gate}',
                  style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 8),
              Text('at ${refusal.path}'),
              const SizedBox(height: 8),
              Text(refusal.msg),
            ],
          ),
        ),
      ),
    );
  }
}
