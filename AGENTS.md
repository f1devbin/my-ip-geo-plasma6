# Project instructions: My IP & Geo (KDE Plasma 6 widget)

## Working agreement

- Reply to the user in Russian.
- Inspect `git status` and the existing diff before editing. The working tree often contains the user's
  uncommitted release work; never discard or overwrite it.
- Do not rewrite git history. Do not commit, tag, push, create a GitHub release or update the KDE Store
  unless the user explicitly asks for it in the current conversation.
- Keep changes small and evidence-based. Preserve helper-script output formats because `main.qml`
  parses them and the tests use fixtures for those formats.

## Layout

- `package/contents/ui/main.qml`: widget state, parsers, timers, `Plasma5Support.DataSource` commands,
  header/main view. Tool tabs are separate files next to it (`*Tab.qml`, `DiagnosticsTab.qml`,
  `SettingsPanel.qml`).
- `package/contents/ui/i18n.js`: all UI translations (English keys, 7 translated languages:
  `de`, `fr`, `es`, `it`, `pt`, `zh`, `ru`; English is the fallback).
- `package/contents/code/*.sh`: no-root helper scripts. `sample.sh` is the 2 s poller; `netdiag.sh`
  serves the 30 s status poll, DNS map and Diagnostics; `hardware.sh` reads the Hardware tab.
- `tests/`: unit tests. `tests/run.sh` auto-discovers every `test_*.js` and `test_*.sh`; shell tests
  must keep their optional first argument defaulting to the shipped script (see existing tests) so
  `tests/run.sh` can run them without arguments.
- `.opencode/`: project workflows. Slash commands are in `.opencode/commands/`, specialist agents in
  `.opencode/agents/`, reusable procedures in `.opencode/skills/`.
- `tools/efficiency-audit.sh`: static audit + optional process benchmark (`--bench`).

## Commands

```bash
tests/run.sh                              # all unit tests (needs Node.js)
./build.sh                                # checks version/syntax, builds dist/*.zip and *.plasmoid
tests/runtime-check.sh 60                 # real widget in plasmoidviewer; longer weekly in CI
tools/efficiency-audit.sh                 # read-only static efficiency audit
tools/efficiency-audit.sh --bench         # + execve counts for sample.sh, hardware.sh, status
tools/efficiency-audit.sh --bench --offline  # skip the network status probe
node tests/test_i18n.js package/contents/ui/main.qml
```

## Non-negotiable guardrails

1. **Translations.** Every visible string must be translated in all 7 languages in
   `package/contents/ui/i18n.js` (English is the source/fallback, not a separate dictionary). Keep
   `%1`/`%2` placeholders. Counted nouns used with `root.tn("noun", n)` need all 8 forms in
   `PLURALS`. `tests/test_i18n.js` enforces key parity, placeholders and plural rules.
2. **Plasma DataSource leak guard.** Command strings passed to `connectSource()` may vary only through
   the rotating `root.runTag()` (8 tags). Never add `Date.now()`, a growing counter or another
   ever-new suffix to a command string; Plasma keeps every distinct command forever.
3. **Animation guard.** Never add `Behavior` animations on geometry/colour of polled values, and tie
   every `loops: Animation.Infinite` to `running:` visibility. `tests/test_sources.sh` checks this.
4. **Hot-path efficiency.** Pollers and sysfs reads should use shell builtins: no `sed`/`cat`/`tr`
   per interface or sysfs file. Current successful-exec budgets are enforced by
   `tests/test_efficiency.sh` (status poll <= 12, sample <= 2) and `tools/efficiency-audit.sh --bench`
   (status <= 16, hardware <= 80, sample <= 2). Do not loosen a budget to hide a regression; fix the
   extra process or justify it with measurements.
5. **Version consistency.** The version must match in `package/metadata.json`, the footer label in
   `main.qml`, `**Version X**` in `README.md` and the first `## vX` in `CHANGELOG.md`. `build.sh`
   checks this. Do not bump the version or publish without an explicit request.
6. **Release boundary.** Pushing a `v*` tag triggers `.github/workflows/build.yml` (tests, build,
   GitHub release). Updating the KDE Store is a separate manual browser step. Never publish on your
   own initiative.

## Proactive workflows

- `/audit-efficiency [focus]` -> read-only `efficiency-auditor`: runs the audit, ranks hotspots.
- `/fix-efficiency [focus]` -> `plasma-engineer`: measures, fixes the highest-value safe issue, adds
  a regression test, runs tests/build/runtime checks as appropriate.
- `/localize <task/string>` -> `plasma-engineer` with the `plasma-i18n` skill: updates all 7
  translations and validates parity.
- `/verify-release [version]` -> read-only `release-verifier` with the `release-guard` skill: runs
  tests/build/audit and checks release readiness without publishing.

Load the matching skill for detailed procedures before making changes.
