# Iterations

Every tuning delivered for testing, what changed, and what the test showed. The
glossary (`GLOSSARY.md`) holds the vocabulary; ADR-0001 holds the delivery decision.

## v0.1.0 — first pass, `F1Assists` only

**Delivered**: `mods/better-tc/` (installed as `sceatcher3.better-tc`), zip in
`dist/sceatcher3.better-tc-0.1.0.zip`.

**Surface**: `F1Assists` only — dry splines, nothing else.

| Spline | Stock | v0.1.0 |
|---|---|---|
| `ThrottleVSRearPeakSlipRatioProportionSpline` | 3 vertices, y = 1.0 flat | 5 vertices: 1.0 at ≤35% throttle → 1.04 at 60% → 1.08 at 85% → 1.10 at 100% |
| `ThrottleVSRearPeakSlipAngleProportionSpline` | 3 vertices, y = 1.0 flat | 5 vertices: 1.0 at ≤35% throttle → 1.03 at 60% → 1.05 at 85% → 1.07 at 100% |

Why: both are the allowed rear slip under throttle, as a proportion of the rear's peak
slip. Raising them lets the rear slip further before TC cuts in, so Full TC fights the
throttle less out of a corner.

**Targets**: every F1 car handling archive under `2025_asset_groups/f1_2025_vehicle_package`
and `f1_2026_vehicle_package`: all teams, My Team, the per-team `fom_car_*.vtf` base-car
files and the special-event liveries. 62 handling records over 91 VTF files.
`fom_car.erp` in both packages has no VTF (`2025` is 21 KB, `2026` is a model-only
archive), so it is not a target.

**Build check** (Swofty 1.13.97, `swofty build`, clean profile):
62/62 records applied, 182 spline edits logged, no handling warnings. Build log sample:

```
handling sceatcher3.better-tc/2025_ferrari -> ferrari.vtf: 2 change(s)
handling ferrari.vtf: F1Assists/ThrottleVSRearPeakSlipRatioProportionSpline: 3 -> 5 vertices
handling ferrari.vtf: F1Assists/ThrottleVSRearPeakSlipAngleProportionSpline: 3 -> 5 vertices
```

**Test**: Benchmark Run per `GLOSSARY.md` — dry, Time Trial, 2025 Ferrari or McLaren,
Monza or Bahrain, 5 laps each: stock Full, Better TC Full, stock Medium.

**Result**: feels like it has some effect, but the revs still rise and fall clearly when
flooring the throttle out of a corner. The oscillation is the TC controller's cut-and-
release cycle: in stock `BrakeECU`, `ATCActivationRate` 1.0 drops the per-wheel factor to
zero in one step (throttle to 18%) and `ATCDeActivationRate` 0.033 takes ~30 steps to let
it back up, so it slams and creeps forever. `F1Assists` alone cannot break that loop.

## v0.2.0 — the fallback: `BrakeECU` ATC group added

**Delivered**: `mods/better-tc/` (installed as `sceatcher3.better-tc` 0.2.0), zip in
`dist/sceatcher3.better-tc-0.2.0.zip`. Generator: `tools/gen-handling.ps1`.

**Trigger**: the Q10 fallback rule — `F1Assists` was pushed and still left the rev
cycling. `BrakeECU` ATC/ASC is now in the surface.

**What changed on top of v0.1.0** (dry, player car only):

| Value | Stock | v0.2.0 |
|---|---|---|
| `ATCActivationRate` | 1.0 | 0.2 |
| `ATCDeActivationRate` | 0.033 | 0.1 |
| `ATCStrengthThrottleFactorSpline` at TC level 1.0 | 0.82 | 0.62 |
| `ATCStrengthPeakSlipFactorSpline` at TC level 1.0 | 1.0 | 1.08 |

The two ATC splines are indexed by TC level, so their `x = 0.5` vertex is untouched and
stock Medium is unchanged. Per `re/db/subsystems/car.md` (2026-11-18 engine-re note),
non-AI cars evaluate these ATC splines at the TC level and AI cars use their own solver
values, so the ATC curves only shape the player car — the Q5/AI cost accepted in ADR-0001
does not actually materialise for this surface.

**Build check** (Swofty 1.13.97, `swofty build`, clean profile): 62/62 records applied,
6 changes per VTF (2 `F1Assists` splines + 2 `BrakeECU` scalars + 2 `BrakeECU` splines),
no handling warnings:

```
handling sceatcher3.better-tc/2025_ferrari -> ferrari.vtf: 6 change(s)
handling ferrari.vtf: BrakeECU/ATCActivationRate: 1 -> 0.2
handling ferrari.vtf: BrakeECU/ATCDeActivationRate: 0.033 -> 0.1
handling ferrari.vtf: BrakeECU/ATCStrengthThrottleFactorSpline: 3 -> 3 vertices
handling ferrari.vtf: BrakeECU/ATCStrengthPeakSlipFactorSpline: 3 -> 3 vertices
```

