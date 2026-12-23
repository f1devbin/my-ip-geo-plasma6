#!/bin/bash
# My IP & Geo - route trace to an IP address or DNS name (Tools -> Traceroute).
# Uses tracepath from iputils: UDP probes with increasing TTL, no root rights needed.
# Resolves a DNS name first (IPv4 preferred, else IPv6) and limits the run so a stalled
# path cannot keep the widget waiting forever.
#
#   trace.sh <target> [run-id]        the run-id only makes every command string unique
#
# Output:
#   TARGET <target> <resolved> <4|6>
#   ... raw tracepath output ...
#   END <exit code>
# or:
#   ERROR invalid | missing | resolve | command

export LC_ALL=C
have() { command -v "$1" >/dev/null 2>&1; }

target=$1
case "$target" in
    ''|-*|*[!A-Za-z0-9._:-]*) echo "ERROR invalid"; exit 0 ;;
esac

family=4
resolved=""

# IPv4 literal (a string of digits and dots that is not valid IPv4 must not become a name)
if [[ "$target" =~ ^[0-9.]+$ ]]; then
    if [[ "$target" =~ ^([0-9]+)\.([0-9]+)\.([0-9]+)\.([0-9]+)$ ]]; then
        for octet in "${BASH_REMATCH[@]:1}"; do
            if [ "${#octet}" -gt 3 ] || [ "$((10#$octet))" -gt 255 ]; then
                echo "ERROR invalid"; exit 0
            fi
        done
        resolved=$target
    else
        echo "ERROR invalid"; exit 0
    fi
elif [[ "$target" == *:* ]]; then
    # IPv6 literal; tracepath reports invalid addresses itself
    family=6
    resolved=$target
fi

if ! have tracepath; then
    echo "ERROR missing"
    exit 0
fi

if [ -z "$resolved" ]; then
    # DNS name: IPv4 first, then IPv6. read built-in picks the first address only.
    resolved=$(timeout 4 getent ahostsv4 "$target" 2>/dev/null | { read -r a _; printf '%s\n' "$a"; })
    if [ -z "$resolved" ]; then
        family=6
        resolved=$(timeout 4 getent ahostsv6 "$target" 2>/dev/null | { read -r a _; printf '%s\n' "$a"; })
    fi
    if [ -z "$resolved" ]; then
        echo "ERROR resolve"
        exit 0
    fi
fi

raw=$(timeout -k 2 40 tracepath "-$family" -b -m 30 "$resolved" 2>&1)
rc=$?
printf 'TARGET %s %s %s\n' "$target" "$resolved" "$family"
[ -n "$raw" ] && printf '%s\n' "$raw"
if [ "$rc" -eq 124 ] || [ "$rc" -eq 137 ]; then
    echo "END timeout"
else
    echo "END $rc"
fi
