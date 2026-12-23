#!/bin/bash
# v6.1.63: trace.sh validation, DNS resolution fallback and normalized output
S=${1:-"$(dirname "$0")/../package/contents/code/trace.sh"}
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT
mkdir -p "$T/bin" "$T/empty" "$T/fake"
export FAKE="$T/fake"
fail=0
check() { if [ "$2" = "$3" ]; then echo "ok  - $1"; else echo "FAIL- $1: got [$2] want [$3]"; fail=1; fi; }
checkgrep() { if printf '%s\n' "$2" | grep -qE -- "$3"; then echo "ok  - $1"; else echo "FAIL- $1: [$2] does not match /$3/"; fail=1; fi; }

cat > "$T/bin/tracepath" <<'TP'
#!/bin/bash
printf 'ARGS %s\n' "$*" >> "$FAKE/log"
cat "$FAKE/out" 2>/dev/null || true
exit "${FAKE_RC:-0}"
TP
cat > "$T/bin/getent" <<'GE'
#!/bin/bash
printf 'GETENT %s\n' "$*" >> "$FAKE/log"
case "$1" in
    ahostsv4) [ -f "$FAKE/v4" ] && cat "$FAKE/v4" && exit 0; exit 2 ;;
    ahostsv6) [ -f "$FAKE/v6" ] && cat "$FAKE/v6" && exit 0; exit 2 ;;
esac
exit 2
GE
chmod +x "$T/bin/tracepath" "$T/bin/getent"
BASH=$(command -v bash)
run() { PATH="$T/bin:/usr/bin:/bin" "$BASH" "$S" "$@" 2>&1; }

check "invalid target is rejected before anything runs" "$(PATH="$T/empty" "$BASH" "$S" '1.1.1.1;id' 2>&1)" "ERROR invalid"
check "invalid IPv4 is rejected" "$(PATH="$T/empty" "$BASH" "$S" '999.1.1.1' 2>&1)" "ERROR invalid"
check "missing tracepath is reported" "$(PATH="$T/empty" "$BASH" "$S" example.com 2>&1)" "ERROR missing"

cat > "$FAKE/v4" <<'V4'
203.0.113.10    STREAM example.com
203.0.113.11    STREAM example.com
V4
cat > "$FAKE/out" <<'OUT'
 1?: [LOCALHOST]                      pmtu 1500
 1:  router.lan (192.0.2.1)             1.2ms
 2:  example.com (203.0.113.10)         12.3ms reached
OUT
: > "$FAKE/log"
out=$(run example.com 7)
checkgrep "DNS IPv4: TARGET, raw tracepath output and END" "$out" '^TARGET example\.com 203\.0\.113\.10 4$'
checkgrep "DNS IPv4: reached hop kept" "$out" '^ 2:  example\.com \(203\.0\.113\.10\)'
check "DNS IPv4: tracepath gets -4 -b -m 30 and the resolved address" "$(grep '^ARGS' "$FAKE/log")" "ARGS -4 -b -m 30 203.0.113.10"
check "DNS IPv4: first getent result used" "$(grep '^GETENT' "$FAKE/log")" "GETENT ahostsv4 example.com"
check "END line follows tracepath exit code" "$(printf '%s\n' "$out" | tail -n 1)" "END 0"

rm -f "$FAKE/v4"; printf '2001:db8::20   STREAM v6.example\n' > "$FAKE/v6"; : > "$FAKE/log"
out=$(run v6.example)
checkgrep "DNS IPv6 fallback: resolved family 6" "$out" '^TARGET v6\.example 2001:db8::20 6$'
check "DNS IPv6 fallback: tracepath gets -6 and the address" "$(grep '^ARGS' "$FAKE/log")" "ARGS -6 -b -m 30 2001:db8::20"
check "DNS IPv6 fallback: IPv4 tried first" "$(printf '%s\n' "$(grep '^GETENT' "$FAKE/log")" | tr '\n' '|')" "GETENT ahostsv4 v6.example|GETENT ahostsv6 v6.example|"

rm -f "$FAKE/v6"; : > "$FAKE/log"
check "unresolvable DNS name is reported" "$(run missing.example)" "ERROR resolve"

: > "$FAKE/log"
out=$(run 2001:db8::1 7)
checkgrep "IPv6 literal: no DNS lookup, family 6" "$out" '^TARGET 2001:db8::1 2001:db8::1 6$'
check "IPv6 literal: tracepath gets -6" "$(grep '^ARGS' "$FAKE/log")" "ARGS -6 -b -m 30 2001:db8::1"
check "IPv6 literal: getent not called" "$(grep -c '^GETENT' "$FAKE/log")" "0"

: > "$FAKE/log"
out=$(FAKE_RC=124 run 1.1.1.1 7)
check "timeout exit code 124 becomes END timeout" "$(printf '%s\n' "$out" | tail -n 1)" "END timeout"
check "IPv4 literal: tracepath gets -4" "$(grep '^ARGS' "$FAKE/log")" "ARGS -4 -b -m 30 1.1.1.1"

exit $fail