**Result**: revs no longer cycle — the flat cut is gone — but full throttle out of a
corner spins the car: the assist no longer protects. v0.2.0 had pulled two slip levers at
once: `ATCStrengthPeakSlipFactorSpline` at TC level 1 (1.0 -> 1.08) and the two
`F1Assists` splines (-> 1.10 / 1.07), about 1.19x the stock allowed slip, plus a weaker
cut (0.62) and the slower engage (0.2). The rear stepped over the peak slip.

## v0.3.0 — protection back, anti-cycling kept

**Delivered**: `mods/better-tc/` (installed as `sceatcher3.better-tc` 0.3.0), zip in
`dist/sceatcher3.better-tc-0.3.0.zip`. Generator: `tools/gen-handling.ps1`.

**What changed on top of v0.2.0**:

| Value | Stock | v0.2.0 | v0.3.0 |
|---|---|---|---|
| `ATCActivationRate` | 1.0 | 0.2 | **0.3** |
| `ATCDeActivationRate` | 0.033 | 0.1 | **0.08** |
| `ATCStrengthThrottleFactorSpline` at TC level 1.0 | 0.82 | 0.62 | **0.78** |
| `ATCStrengthPeakSlipFactorSpline` at TC level 1.0 | 1.0 | 1.08 | **stock 1.0 (patch removed)** |
| `F1Assists` rear-slip splines | 1.0 | 1.10 / 1.07 | **stock (patch removed)** |

Reasoning: the anti-cycling result came from the rate pair (progressive engage, quicker
release), not from loosening the slip limit, and the spin came from the loosened limit.
So the limit goes back to stock and only the shape of the cut stays tuned. With the limit
back at stock the equilibrium slip is the stock one (at peak grip), while the throttle
spends less time far below it than the stock bang-bang loop does.

**Build check** (Swofty 1.13.97, `swofty build`, clean profile): 62/62 records applied,
3 changes per VTF, no handling warnings:

```
handling sceatcher3.better-tc/2025_ferrari -> ferrari.vtf: 3 change(s)
handling ferrari.vtf: BrakeECU/ATCActivationRate: 1 -> 0.3
handling ferrari.vtf: BrakeECU/ATCDeActivationRate: 0.033 -> 0.08
handling ferrari.vtf: BrakeECU/ATCStrengthThrottleFactorSpline: 3 -> 3 vertices
```

**Result**: feels right — no rev cycling, no spin — but the change only reaches the game's
own F1 25 / 2026 cars. In the SWOFTY season packs (2012, 2016, 2018–2021) TC is still
stock, because those cars use the season addons' own handling archives, not the game's.

## v0.4.0 — season packs covered

**Delivered**: `mods/better-tc/` (installed as `sceatcher3.better-tc` 0.4.0), zip in
`dist/sceatcher3.better-tc-0.4.0.zip`. Generator: `tools/gen-handling.ps1` now takes the
season addons from the Swofty addons folder (`-AddonsDir`, default
`%LOCALAPPDATA%\Swofty\addons`).

**Tuning**: unchanged from v0.3.0. This release is scope only.

**New targets**:

| Seasons | Shape | Records |
|---|---|---|
| SWOFTY 2012 | ships its own `vehicle.handling` records (`registry/content.json`) | 13 layer records on those ids, no vtf path |
| SWOFTY 2016, 2018, 2019, 2020, 2021 | no handling records; ships `cars/teams/<team>/wep/<team>.erp` and `cars/teams/common.erp` | 56 records keyed `<season id>/bettertc_<name>` with `vtf.erp` pointing inside that addon |

Layer records merge into the season's own record, so SWOFTY 2012 keeps its V8 engine
values and gains only the three ATC changes (build log: 17 -> 20 changes on
`v8_ferrari`). Those layers need Better TC after the season in the profile order, which is
where installing it puts it.

**Build check** (`swofty build`, profile `sceatcher3`, all 6 seasons on): 160 ATC edits
logged = 91 stock VTF + 56 season VTF (2016–2021) + 13 season VTF (2012). Seasons 2012's
`v8_ferrari -> ferrari.vtf: 20 change(s)`, 2016's `bettertc_ferrari -> ferrari.vtf:
3 change(s)`.

**Cost**: 12 expected build warnings (`Better TC: its registry data names
cars/teams/..., which isn't a file or folder inside the addon; the game reports it
missing`) — one per unique season path, from the launcher's static path scan. The records
themselves apply; documented in the README. There is no way to name another addon's file
without that scan complaining, so it is accepted.

**Result**: pending tester feedback.
