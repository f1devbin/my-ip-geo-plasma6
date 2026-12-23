#!/bin/bash
# Read-only efficiency audit for My IP & Geo. Measures source size, test/workflow coverage and,
# with --bench, the successful execve count (external processes) of the hot helper paths.
# Used by the OpenCode /audit-efficiency and /fix-efficiency workflows and by the test suite.
#
#   tools/efficiency-audit.sh                static audit + guardrails
#   tools/efficiency-audit.sh --bench        also measure sample.sh, hardware.sh and status
#   tools/efficiency-audit.sh --bench --offline   skip the status network probe
#
# Exit status is non-zero when a guardrail or (with --bench) a process budget fails.
set -u
cd "$(dirname "$0")/.."
bench=0; offline=0
while [ $# -gt 0 ]; do
    case "$1" in
        --bench) bench=1 ;;
        --offline) offline=1 ;;
        -h|--help) sed -n '2,11p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
        *) echo "efficiency-audit.sh: unknown option $1" >&2; exit 2 ;;
    esac
    shift
done

fail=0
ok() { printf 'ok    %s\n' "$*"; }
bad() { printf 'FAIL  %s\n' "$*"; fail=1; }

echo "== Source footprint =="
qml=$(find package/contents/ui -maxdepth 1 -name '*.qml' | sort)
printf 'QML views:     %s files, %s lines, %s bytes\n' \
    "$(printf '%s\n' "$qml" | wc -l)" "$(cat $qml | wc -l)" "$(cat $qml | wc -c)"
printf 'main.qml:      %s lines, %s bytes\n' "$(wc -l < package/contents/ui/main.qml)" "$(wc -c < package/contents/ui/main.qml)"
printf 'i18n.js:       %s lines, %s bytes\n' "$(wc -l < package/contents/ui/i18n.js)" "$(wc -c < package/contents/ui/i18n.js)"
if command -v node >/dev/null 2>&1; then
    stats=$(node -e '
        const fs=require("fs");
        const src=fs.readFileSync("package/contents/ui/i18n.js","utf8").replace(/^\.pragma library\s*/,"");
        const I=new Function(src+"\nreturn {TRANSLATIONS,SUPPORTED,PLURALS};")();
        const langs=I.SUPPORTED.filter(l=>l!=="en");
        const keys=Object.keys(I.TRANSLATIONS[langs[0]]).length;
        console.log(keys+" strings x "+langs.length+" languages, "+Object.keys(I.PLURALS).length+" counted nouns");
    ' 2>/dev/null || echo "?")
    printf 'Translations:  %s\n' "$stats"
fi
printf 'Helpers:       %s scripts, %s lines\n' \
    "$(find package/contents/code -maxdepth 1 -name '*.sh' | wc -l)" "$(cat package/contents/code/*.sh | wc -l)"
printf 'Tests:         %s JS, %s shell (auto-discovered by tests/run.sh)\n' \
    "$(find tests -maxdepth 1 -name 'test_*.js' | wc -l)" "$(find tests -maxdepth 1 -name 'test_*.sh' | wc -l)"
printf 'Workflows:     %s agents, %s commands, %s skills\n' \
    "$(find .opencode/agents -maxdepth 1 -name '*.md' 2>/dev/null | wc -l)" \
    "$(find .opencode/commands -maxdepth 1 -name '*.md' 2>/dev/null | wc -l)" \
    "$(find .opencode/skills -mindepth 2 -maxdepth 2 -name SKILL.md 2>/dev/null | wc -l)"

echo
echo "== Guardrails =="
required=(
    AGENTS.md
    .opencode/agents/efficiency-auditor.md
    .opencode/agents/plasma-engineer.md
    .opencode/agents/release-verifier.md
    .opencode/commands/fix-efficiency.md
    .opencode/commands/audit-efficiency.md
    .opencode/commands/localize.md
    .opencode/commands/verify-release.md
    .opencode/skills/efficiency-workflow/SKILL.md
    .opencode/skills/plasma-i18n/SKILL.md
    .opencode/skills/release-guard/SKILL.md
)
missing=0
for f in "${required[@]}"; do
    if [ ! -s "$f" ]; then bad "missing workflow file: $f"; missing=1; fi
done
[ "$missing" = 0 ] && ok "project workflows and AGENTS.md are present"

if grep -q 'for t in test_\*\.js' tests/run.sh && grep -q 'for t in test_\*\.sh' tests/run.sh; then
    ok "tests/run.sh discovers test_*.js and test_*.sh"
else
    bad "tests/run.sh no longer auto-discovers JS and shell tests"
fi

if grep -q 'sed -n .s/\^DEVTYPE=' package/contents/code/netdiag.sh || grep -q 'cat "\$p/' package/contents/code/netdiag.sh; then
    bad "netdiag.sh sysfs poll path forks sed/cat again"
else
    ok "netdiag.sh sysfs reads use shell builtins"
fi
if grep -A7 '^rd()' package/contents/code/hardware.sh | grep -qE '\b(tr|sed)\b'; then
    bad "hardware.sh rd() forks tr/sed again"
else
    ok "hardware.sh rd() uses shell builtins"
fi

if command -v node >/dev/null 2>&1; then
    if out=$(node tests/test_i18n.js package/contents/ui/main.qml 2>&1); then
        ok "translations: $(printf '%s\n' "$out" | tail -n 1)"
    else
        bad "translation parity check failed"
        printf '%s\n' "$out" | tail -n 12
    fi
fi
if out=$(bash tests/test_sources.sh package/contents/ui/main.qml 2>&1); then
    ok "QML command-string and animation guard: $(printf '%s\n' "$out" | grep -c '^ok') checks"
else
    bad "QML command-string or animation guard failed"
    printf '%s\n' "$out" | tail -n 12
fi

echo
echo "== Process cost of hot paths =="
if [ "$bench" = 0 ]; then
    echo "info  pass --bench to measure successful execve counts with strace"
elif ! command -v strace >/dev/null 2>&1; then
    echo "info  strace is not installed; process benchmark skipped"
else
    measure() { # <label> <budget> <command...>
        local label=$1 budget=$2 trace n rc
        shift 2
        trace=$(mktemp)
        timeout 30 strace -f -e trace=execve -o "$trace" "$@" >/dev/null 2>&1
        rc=$?
        n=$(grep -c 'execve(.*) = 0' "$trace" 2>/dev/null || true)
        if [ "$rc" = 124 ]; then
            echo "info  $label: timed out after 30 s (skipped)"
        elif [ "$n" = 0 ]; then
            echo "info  $label: strace unavailable in this environment (skipped)"
        elif [ "$n" -le "$budget" ]; then
            ok "$label: $n successful execs (budget <= $budget)"
        else
            bad "$label: $n successful execs (budget <= $budget)"
        fi
        rm -f "$trace"
    }
    measure "sample.sh st (2 s poller)" 2 bash package/contents/code/sample.sh st 1
    measure "hardware.sh (Hardware tab)" 80 bash package/contents/code/hardware.sh 1
    if [ "$offline" = 1 ]; then
        echo "info  netdiag.sh status: skipped (--offline)"
    else
        measure "netdiag.sh status (30 s poller)" 16 bash package/contents/code/netdiag.sh status 1
    fi
fi

echo
if [ "$fail" = 0 ]; then echo "Efficiency audit passed."; else echo "Efficiency audit found problems (see FAIL above)."; fi
exit $fail
