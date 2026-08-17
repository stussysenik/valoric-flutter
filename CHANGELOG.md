# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [0.1.0] - 2026-08-17

### Added
- Verified functional kernel: IR → parse → eval → emit (174 tests passing)
- Closed algebra: Ty, Val, Expr, Fn, ActionData, NodeKind as sealed sums
- Two-gate parser (shape + graph) with self-correcting Cerebras repair loop
- Builder surface: three-panel IDE, preview canvas, inspector, time-travel
- Credit system with Stripe Checkout integration (Convex backend)
- 4 switchable design systems (native, minimal, token, carbon)
- MCP server + agent gateway for metered AI tool calls
- Interview wizard for context-driven generation
