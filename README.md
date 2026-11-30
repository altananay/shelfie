# ANEW Starter (v1.24.1)

The AI-Native Engineering Workflow: every piece of work starts as a spec, a human approves the plan,
a separate reviewer verifies, and "done" means `scripts/check` green with evidence.

## Start a new project with this template

1. GitHub: **Use this template** → create the repo → clone it (no history from this starter).
   Or: `git clone <this> my-project && cd my-project && rm -rf .git && git init`.
2. `./scripts/init <tool>` — `claude-code` | `github-copilot` | `cursor` | `codex` | `generic`
   (with `generic`, AGENTS.md is the whole interface; works for the DSH or IDE agents).
3. `/bootstrap` — the interview: language (chat + docs), product/domain, stack & versions,
   architecture/module boundaries, conventions, testing expectations, security, git rules,
   trivial-change policy, mode (lite/strict). It generates `docs/*.md`, `scripts/check.conf`,
   the AGENTS.md lines, and names the first spec (a walking skeleton).
4. `./scripts/doctor` + `./scripts/check` + `./scripts/residue` until the gate is green.
5. `Next: /new-feature "<walking skeleton>"`.

## What's inside

- `workflows/` — the process: bootstrap, feature-development, segments, bug-fix, change-request,
  refactor, incident. Each step points at its prompt; no text is copied.
- `prompts/` — spec/plan/build/review/verify/adr/clarify + `recovery/` ramps (never improvise).
- `adapters/` — one directory per AI tool, installed by `./scripts/init`.
- `scripts/` — `check` (the single contract), `doctor` (workspace health), `init`, `residue`
  (resource hygiene), `selftest`, `check.conf.example`.
- `specs/` — `TEMPLATE.md`, `TEMPLATE-mini.md`, `backlog.md`, the `active/`, `done/`, `plans/`
  scaffolding.
- `docs/` — the templates the bootstrap fills (architecture, domain, conventions, testing,
  security, git), the decisions/roles, and `commands.md` (every command, every gate).
- `AGENTS.md` — the signpost (≤ 40 lines). `docs/decisions/anew/` — the starter's own decisions.

## The gates

- **lite** — Spec → [spec approval] → Plan → [plan approval] → Build → Independent Review →
  Verify → [triage] → [ship]. `/new-feature` chains the segments and asks at each gate.
- **strict** — Intent → Clarify → Spec → [gate] → Plan → [gate] → Build → Independent Review →
  [triage] → Verify → [ship]. One segment per role/session (`/analyze`, `/plan`, …).

## Version

`.anew-version` — v1.24.1. Keep it in sync with the ANEW base; `./scripts/doctor` checks it.
