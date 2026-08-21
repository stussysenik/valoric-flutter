// Test the evals framework against known-good and known-bad documents.
// The cheap signal: a well-structured app scores high, a broken one scores low.

import 'package:flutter_test/flutter_test.dart';
import 'package:valoric/src/ai/enhanced_mock_generator.dart';
import 'package:valoric/src/ai/generator.dart';
import 'package:valoric/src/evals/eval_runner.dart';

void main() {
  group('EvalRunner', () {
    test('scores a generated app', () async {
      final gen = const EnhancedMockGenerator();
      final generated = await gen.generate(
          const Prompt('a todo app with a list and add button'));
      final result = EvalRunner.evaluate(generated.json);

      expect(result.passesParse, true);
      expect(result.score, greaterThan(0));
      expect(result.grade, isIn(['A', 'B', 'C', 'D', 'F']));
      expect(result.criteria, isNotEmpty);
    });

    test('scores 0 for invalid JSON', () {
      final result = EvalRunner.evaluate('not json');
      expect(result.passesParse, false);
      expect(result.score, 0);
    });

    test('scores 0 for structurally broken IR', () {
      // Missing "root" key — fails gate 1.
      final result = EvalRunner.evaluate('{"v":0,"cells":[],"edges":[]}');
      expect(result.passesParse, false);
      expect(result.score, 0);
    });

    test('static app (no buttons/inputs) scores low on interactivity', () {
      // A valid IR with only text nodes — no interactivity.
      const ir = '''
      {
        "v": 0,
        "cells": [],
        "edges": [],
        "root": {
          "id": "root",
          "k": "stack", "dir": "v", "gap": "within-group",
          "kids": [
            {"id": "title", "pos": "A", "k": "text", "content": "Hello World"},
            {"id": "body", "pos": "B", "k": "text", "content": "This is a static page with no interactivity"}
          ]
        }
      }
      ''';
      final result = EvalRunner.evaluate(ir);
      expect(result.passesParse, true);

      final interactivity = result.criteria
          .firstWhere((c) => c.name == 'interactivity');
      expect(interactivity.score, 0.0);
    });

    test('app with buttons and inputs scores on interactivity', () {
      const ir = '''
      {
        "v": 0,
        "cells": [
          {"id": "todos", "ty": {"t":"list","of":{"t":"rec","fields":[{"name":"key","ty":"str"},{"name":"title","ty":"str"}]}},
           "init": {"t":"list","of":{"t":"rec","fields":[{"name":"key","ty":"str"},{"name":"title","ty":"str"}]},
             "items":[
               {"t":"rec","fields":[{"k":"key","v":"i0"},{"k":"title","v":"First task"}]},
               {"t":"rec","fields":[{"k":"key","v":"i1"},{"k":"title","v":"Second task"}]},
               {"t":"rec","fields":[{"k":"key","v":"i2"},{"k":"title","v":"Third task"}]}
             ]}},
          {"id": "seq", "ty": "int", "init": 3},
          {"id": "draft", "ty": "str", "init": ""}
        ],
        "edges": [],
        "root": {
          "id": "root",
          "k": "stack", "dir": "v", "gap": "within-group",
          "kids": [
            {"id": "title", "pos": "A", "k": "text", "content": "My Todo List"},
            {"id": "input", "pos": "B", "k": "input", "cell": "draft", "placeholder": "What needs to be done?"},
            {"id": "add", "pos": "C", "k": "button", "label": "Add", "act": {"a":"append","list":"todos","seq":"seq","fields":[{"name":"title","from":{"cell":"draft"}}]}},
            {"id": "list", "pos": "D", "k": "each", "src": "todos", "kids":[
              {"id": "row", "pos": "A", "k": "text", "content": "task"}
            ]}
          ]
        }
      }
      ''';
      final result = EvalRunner.evaluate(ir);
      expect(result.passesParse, true);

      final interactivity = result.criteria
          .firstWhere((c) => c.name == 'interactivity');
      expect(interactivity.score, greaterThan(0));
    });

    test('empty list scores low on realism', () {
      const ir = '''
      {
        "v": 0,
        "cells": [
          {"id": "items", "ty": {"t":"list","of":"str"}, "init": {"t":"list","of":"str","items":[]}}
        ],
        "edges": [],
        "root": {
          "id": "root",
          "k": "stack", "dir": "v", "gap": "within-group",
          "kids": [
            {"id": "title", "pos": "A", "k": "text", "content": "Empty List"},
            {"id": "btn", "pos": "B", "k": "button", "label": "Click", "act": {"a":"set","cell":"items","to":{"t":"list","of":"str","items":[]}}}
          ]
        }
      }
      ''';
      final result = EvalRunner.evaluate(ir);
      expect(result.passesParse, true);

      final realism = result.criteria.firstWhere((c) => c.name == 'realism');
      expect(realism.score, lessThan(1.0));
      expect(realism.findings, isNotEmpty);
    });

    test('result serializes to JSON', () async {
      final gen = const EnhancedMockGenerator();
      final generated = await gen.generate(
          const Prompt('a landing page'));
      final result = EvalRunner.evaluate(generated.json);

      final json = result.toJson();
      expect(json['score'], isA<double>());
      expect(json['grade'], isA<String>());
      expect(json['passesParse'], isA<bool>());
      expect(json['criteria'], isA<List<dynamic>>());
    });
  });
}
