# Valoric for Flutter — AI Agent Rules

This file provides Flutter and Dart best practices for AI coding agents.
It combines the official Flutter rules with project-specific conventions.

## Flutter & Dart Rules

For comprehensive Flutter and Dart development rules, see:
- `.agents/rules/flutter_rules.md` — Official Flutter team rules (10k chars)

## Project-Specific Rules

This project uses a closed-algebra IR kernel. Key conventions:

1. **Closed algebras only.** All switches over sealed types must stay exhaustive.
2. **Immutability.** `App`, nodes, cells, values are all immutable.
3. **Canonical JSON is integer-only and deterministic.**
4. **No object holds hidden state.** `UI = f(state)`.
5. **Time is a value, not a service.** The `clock` cell is pulsed by the caller.

For the full project architecture, see `CLAUDE.md`.

## Available Agent Skills

This project includes domain-specific agent skills in `.agents/skills/`:
- `dart-add-unit-test`, `dart-run-static-analysis`, `dart-fix-runtime-errors`
- `flutter-add-widget-test`, `flutter-add-integration-test`
- `flutter-build-responsive-layout`, `flutter-fix-layout-issues`
- And more. Ask your agent to list installed skills for details.

## MCP Server

The Dart and Flutter MCP server is configured in `.mcp.json`.
It provides tools for: hot reload, widget inspection, pub dependency management,
Dart analysis, formatting, testing, and more.
