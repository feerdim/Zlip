# AGENTS.md — Project Rules & Second Brain Navigation

## Knowledge Base Location
Project specifications and logs are symlinked in `_brain/`.
Use `_brain/00_zlip-moc.md` as the master index when locating documents.

## Session Start Protocol
At the start of a coding session, read ONLY:
1. `_brain/99_logs/handoff.md` — current state, blockers, and immediate next steps.
2. `_brain/30_specs/tasks.md` — active phase checklist.

## Source of Truth (Read On-Demand)
Consult files inside `_brain/30_specs/` only when relevant to the current task:
- `branding-guideline.md` — brand colors, typography, logo usage, and share format.
- `prd.md` — product scope, goals, and high-level user flows.
- `design.md` — design tokens, visual rules, and Google Stitch Project/Screen IDs.
- `tech-spec.md` — architecture, data flow, and tech stack.
- `roadmap.md` — phase boundaries and version targets.
- `decisions.md` — binding architectural/product trade-offs.

## Assets (Read On-Demand)
- `_brain/40_assets/samples/` — read ONLY when working on or testing receipt parsing.
- `_brain/40_assets/logo/` — read ONLY when implementing visual assets or UI branding.

## External Resources (`_brain/50_resources/`)
- **Lookup first (read-through):** Before using web search, MCP docs, or guessing non-trivial third-party library/API behavior, check `_brain/00_zlip-moc.md` for an existing note in `_brain/50_resources/`. Open only the relevant file(s); never bulk-read the folder.
- **Cache distilled findings (write-back):** When external research resolves a non-trivial integration, API limit, or library gotcha, save a concise summary to `_brain/50_resources/<topic-slug>.md` (include `source`, `version`, and `updated: YYYY-MM-DD`). Never dump raw full docs.
- **Keep MOC synced:** Whenever you add or rename a file in `_brain/50_resources/`, immediately register it in `_brain/00_zlip-moc.md` with a one-line "when to read" description.
- **Verify freshness:** If the project's installed dependency version is newer than the note's `version`, re-verify against live docs and update the note.
- **Scope boundary:** Keep third-party technical references here; route session mistakes/corrections to `_brain/99_logs/learnings.md` first.

## Strict Ignore Rules
NEVER read, scan, or index these paths unless explicitly instructed by the user:
- `_brain/10_discovery/` (raw ideas & unvalidated feedback; non-binding)
- `_brain/99_logs/archive/` (completed phase logs; historical only)

## Write & Update Rules
- **Tasks:** Check off completed items in `_brain/30_specs/tasks.md` after verification.
- **Specs:** Do NOT modify `prd.md`, `roadmap.md`, or `design.md` without explicit approval.
- **Decisions:** Append new technical trade-offs to `_brain/30_specs/decisions.md` (max 2–3 lines per entry: context, decision, rationale).
- **Handoff:** Overwrite `_brain/99_logs/handoff.md` ONLY when asked to wrap up or hand off a session.

## Self-Learning Capture
- Whenever the user corrects your approach or you resolve a non-trivial error/gotcha, log it concisely to `_brain/99_logs/learnings.md` (create the file with header `# Learnings Log (Staging)` if missing).
- Avoid duplicates: check existing entries first; if the same pattern exists, increment `count` and update `last`.
- Entry format:
  `- [L-XX] (count: 1 | type: tech|rule|decision | status: pending | last: YYYY-MM-DD) Problem -> Solution.`
- Do not log feature ideas or product feedback here—route them directly to `_brain/10_discovery/brainstorming.md` or `_brain/10_discovery/user-feedback.md`.

## Engineering & Workflow Guardrails
- **Flutter 3.50 Material Import:** Always import `package:material_ui/material_ui.dart` (NEVER deprecated `package:flutter/material.dart`) in all UI files.
- **Strict Dependency Budget:** Keep runtime dependencies strictly to the 7 core packages in `tech-spec.md` plus `material_ui`; do not add unapproved packages (e.g., `intl`, `google_fonts`, `riverpod`, `bloc`, `shared_preferences`). `sqflite_common_ffi` is allowed in `dev_dependencies` only.
- **MVP Test Target:** Primary device/emulator target is **Android** (`minSdk = 24`); run `flutter analyze` and `flutter test` after every milestone.
- **Symlinked `_brain/` Access:** Prefer built-in file tools (`read_file`, `write_file`, `edit_file`) over shell commands when reading/writing inside `_brain/`.
- **Stitch Modal Sync:** When editing chrome or headers on a base Stitch screen, update all sibling bottom-sheet/modal backdrops in the same pass so they never drift out of sync.
- **Android Release & R8 Guardrail:** Build rilis Android (AGP 9.3.1) wajib memakai **OpenJDK 21** dan menjaga rule `-keep` di `android/app/proguard-rules.pro` untuk `ComponentRegistrar` ML Kit (`<init>()` & `getComponents()`). Jangan anggap build debug lulus = build rilis aman; selalu verifikasi DEX dan uji scan di APK rilis sebelum tagging.
- **Widget Test FakeAsync I/O:** Di dalam `testWidgets`, bungkus operasi `dart:io` (`Directory.createTemp`, `File` I/O) dan `RepaintBoundary.toImage` dengan `tester.runAsync(...)`, serta hindari `pumpAndSettle()` saat spinner tak terbatas sedang aktif.
