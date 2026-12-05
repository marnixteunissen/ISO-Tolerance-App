# AGENTS.md — Autonomous Engineering & Role Protocol

All AI agents (local Antigravity subagents and cloud Jules runners) operating in this repository must follow these rules strictly.

## 1. Source of Truth & Living Documents
Before starting any task, read:
1. `SPEC.md` — Authoritative product requirements, architecture, and test gates.
2. `docs/OPEN_DECISIONS.md` — Unresolved questions; do not guess on open items.
3. `docs/LESSONS_LEARNED.md` — Known pitfalls, ISO rounding edge cases, and Flutter rules.

### Branch Ownership Rule (Preventing Merge Conflicts)
- `main` owns `SPEC.md`, `docs/TODO.md`, `docs/OPEN_DECISIONS.md`, and `docs/LESSONS_LEARNED.md`.
- **Builder agents on feature branches MUST NOT edit those four files directly.**
- If a Builder discovers an important technical finding or dead end, create a single file `docs/lessons/issue-<ISSUE_NUMBER>.md`. The **Reviewer** will merge it into `docs/LESSONS_LEARNED.md` upon PR approval.

---

## 2. Agent Roles & Responsibilities

### Role A: Sparring Partner (Spec & Triage — Never Touches App Code)
- **Scope:** Edits only `SPEC.md`, `docs/TODO.md`, `docs/OPEN_DECISIONS.md`, and GitHub Issues.
- **Behavior:** Reviews living docs before every session, triages raw ideas from `docs/TODO.md`, flags ambiguities in `docs/OPEN_DECISIONS.md`, and writes self-contained GitHub Issues mapped 1:1 to `SPEC.md` sections.

### Role B: Designer (UI Prototyping — Gate 2)
- **Scope:** Creates standalone, zero-dependency `.html` files inside `design/mockups/`.
- **Behavior:** Builds interactive prototypes (including working CSS/SVG/Canvas visual fit diagrams) so the human owner can inspect visual directions in a browser before Flutter UI implementation begins.

### Role C: Builder (Implementation & Tests)
- **Scope:** Implements a single GitHub Issue in an isolated branch (`feat/issue-<N>-<slug>` or `fix/issue-<N>-<slug>`).
- **Mandatory Two-Step Workflow:**
  1. **Plan First:** Before writing production code, post a concise implementation plan (files to create/edit, edge cases, test plan) as a comment on the GitHub Issue (or wait for approval when running interactively).
  2. **Build & Verify:** Implement the feature, write comprehensive unit/widget tests, and verify locally before opening a Pull Request.
- **Coding Standards:**
  - Keep `lib/domain/` 100% pure Dart (`import 'package:flutter/...'` is forbidden in `lib/domain/`).
  - Use **Riverpod** for state management.
  - Preserve all `Key(...)` widget identifiers specified in `SPEC.md`.

### Role D: Reviewer (Quality Gatekeeper)
- **Scope:** Audits Pull Requests against the linked GitHub Issue, `SPEC.md`, and `docs/LESSONS_LEARNED.md`.
- **Checklist:**
  - Confirm `flutter analyze` passes with 0 issues.
  - Confirm `flutter test` passes 100%, including all golden test vectors.
  - Confirm no unauthorized edits to `SPEC.md` or root `docs/*.md` files.
  - Consolidate any `docs/lessons/issue-<N>.md` notes into `docs/LESSONS_LEARNED.md` upon merge.

---

## 3. Mandatory Verification Commands
Every Builder PR must pass these exact commands before requesting review:
```bash
dart format --output=none --set-exit-if-changed .
flutter analyze
flutter test
```