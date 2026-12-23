---
name: Efficiency workflow
description: Measure and fix process, polling and maintenance inefficiencies in My IP & Geo without breaking Plasma or helper output contracts.
---

# Efficiency workflow

Use this when auditing or fixing performance/process cost in the widget.

## Baseline and budgets

Measured on the development machine (successful `execve` per run, strace):

| Path | Before | Now | Budget |
| --- | ---: | ---: | ---: |
| `sample.sh st` (2 s poller) | 1 | 1 | <= 2 |
| `netdiag.sh status` (30 s poller) | 26 | 10 | <= 16 (test <= 12) |
| `hardware.sh` (Hardware tab) | 87 | 53 | <= 80 |

`tools/efficiency-audit.sh --bench` prints these metrics and checks the budgets. `--offline` skips
the status network probe. `tests/test_efficiency.sh` checks the status poll with a fake sysfs/network
fixture and the static guards. `tests/test_sample.sh` checks that the sample path starts no child
process for system/traffic/drives.

## Procedure

1. Run `git status --short`; preserve all user changes.
2. Run `tools/efficiency-audit.sh --bench` (or `--offline`). Record the numbers.
3. Read `AGENTS.md` and inspect the named hotspot. Common causes in this repo:
   - `sed`/`cat`/`tr`/`awk` calls per interface or sysfs file inside `netdiag.sh` or `hardware.sh`
     (use bash `read`, parameter expansion, and `printf -v` helpers).
   - Separate poller commands or pipelines on timers (merge into one builtin helper).
   - Manual test lists in `tests/run.sh` (tests are auto-discovered now).
   - Manual translation parity drift (use the `plasma-i18n` skill).
   - `Plasma5Support.DataSource` command strings that vary by counter/time instead of `runTag()`
     (causes permanent memory/CPU growth; guarded by `tests/test_sources.sh`).
4. Choose the smallest fix with a measurable gain and low regression risk. Do not trade a hot-path
   saving for extra work on a cold path or remove diagnostics functionality.
5. Preserve helper output contracts: `main.qml` parsers and fixture tests depend on exact prefixes
   and fields. Run the relevant shell tests and add a regression test:
   - JS test: `tests/test_*.js` (receives `main.qml` path as `process.argv[2]`).
   - Shell test: `tests/test_*.sh`; default its optional first argument relative to `$0` dir, e.g.
     `S=${1:-"$(dirname "$0")/../package/contents/code/foo.sh"}`.
6. Re-measure with the same `tools/efficiency-audit.sh --bench` command.
7. Verify:
   - `tests/run.sh`
   - `./build.sh`
   - `tools/efficiency-audit.sh --bench` (or `--offline`)
   - If timers, `DataSource` commands, animations or bindings changed: `tests/runtime-check.sh 60`
     (note that process-count can be noisy from unrelated system jobs; use widget-specific evidence).
8. Update `CHANGELOG.md` under the current version if behavior or workflow changed. Do not bump the
   version or publish unless explicitly asked.

## Guardrails

- Never weaken a budget or remove a guardrail to make a check pass. If a budget must change, explain
  the measured reason and keep a test for the old regression.
- Never change `connectSource()` command strings to append `Date.now()`/sequence-like suffixes. Use
  only rotating `runTag()` values.
- No `Behavior on width/height/color/x/y` for polled values; endless animations must be gated by
  `running: ...visible...`.
- No new persistent background process without a clear UX benefit and a way to turn it off.
