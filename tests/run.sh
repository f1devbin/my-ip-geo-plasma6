#!/bin/bash
# Unit tests against the shipped package (needs Node.js). Each test extracts the functions it
# checks from package/contents/ui/main.qml, so the tested code is exactly the code that ships.
# Every test_*.js and test_*.sh is picked up automatically: a new test cannot be forgotten here.
cd "$(dirname "$0")"
qml=../package/contents/ui/main.qml
fail=0
for t in test_*.js; do
    if out=$(node "$t" "$qml" 2>&1); then
        printf 'ok    %-22s %s\n' "$t" "$(printf '%s\n' "$out" | tail -n 1)"
    else
        printf 'FAIL  %s\n' "$t"; printf '%s\n' "$out" | tail -n 25; fail=1
    fi
done
for t in test_*.sh; do
    if out=$(bash "$t" 2>&1); then
        printf 'ok    %-22s %s passed\n' "$t" "$(printf '%s\n' "$out" | grep -c '^ok')"
    else
        printf 'FAIL  %s\n' "$t"; printf '%s\n' "$out" | tail -n 25; fail=1
    fi
done
exit $fail
