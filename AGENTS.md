# AGENTS.md — Project Rules & Second Brain Navigation

## Knowledge Base Location
Project specifications and logs are symlinked in `_brain/`.
Use `_brain/00_zlip-moc.md` as the master index when locating documents.

## Session Start Protocol
At the start of a coding session, read ONLY:
1. `_brain/99_logs/handoff.md` — current state, blockers, and immediate next steps.
2. `_brain/20_specs/tasks.md` — active phase checklist.

## Source of Truth (Read On-Demand)
Consult files inside `_brain/20_specs/` only when relevant to the current task:
- `prd.md` — product scope, goals, and high-level user flows.
- `design.md` — design tokens, visual rules, and Google Stitch Project/Screen IDs.
- `tech-spec.md` — architecture, data flow, and tech stack.
- `roadmap.md` — phase boundaries and version targets.
- `decisions.md` — binding architectural/product trade-offs.

## Assets (Read On-Demand)
- `_brain/30_assets/samples/` — read ONLY when working on or testing receipt parsing.
- `_brain/30_assets/branding/` — read ONLY when implementing visual assets or UI branding.

## Strict Ignore Rules
NEVER read, scan, or index these paths unless explicitly instructed by the user:
- `_brain/10_discovery/` (raw ideas & unvalidated feedback; non-binding)
- `_brain/99_logs/archive/` (completed phase logs; historical only)

## Write & Update Rules
- **Tasks:** Check off completed items in `_brain/20_specs/tasks.md` after verification.
- **Specs:** Do NOT modify `prd.md`, `roadmap.md`, or `design.md` without explicit approval.
- **Decisions:** Append new technical trade-offs to `_brain/20_specs/decisions.md` (max 2–3 lines per entry: context, decision, rationale).
- **Handoff:** Overwrite `_brain/99_logs/handoff.md` ONLY when asked to wrap up or hand off a session.

## Engineering & Workflow Guardrails
- **Flutter 3.50 Material Import:** Always import `package:material_ui/material_ui.dart` (NEVER deprecated `package:flutter/material.dart`) in all UI files.
- **Strict Dependency Budget:** Keep runtime dependencies strictly to the 7 core packages in `tech-spec.md` plus `material_ui`; do not add unapproved packages (e.g., `intl`, `google_fonts`, `riverpod`, `bloc`, `shared_preferences`). `sqflite_common_ffi` is allowed in `dev_dependencies` only.
- **MVP Test Target:** Primary device/emulator target is **Android** (`minSdk = 24`); run `flutter analyze` and `flutter test` after every milestone.
- **Symlinked `_brain/` Access:** Prefer built-in file tools (`read_file`, `write_file`, `edit_file`) over shell commands when reading/writing inside `_brain/`.
- **Stitch Modal Sync:** When editing chrome or headers on a base Stitch screen, update all sibling bottom-sheet/modal backdrops in the same pass so they never drift out of sync.
