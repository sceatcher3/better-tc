# Glossary

The domain language of Better TC. Terms here are settled decisions; use them as written.

## Full TC

The **Full** setting of the game's traction control assist (as opposed to Medium or Off). The subject of this project: what the car does when full traction control is on.

## Better Performance

A lap-time gain under Full TC, with driver feel held as a constraint rather than a goal:

- **Primary**: faster lap time — the assist costs less torque at corner exit and intervenes later.
- **Constraint**: intervention stays smooth and predictable (no abrupt throttle cut).
- **Not a goal**: extra safety, or changing how a car behaves without Full TC.

## Player Car

The car driven by the human player. AI cars, including the ones the player's car can be handed to, are **not** in scope.

## Editable Surface

The set of TC fields the mod is allowed to change, and nothing else:

- `F1Assists`: `ThrottleVSRearPeakSlipRatioProportionSpline`, `ThrottleVSRearPeakSlipAngleProportionSpline`, `ReducedLockGivenBackVSRearSlipAngleSpline`, and their Wet variants.
- `BrakeECU` ATC/ASC group — **only** once the Fallback Rule is triggered.

Engine, aero, tyres and differential are never touched: a gain must come from TC, not from a faster car.

## Fallback Rule

`F1Assists` is the first and preferred tuning surface. `BrakeECU` ATC/ASC is opened only after `F1Assists` has been exhausted and still misses the Acceptance Threshold; when it is opened, the AI-side impact must be measured and reported.

## Acceptance Threshold

A change passes when, under the Benchmark Configuration:

- the tuned Full TC best lap is **at least 0.3 s faster** than stock Full TC, and
- it is **not slower** than stock Medium TC, and
- the count of sudden throttle-cut events **does not go up**.

A tuning that misses the threshold is a failed tuning.

## Benchmark Run

The smallest fixed comparison: dry, Time Trial, one 2025 mid-field car (Ferrari or McLaren), a low-speed-corner-heavy track (Monza or Bahrain), five laps each on Full TC and Medium TC, recording best lap and telemetry.

## Benchmark Configuration

The fixed set of conditions a Benchmark Run is held under. It does not change between iterations, so every change is measured against the same baseline.

## Tuning

One complete set of values for the Editable Surface, delivered as a single fixed calibration. Multiple presets, in-game options and selectable strengths come only after the Acceptance Threshold is met.
