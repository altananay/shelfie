# Architecture

How the system is put together. Fill at bootstrap; keep it current as the code moves.

## Style
<fill at bootstrap: e.g. modular monolith / layered / hexagonal; why; one paragraph.>

## Modules
| Module | Responsibility | Owns |
|---|---|---|
| <fill> | | |

## Boundaries
- Module dependencies: <fill: the allowed directions; the forbidden edges — the rules the build enforces.>
- <fill: how boundaries are enforced (ArchUnit, import rules, review).>

## Data
- Database: <fill: engine, schema ownership, migrations tool.>
- <fill: the data rules that matter (who may write what).>

## Decisions
Architecture decisions live in `docs/decisions/` (one ADR per decision, template there).
