# Testing

## Layers
| Layer | Tool | What it proves |
|---|---|---|
| unit | <fill> | |
| integration | <fill> | |
| component | <fill> | |
| e2e | <fill> | |

## Two speeds, one contract
`scripts/check --fast` is the inner loop; the full run is the contract. Tag quick steps `[fast]` in
`scripts/check.conf`; split suites by selector, never by a list.

## Resource hygiene
No step may leave a process or data behind for the next run: no build daemon, no server unless the
step stops it in the same step, no shared database across steps. Prove it with `scripts/residue`.

## Determinism
Tests run with motion off and a fixed clock/locale/seed where the stack allows. The e2e budget is
named here when the project has e2e.

## The e2e budget
<fill: the journeys, the budget, the tool, who owns the app-under-test lifecycle.>
