# Better TC

Improve the performance of full TC (traction control) in F1 25.

## Agent skills

### Issue tracker

Local markdown files under `.scratch/<feature-slug>/` (one file per ticket). See `docs/agents/issue-tracker.md`.

### Triage labels

Default five canonical roles: `needs-triage`, `needs-info`, `ready-for-agent`, `ready-for-human`, `wontfix`. See `docs/agents/triage-labels.md`.

### Domain docs

Single-context: `GLOSSARY.md` at repo root + `docs/adr/`. See `docs/agents/domain.md`.

## Layout

- `_work/` — extracted F1 25 game files and scratch session logs
- `_research/` — reference material; `SwoftyLauncher/` is a clone of the Swofty launcher source (upstream, read-only reference)
- `swofty-test/` — test harness sessions
