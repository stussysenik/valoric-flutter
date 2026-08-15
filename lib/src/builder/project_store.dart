// Project model + persistent store for managing multiple projects.
//
// A [Project] is the unit of work: a prompt, the generated IR, and metadata.
// Projects persist to localStorage on web (via conditional import); on other
// platforms they live in memory and are lost on restart. The store is a
// simple immutable snapshot — every mutation returns a new list, so the UI
// can diff and repaint without manual bookkeeping.

import 'dart:convert';

import '../ai/generator.dart';
import '../ir/ir.dart';
import 'persistence.dart';

/// One project — a prompt, the generated IR, and metadata.
class Project {
  final String id;
  final String name;
  final String prompt;
  final String rawJson;
  final DateTime createdAt;
  final DateTime updatedAt;
  final GenerationStatus status;
  final String? refusalText;

  const Project({
    required this.id,
    required this.name,
    required this.prompt,
    required this.rawJson,
    required this.createdAt,
    required this.updatedAt,
    this.status = GenerationStatus.ready,
    this.refusalText,
  });

  /// A short display name derived from the prompt.
  String get displayName {
    if (name.isNotEmpty) return name;
    // Use the first ~40 chars of the prompt as a name
    final clean = prompt.replaceAll('\n', ' ').trim();
    return clean.length > 40 ? '${clean.substring(0, 40)}…' : clean;
  }

  /// A one-line summary for the project card.
  String get summary {
    final wordCount = prompt.split(RegExp(r'\s+')).length;
    final cellsCount = _countCells();
    return '$wordCount words · $cellsCount cells · ${_statusLabel()}';
  }

  int _countCells() {
    // Quick parse to count cells without full validation
    final marker = '"cells":';
    final idx = rawJson.indexOf(marker);
    if (idx < 0) return 0;
    var count = 0;
    var depth = 0;
    for (var i = idx; i < rawJson.length; i++) {
      if (rawJson[i] == '[') depth++;
      if (rawJson[i] == ']') {
        depth--;
        if (depth == 0) break;
      }
      if (rawJson[i] == '{') count++;
    }
    return count;
  }

  String _statusLabel() => switch (status) {
        GenerationStatus.ready => 'ready',
        GenerationStatus.refused => 'refused',
        GenerationStatus.error => 'error',
        _ => 'unknown',
      };

  Project copyWith({
    String? name,
    String? prompt,
    String? rawJson,
    DateTime? updatedAt,
    GenerationStatus? status,
    String? refusalText,
  }) =>
      Project(
        id: id,
        name: name ?? this.name,
        prompt: prompt ?? this.prompt,
        rawJson: rawJson ?? this.rawJson,
        createdAt: createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
        status: status ?? this.status,
        refusalText: refusalText ?? this.refusalText,
      );

  /// Serializes this project to a JSON-encodable map.
  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'prompt': prompt,
        'rawJson': rawJson,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
        'status': status.name,
        'refusalText': refusalText,
      };

  /// Deserializes a project from a JSON map. Returns null if the data is
  /// malformed — callers should skip corrupted entries rather than crash.
  static Project? fromJson(Map<String, dynamic> json) {
    try {
      return Project(
        id: json['id'] as String,
        name: json['name'] as String? ?? '',
        prompt: json['prompt'] as String? ?? '',
        rawJson: json['rawJson'] as String? ?? '',
        createdAt: DateTime.parse(json['createdAt'] as String),
        updatedAt: DateTime.parse(json['updatedAt'] as String),
        status: GenerationStatus.values
            .firstWhere((e) => e.name == json['status'], orElse: () => GenerationStatus.ready),
        refusalText: json['refusalText'] as String?,
      );
    } catch (_) {
      return null;
    }
  }
}

/// Project store with persistence. Notifies listeners on change so the
/// home screen repaints. On web, projects survive page reload via
/// localStorage; on other platforms they live in memory and are lost on
/// restart. The persistence seam is isolated to the conditional export in
/// `persistence.dart` — swap in a different backend there without touching
/// this file.
class ProjectStore {
  final List<Project> _projects = [];
  final List<void Function()> _listeners = [];
  final Persistence _persistence = createPersistence();

  /// Constructs a ProjectStore and loads any persisted projects.
  ProjectStore() {
    _load();
  }

  /// Loads projects from persistence into the store.
  void _load() {
    final json = _persistence.loadProjects();
    if (json == null || json.isEmpty) return;
    try {
      final list = jsonDecode(json) as List;
      for (final item in list) {
        final project = Project.fromJson(item as Map<String, dynamic>);
        if (project != null) _projects.add(project);
      }
    } catch (_) {
      // Corrupted data — start clean rather than crash.
    }
  }

  /// Saves the current projects to persistence.
  void _save() {
    final json = jsonEncode(_projects.map((p) => p.toJson()).toList());
    _persistence.saveProjects(json);
  }

  List<Project> get projects => List.unmodifiable(_projects);

  void addListener(void Function() fn) => _listeners.add(fn);
  void removeListener(void Function() fn) => _listeners.remove(fn);
  void _notify() {
    _save();
    for (final fn in List.of(_listeners)) {
      fn();
    }
  }

  /// Creates a new project and adds it to the store.
  Project create({
    required String name,
    required String prompt,
    required String rawJson,
    GenerationStatus status = GenerationStatus.ready,
    String? refusalText,
  }) {
    final now = DateTime.now();
    final project = Project(
      id: 'p${now.microsecondsSinceEpoch}',
      name: name,
      prompt: prompt,
      rawJson: rawJson,
      createdAt: now,
      updatedAt: now,
      status: status,
      refusalText: refusalText,
    );
    _projects.insert(0, project);
    _notify();
    return project;
  }

  /// Updates an existing project.
  void update(String id, Project project) {
    final idx = _projects.indexWhere((p) => p.id == id);
    if (idx >= 0) {
      _projects[idx] = project;
      _notify();
    }
  }

  /// Removes a project.
  void remove(String id) {
    _projects.removeWhere((p) => p.id == id);
    _notify();
  }

  /// Finds a project by id.
  Project? findById(String id) {
    for (final p in _projects) {
      if (p.id == id) return p;
    }
    return null;
  }

  /// Creates a sample project for first-run experience.
  Project createSample() {
    return create(
      name: 'Welcome to Valoric',
      prompt:
          'A project management dashboard with kanban boards, team member '
          'directory, time tracking, and analytics. Multi-screen app with '
          'tab navigation, realistic seed data, and full interactivity.',
      rawJson: _sampleJson,
    );
  }

  /// Sample JSON for the first-run experience.
  static const _sampleJson = '''
{
  "v": 0,
  "cells": [
    {"id": "view", "ty": "str", "init": "dashboard"},
    {"id": "dashboard-title", "ty": "str", "init": "Dashboard"}
  ],
  "edges": [],
  "root": {
    "id": "app", "k": "stack", "dir": "v", "gap": "between",
    "kids": [
      {"id": "heading", "k": "text", "content": "Welcome to Valoric", "style": {"step": "6", "weight": "bold"}},
      {"id": "sub", "k": "text", "content": "Generate full production applications from long, real-life prompts. Try the examples below or type your own.", "style": {"fg": "ink-soft", "step": "0"}}
    ]
  }
}''';
}
