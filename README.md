# Better TC

A Swofty data mod for F1 25 that makes **full traction control** smoother and faster
instead of cutting and re-applying throttle in a cycle.

- **Goal**: a faster lap under full TC than stock full TC, without spinning out of a
  corner and without the revs rising and falling under full throttle.
- **What it touches**: three values in the `BrakeECU` ATC group of the player car's
  handling file, dry only, player car only.
- **What it covers**: F1 25's own F1 cars (2025 and 2026 packages, all teams, My Team,
  base cars, special-event liveries) and the installed SWOFTY season packs (2012,
  2016, 2018–2021 in this build).

## Install

1. Download the zip of the latest release.
2. Swofty Launcher → **Addons** → install the zip, then turn **Better TC** on in your
   profile.
3. Play. The tuning is written into the handling files at build, so it applies from the
   next session load.

From a terminal:

```
swofty addons install dist/sceatcher3.better-tc-0.4.0.zip
swofty addons enable sceatcher3.better-tc
```

## The tuning (v0.4.0)

The game's TC controller cuts the throttle by `1 - (1 - f) × k`: a per-wheel factor `f`
falls by `ATCActivationRate` while the rear slips over the limit and rises by
`ATCDeActivationRate` while it does not, and `k = ATCStrengthThrottleFactorSpline(TC level)`.
Stock drops `f` from 1 to 0 in a single step and lets it creep back over ~30 steps, which
is the rev cycling you hear at full throttle.

| Value | Stock | Better TC |
|---|---|---|
| `ATCActivationRate` | 1.0 | 0.3 |
| `ATCDeActivationRate` | 0.033 | 0.08 |
| `ATCStrengthThrottleFactorSpline` at TC level 1.0 | 0.82 | 0.78 |

The slip limit (`ATCStrengthPeakSlipFactorSpline`) and `F1Assists` stay at stock, so the
car holds the same peak slip as stock; the gain is smoother modulation. TC level 0.5
(Medium) is untouched, and the game reads these ATC curves only for a non-AI car.

## Repo layout

| Path | What it is |
|---|---|
| `mods/better-tc/` | The mod: `swofty.json`, `registry/handling.json`, `README.md` |
| `tools/gen-handling.ps1` | Generates `registry/handling.json` from the game and installed season packs |
| `dist/` | Packaged zips (generated, not tracked) |
| `GLOSSARY.md` | Domain vocabulary: Full TC, Better Performance, Player Car, Acceptance Threshold… |
| `ITERATIONS.md` | Every delivered tuning: what changed, why, build check, test result |
| `docs/adr/0001-tune-player-assist-section-only.md` | Why the mod is a data mod and which sections it may touch |
| `docs/agents/` | Issue tracker / domain doc conventions for the agent skills |
| `AGENTS.md` | Agent entry point |

Not tracked (see `.gitignore`): `_work/` (extracted game files, toolchain), `_research/`
(SwoftyLauncher clone used as reference), `swofty-test/` (session logs).

## Regenerate the mod data

```
powershell -File tools/gen-handling.ps1
```

It reads F1 25 from `C:\Program Files (x86)\Steam\steamapps\common\F1 25`, scans the
installed `swofty.swofty-seasons-*` addons in `%LOCALAPPDATA%\Swofty\addons`, and writes
`mods/better-tc/registry/handling.json`. Install a new season pack → re-run → reinstall.

Note: the launcher logs 12 warnings of the form `Better TC: its registry data names
cars/teams/…, which isn't a file or folder inside the addon` while a season pack of the
2016–2021 shape is installed. The records point at those season addons' own handling
archives, they do apply, and the warning is a static path scan of the mod's own folder.

## Testing

Benchmark Run: dry, Time Trial, 2025 Ferrari or McLaren, Monza or Bahrain, 5 laps each —
stock Full, Better TC Full, stock Medium. Pass mark: ≥ 0.3 s faster than stock Full, not
slower than stock Medium, no rev cycling, no spin. See `mods/better-tc/README.md` and
`ITERATIONS.md`.

## License

MIT
