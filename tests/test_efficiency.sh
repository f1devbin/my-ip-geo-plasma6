#!/bin/bash
# Process and source budgets for the hot paths: the 30-second status poll and hardware read must
# not spawn a helper per sysfs file, and the 2-second sample must stay a single shell process.
# Measured with a fake sysfs and fake ip/curl when strace is available.
S=${1:-"$(dirname "$0")/../package/contents/code/netdiag.sh"}
CODE=$(cd "$(dirname "$0")/../package/contents/code" && pwd)
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT
fail=0
check() { if [ "$2" = "$3" ]; then echo "ok  - $1"; else echo "FAIL- $1: got [$2] want [$3]"; fail=1; fi; }
checkle() { if [ "$2" -le "$3" ]; then echo "ok  - $1: $2 <= $3"; else echo "FAIL- $1: $2 > $3"; fail=1; fi; }

# Static guards: sysfs reads in the poll path stay shell builtins, not sed/cat per file
if grep -q "sed -n 's/^DEVTYPE=" "$S" || grep -q 'cat "$p/' "$S"; then
    echo "FAIL- iface sysfs reads fork sed/cat again"; fail=1
else
    echo "ok  - netdiag sysfs reads use shell builtins"
fi
if grep -A7 '^rd()' "$CODE/hardware.sh" | grep -qE '\b(tr|sed)\b'; then
    echo "FAIL- hardware.sh rd() forks tr/sed again"; fail=1
else
    echo "ok  - hardware.sh rd() uses shell builtins"
fi

# Fake network/sysfs for the status poll
mkdir -p "$T/bin" "$T/net/eth0" "$T/net/lo"
echo 1 > "$T/net/eth0/type"; echo 2 > "$T/net/eth0/ifindex"
echo 772 > "$T/net/lo/type"
cat > "$T/bin/ip" <<'IP'
#!/bin/sh
case "$*" in
    "-4 route show default") echo "default via 192.168.1.1 dev eth0 proto dhcp metric 600" ;;
    "-6 route show default") : ;;
    "-4 route get 1.1.1.1") echo "1.1.1.1 via 192.168.1.1 dev eth0 src 192.168.1.10 uid 1000" ;;
    *) exit 1 ;;
esac
IP
cat > "$T/bin/curl" <<'CURL'
#!/bin/sh
printf '0.05'
CURL
cat > "$T/bin/nmcli" <<'NM'
#!/bin/sh
echo full
NM
chmod +x "$T/bin/ip" "$T/bin/curl" "$T/bin/nmcli"
run() { PATH="$T/bin:/usr/bin:/bin" MYIPGEO_SYSFS_NET="$T/net" bash "$S" status 1 2>/dev/null; }
check "status online with fake route" "$(run)" "ONLINE 0.05 eth0#2/192.168.1.1/192.168.1.10"

# Offline fallback still consults NetworkManager and reports OFFLINE
cat > "$T/bin/curl" <<'CURL'
#!/bin/sh
CURL
cat > "$T/bin/nmcli" <<'NM'
#!/bin/sh
echo none
NM
chmod +x "$T/bin/curl" "$T/bin/nmcli"
check "status offline when probes and NetworkManager fail" "$(run)" "OFFLINE"

if command -v strace >/dev/null 2>&1; then
    cat > "$T/bin/curl" <<'CURL'
#!/bin/sh
printf '0.05'
CURL
chmod +x "$T/bin/curl"
    PATH="$T/bin:/usr/bin:/bin" MYIPGEO_SYSFS_NET="$T/net" strace -f -e trace=execve -o "$T/status.trace" \
        bash "$S" status 1 > "$T/status.out" 2>/dev/null
    n=$(grep -c 'execve(.*) = 0' "$T/status.trace")
    check "status poll result with strace" "$(cat "$T/status.out")" "ONLINE 0.05 eth0#2/192.168.1.1/192.168.1.10"
    checkle "status poll successful execs" "$n" 12
else
    echo "ok  - status poll successful execs (skipped: strace not installed)"
fi

# sample.sh: no child processes for system + traffic + drives signature
if command -v strace >/dev/null 2>&1; then
    strace -f -e trace=execve -o "$T/sample.trace" bash "$CODE/sample.sh" std 1 >/dev/null 2>&1
    n=$(grep -c 'execve(.*) = 0' "$T/sample.trace")
    checkle "sample.sh successful execs" "$n" 2
else
    echo "ok  - sample.sh successful execs (skipped: strace not installed)"
fi
exit $fail
