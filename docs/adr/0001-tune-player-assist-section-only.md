# ADR-0001: Tune the player assist section, not the whole handling file

## Status

Accepted

## Context

The goal is a faster lap under full traction control, for the player's car only.

Two facts from the Swofty documentation decide the route:

- AI cars and the player's car are built from the same handling file, so a data-mod `vehicle.handling` record cannot reach only the player.
- The only player-scoped mechanism is `car.profile` / `cars::live` with `player_only: true`, and its supported live fields do not include the traction control curves. It cannot change TC today.

TC itself lives in two sections of the handling file: `F1Assists` (the player's assist input shaping) and `BrakeECU` (the ATC/ASC parameters, keyed partly per player and partly per AI). Only `F1Assists` is inherently player-only.

## Decision

The mod ships as a **data mod** and tunes `F1Assists` first. `BrakeECU` ATC/ASC is opened only if `F1Assists` cannot reach the Acceptance Threshold, and then the AI-side impact is measured and reported.

A native addon is not built, because the live fields it would need do not exist yet.

## Consequences

- The mod is player-only by construction on day one, with no native code and no game-hook risk.
- If `F1Assists` alone is not enough, the `BrakeECU` path makes the change file-level and therefore visible to AI cars; that cost was accepted in advance and must be reported, not hidden.
- If a future core adds live TC fields, the player-only constraint could be kept while widening the tuning surface; this ADR would then be reopened.

## Update — the fallback was taken, and the AI cost did not materialise

`F1Assists` alone gave a small effect but left the rev cycling at full throttle
(`ITERATIONS.md`, v0.1.0 result), so from v0.2.0 the mod tunes the `BrakeECU` ATC group.
What the docs did not say, and the reverse-engineering notes do
(`re/db/subsystems/car.md`, 2026-11-18 engine-re entry; `re/bindings/car/Car_Powertrain_Step.json`):

- the game evaluates the ATC splines with the TC level only for a **non-AI** car; AI cars
  use their own solver values, so per-car ATC curves shape the player car only;
- the ATC splines' x axis is the TC level (0/0.5/1), so editing the `x = 1.0` vertex leaves
  Medium untouched.

So the fallback stayed inside the player-only intent of this ADR. v0.2.0 also loosened the
slip limit and the `F1Assists` splines, which let the car spin; v0.3.0 put both back to
stock and kept only the three ATC values. From v0.4.0 the same values also reach the
installed SWOFTY season packs, because their cars use the season addons' own handling
archives rather than the game's (this part is file-level, not player-only, but the ATC
curves are still read for the player car only).
