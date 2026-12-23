#!/bin/bash
# Project-level OpenCode workflows: agents, commands and skills are discoverable and wired to
# the audit script, and the static efficiency audit passes.
cd "$(dirname "$0")/.."
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT
fail=0
check() { if [ "$2" = "$3" ]; then echo "ok  - $1"; else echo "FAIL- $1: got [$2] want [$3]"; fail=1; fi; }
ok() { echo "ok  - $1"; }
bad() { echo "FAIL- $1"; fail=1; }

frontmatter() { # <file>: print lines between first two --- markers
    awk 'NR == 1 && $0 != "---" { exit 1 } NR > 1 && $0 == "---" { exit 0 } NR > 1 { print }' "$1"
}
body() { # <file>: lines after second ---
    awk 'NR > 1 && $0 == "---" { on = 1; next } on { print }' "$1"
}

agents=()
for f in .opencode/agents/*.md; do
    [ -f "$f" ] || continue
    agents+=("$(basename "$f" .md)")
    fm=$(frontmatter "$f")
    if printf '%s\n' "$fm" | grep -q '^description: .\+' && printf '%s\n' "$fm" | grep -q '^mode: \(primary\|subagent\|all\)$' \
        && [ -n "$(body "$f" | sed '/^[[:space:]]*$/d')" ]; then
        ok "agent $(basename "$f"): frontmatter and prompt"
    else
        bad "agent $(basename "$f"): invalid frontmatter/body"
    fi
done

for f in .opencode/commands/*.md; do
    [ -f "$f" ] || continue
    fm=$(frontmatter "$f")
    cmdfile=$(basename "$f" .md)
    target=$(printf '%s\n' "$fm" | sed -n 's/^agent: *//p' | head -n 1)
    if printf '%s\n' "$fm" | grep -q '^description: .\+' && [ -n "$target" ] \
        && printf '%s\n' "${agents[@]}" | grep -qx "$target" \
        && [ -n "$(body "$f" | sed '/^[[:space:]]*$/d')" ]; then
        ok "command /$cmdfile -> $target"
    else
        bad "command /$cmdfile: invalid frontmatter/agent/body"
    fi
done

skills=0
for f in .opencode/skills/*/SKILL.md; do
    [ -f "$f" ] || continue
    skills=$((skills + 1))
    fm=$(frontmatter "$f")
    id=${f#.opencode/skills/}; id=${id%/SKILL.md}
    if printf '%s\n' "$fm" | grep -q '^name: .\+' && printf '%s\n' "$fm" | grep -q '^description: .\+' \
        && printf '%s\n' "$fm" | grep -q "^name: .*[A-Za-z0-9]" && [ -n "$(body "$f" | sed '/^[[:space:]]*$/d')" ]; then
        ok "skill $id: frontmatter and instructions"
    else
        bad "skill $id: invalid frontmatter/body"
    fi
done
check "skill count" "$skills" "3"

if [ -x tools/efficiency-audit.sh ] && [ -x tests/run.sh ] && [ -s AGENTS.md ]; then
    ok "audit tool, test runner and AGENTS.md are present and executable"
else
    bad "missing executable audit tool/test runner or missing AGENTS.md"
fi

if out=$(tools/efficiency-audit.sh 2>&1); then
    ok "static efficiency audit ($(printf '%s\n' "$out" | grep -c '^ok'))"
else
    bad "static efficiency audit failed"
    printf '%s\n' "$out" | tail -n 20
fi
exit $fail
