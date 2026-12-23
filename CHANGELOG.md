# Changelog

All changes of My IP & Geo, newest first.

## v6.1.63
- New Traceroute tab in the tools panel (☰ → Traceroute): type an IP address (IPv4 or IPv6) or a DNS name and see each router on the way with its TTL, address, reverse-DNS name and round-trip time, plus the path MTU and whether the destination was reached. Repeated probes to the same hop are merged to the lowest round-trip time; unanswered hops are listed as "No reply". "Stop" cancels a running trace. Needs no root rights; uses `tracepath` (package iputils-tracepath) with a 40-second limit. Script: `contents/code/trace.sh` validates the target, resolves DNS names (IPv4 first, IPv6 fallback) and emits a structured end line.
- The Tools tabs are now two rows of four buttons, so every label fits without being compressed in all languages. Labels that were shortened before use their full names again: Диагностика and Приложения (Russian), Aplicaciones (Spanish), Applications (French), Applicazioni (Italian), Aplicações (Portuguese). Existing tabs keep their place and the new Traceroute tab sits between Diagnostics and Speed.
- Translations: all new UI strings and the counted noun "hop" (Russian: переход / перехода / переходов) are translated for German, French, Spanish, Italian, Portuguese, Chinese and Russian; `tests/test_i18n.js` checks the full key parity again.
- Tests: `tests/test_trace.js` checks target validation (IPv4, IPv6, DNS names and rejected input) and `tracepath` output parsing (merged hops, no reply, asymmetric paths, errors, timeouts); `tests/test_trace.sh` checks `trace.sh` validation, DNS resolution fallback and command arguments.
- Efficiency: the 30-second internet status poll now reads sysfs (`uevent`, `type`, `ifindex`, `address`, `mtu`, speeds) with bash builtins and parses `ip route` without `sed`/`cat`/`grep`/`head` per interface: 26 → 10 successful execs per run (34 → 10 attempts). The Hardware tab's `rd` reads and trims sysfs files without forking `tr` and `sed`: 87 → 53 successful execs per refresh on the test machine. `sample.sh` stays at one process per 2 seconds. Budgets are enforced by `tests/test_efficiency.sh`.
- Development: `tests/run.sh` now discovers every `tests/test_*.js` and `tests/test_*.sh` automatically (shell tests default their script path relative to themselves), so a new test cannot be left out. New `tools/efficiency-audit.sh` measures source size, translations, test/workflow coverage and (`--bench`) successful `execve` counts of the hot paths with budgets. Project-level OpenCode workflows in `.opencode/` (three agents, four slash commands and three skills) plus `AGENTS.md` run the audit, propose/fix the highest-impact issue with regression tests, enforce 7-language translation parity and verify release readiness without publishing. `tests/test_workflows.sh` validates the workflow files and static audit.

## v6.1.62
- The interface language can now be chosen in Settings (⚙ → Language): System, English, Deutsch, Français, Español, Italiano, Português, 中文 or Русский. "System" follows the Plasma locale. The change applies immediately to every view, tool tab, tooltip and message; no Plasma restart is needed for the language itself. English is the source language and the fallback for unsupported locales. All user-visible strings live in `contents/ui/i18n.js`; the translations were added for German, French, Spanish, Italian, Portuguese, Chinese and Russian, including the counted nouns (devices, addresses, ports, disks, cores, threads and so on) for each language.
- README: after updating the widget from the KDE Store, restart Plasma (`systemctl --user restart plasma-plasmashell.service`) or sign out and in, otherwise the running plasmashell keeps the old QML until the next login. A full reboot is not needed. The note is in English and Russian.
- Tests: `tests/test_i18n.js` checks that every language translates every string used in the UI, that each translation keeps its `%1`/`%2` placeholders, and that Russian plurals and locale normalisation are correct. `tests/extract.js` now provides the shipped English `t()`/`tn()` to the existing function tests.

## v6.1.61
- New Subnet tab in the tools panel (☰ → Subnet): an IPv4 subnet calculator that runs entirely in the widget (no commands, no network). Type `192.168.1.10/24`, `192.168.1.10/255.255.255.0` or an address alone (read as /24) and see the network and broadcast address, netmask and wildcard mask, the first and last usable host, the number of addresses and usable hosts, the kind of address (private, loopback, link-local, carrier-grade NAT, multicast, documentation, public), its class and the address in binary. A second field divides the network into equal subnets of any longer prefix and lists each subnet with its range and usable count, highlighting the subnet that contains the typed address; a split shows the first 128 subnets. "Copy" puts the result on the clipboard, and the calculator starts with this computer's network once the interfaces are read. IPv4 only.
- The widget is published in the KDE Store as "My IP and Geo" (https://store.kde.org/p/2381682/, category Plasma 6 Applets) and can be installed from Plasma's "Get New Widgets"; README has the link and the steps, and the release steps include uploading each new version to the store.

## v6.1.60
- System load has a fourth bar, Disk: used space of the system disk (the filesystem of /) as "used / size GB · %", like memory and swap; read every 30 s.
- New Hardware tab in the tools panel (☰ → Hardware): computer model, motherboard and firmware, system and kernel; processor with cores, threads, highest frequency and caches; memory with the installed and usable size, used and free slots, the maximum, and a tile per slot (size, type, speed, manufacturer, part number; empty slots are shown too); graphics adapters and connected displays; every disk with size, kind (SSD, NVMe, HDD, USB) and model; network adapters with driver and link speed; battery with design and current capacity and cycles; sound cards. Everything is read without root rights: sysfs, /proc, udev's hardware database and lsblk; `lspci` names PCI devices when it is installed. Serial numbers and MAC addresses are not shown. On systems whose udev does not keep the memory module data (before systemd 248) only the total is shown. Script: `contents/code/hardware.sh`.
- The tools panel is titled "Tools".
- Hardware: processor temperature; per disk the temperature and the drive's own SMART health as udisks reports it (healthy or failing, hours powered on, bad sectors) without root rights; a "Copy" button puts the whole report on the clipboard as text; USB and PCIe modems are listed as "Mobile broadband" instead of "Ethernet"; long values in the memory and disk tiles wrap instead of being cut off.
- Apps: a checkbox at the bottom, "Count traffic per application in the background", switches off the background helper (a few percent of one CPU core all the time); Apps then shows live connections and the current speed only.
- The main view polls with one process instead of many: `contents/code/sample.sh` reads CPU, memory, swap, the traffic counters and a signature of the block devices every 2 s using shell builtins only. Before, three pollers started head, grep, df, lsblk and awk every 2–3 s: about 350 processes a minute for an idle widget, now about 40 (measured in Plasma 6). The drives list is re-read when a disk, partition or mount appears or goes away (within 2–4 s) and once a minute for the free space.
- Development: `tests/runtime-check.sh` runs the widget in plasmoidviewer on a virtual display and fails on QML run-time errors, CPU load, CPU drift, memory growth or too many started processes; `tests/test_sources.sh` rejects command strings that vary by a counter or the time and animations that are not tied to visibility (the causes of the 6.1.52–6.1.58 leaks). Both run on every push; the run-time check also runs weekly for 30 minutes. `tools/release.sh` and the Release workflow set the version in all files, tag and publish in one step. The tools tabs and the settings panel are now separate files next to main.qml (main.qml went from 5100 to 3650 lines).

## v6.1.59
- Fixed a slow leak that made plasmashell use more memory and CPU the longer it ran (measured on Kubuntu: 480 MB and 11% CPU after start, 868 MB and over 50% after an hour). Plasma's executable data source keeps an entry for every command string it has run and copies that list on every update; the widget put a new counter into each command (every 2 s for CPU/memory and traffic, 3 s for drives), so the list grew without end. Commands now carry one of 8 rotating run tags: the list stays at a fixed size (checked in the test environment: 6.1.58 grew by about 2.6 entries a second, 6.1.59 stays constant).

## v6.1.58
- Whole project checked for leaks of the kind fixed in 6.1.57 and for processes piling up.
- A command that hangs no longer blocks a feature for good or spawns new processes behind it: every 10 s, commands still running past their limit are stopped (CPU / memory 10 s, traffic 10 s, drives 20 s, local addresses and DNS 30 s, public IP 60 s, internet status 60 s, Monitor 90 s, Apps 30 s) and their "loading" state is cleared. The 2–3 s pollers start a new run only after the previous one finished.
- Time limits on tools that wait for a system service: `nmcli`, `resolvectl`, `iw` and `timedatectl` in netdiag.sh (5 s), `lsblk` (5 s) and `df` (3 s) in drives.sh.
- The progress bar of a port scan animates only while it is on screen (a running animation makes Plasma redraw the window even when it is hidden).

## v6.1.57
- Fixed high CPU load: the animated CPU / memory / swap bars (since 6.1.52) kept plasmashell's main thread busy, measured at a full core on Kubuntu with the bars shown and about 1.5% with them hidden. The bars now change without animation; with them shown the widget costs about 1% CPU in the test environment (was 20%).

## v6.1.56
- Settings button (gear) in the header between the tools menu and Refresh. Settings has checkboxes to show or hide the main view blocks: System load (CPU, memory, swap), Traffic and External drives. The choice is saved; hidden blocks stop polling.
- The widget height follows the content: it grows and shrinks with the shown blocks and with the number of connected drives (a new row of drive tiles adds its height, an unplugged drive gives it back). On the desktop the widget sets this height itself (a height dragged by hand is reset at the next change); the width stays free. Hidden blocks make the widget lower, so the Network tools and Settings panels get less room.

## v6.1.55
- Main view, top to bottom: CPU / memory / swap, traffic, external drives, then uptime and GitHub. The system bars now sit above the traffic bar.
- Traffic uses the full width: received and sent since boot plus the current speed ("Now", e.g. 1.2 MB/s), from the same physical adapters. Counters are read every 2 s (was 5 s); after a counter reset the speed shows "—" for one sample instead of a wrong value.
- New External drives block: one tile per volume of a USB, removable or hot-plug disk (partitions, or the whole disk without a partition table) with icon, kernel name and label (sdb1 · KINGSTON), size and mount state (green dot and "Mounted", or "Not mounted"). Clicking a mounted tile opens it in the file manager; the tooltip shows model, filesystem, mount point, used and free space. Internal SATA/NVMe disks, loop devices, empty card readers and the disk the system runs from are not listed; an opened LUKS volume shows its mapping's mount point. Read every 3 s with `lsblk` and `df` (`contents/code/drives.sh`), no root needed.
- Uptime and GitHub moved to their own line at the bottom.
- The minimum height includes the new blocks and grows with the number of drive rows; new widgets start 640 px high.

## v6.1.54
- The widget cannot be made smaller than the main view needs: its minimum height now counts the traffic bar and the CPU / memory / swap bars, which were pushed out of the bottom edge of a widget that was sized for the view before 6.1.52. A widget that is too low grows to the minimum; new widgets start 520 px high.

## v6.1.53
- Monitor: a "Check now" button next to the status line checks all watched devices at once instead of waiting for the next 30-second check. While the check runs the line says "Checking…" and the button is disabled.

## v6.1.52
- CPU, memory and swap below the traffic bar: one bar each with the value (CPU in %, memory and swap as "used / total GB · %"). The bars are green, yellow from 60 % and red from 85 %; a value from 85 % is shown in red too. Read every 2 s from /proc/stat and /proc/meminfo (memory used = total minus available, the way KDE System Monitor counts it). Without swap the row says "no swap".

## v6.1.51
- Scanner: networks up to /20 (4096 addresses) can be scanned, e.g. 10.2.48.0/21; before, anything bigger than /22 was refused. The limit came from the kernel's neighbour table (1024 entries by default): in a big network the kernel drops entries older than 5 s, so a device that only answers ARP and was found early could be gone when the table was read once at the end. Now the answered entries are collected every 2 s while the scan runs. A /21 takes about 20 s, a /24 about 10 s; the status line shows how many addresses are scanned. The default stays the /24 around this device; a bigger network is typed into the field.
- Footer Received / Sent count physical adapters only (Ethernet, Wi-Fi, USB, mobile). Before, all interfaces were added up, so with a VPN every byte was counted twice (tunnel and adapter), and Docker bridges and veth pairs added more. Without any physical adapter (e.g. in a container) all interfaces except lo are counted as before.
- Monitor accepts one IP address (IPv4 with "," or leading zeros is normalised, or IPv6). Anything else, e.g. a network "10.2.50.0/24" or a name, shows a red hint instead of adding a device that could never be checked.
- The 10-minute refresh no longer waits for both the public IP and Local IPs to be idle: a Local IPs read that never finished blocked the public IP refresh for good. Each part keeps its own busy check.
- Network scan and speed test commands carry a run number, so running them again can never get the previous result from Plasma's command cache.

## v6.1.50
- Public IP follows a VPN switch. The 30-second status check now also reports the path to the internet (interface, its index, gateway, source address). When the path changes while online — VPN connected, disconnected, reconnected or switched (WARP → OpenVPN), another network — the public IP, Local IPs and DNS are read again at once instead of after up to 10 minutes. After an outage on the same path nothing is re-read. Script: `contents/code/netdiag.sh status`.
- DNS: a server listed by systemd-resolved both as IPv4 and as IPv4-mapped IPv6 (127.0.2.2 and ::ffff:127.0.2.2 with Cloudflare WARP) is shown once, as IPv4, in Local IPs and in Diagnostics.
- Local IPs: a link-local IPv6 address (fe80::…, every IPv6 interface has one) is marked "link-local" and no longer makes the badge say "IPv4 + IPv6"; an OpenVPN tun0 with an IPv4 address and only fe80:: is "IPv4". An interface with nothing but link-local IPv6 says "IPv6 link-local".
- Scanner: the device list has a scroll bar when it is longer than the view (like Apps and Diagnostics); the column header narrows with the list so the columns stay aligned.
- Diagnostics: the room for the scroll bar is kept only while the bar is shown. Before, the tiles and the route list ended about 24 px left of the verdict box and the Run again button when everything fitted.
- New widget icon (`contents/icon.png`: widget list, notifications): the cat stands turned a little towards the words "IP / & / Geo", one per line, and points at them with its paw; the Windows logo and the stream are gone. The header picture `contents/images/cat.jpg` is unchanged and not used since 6.1.49.
- The GitHub link in the footer opens the widget's repository, https://github.com/f1devbin/my-ip-geo-plasma6, instead of the author's profile.

## v6.1.49
- Port scan: the range field stretches with the widget width, the scan button sits at the right edge of the same row and shows a magnifier icon instead of the text "Scan ports" (tooltip "Start scan"). While a scan runs the button is disabled; the status line and the progress bar below show the progress.
- No cat picture in the widget: the header is one line, the title "My IP & Geo" next to the indicators and buttons, so the tabs and the content start about 40 px higher. The panel view (widget in a panel) shows the IP address and the status dot without the picture. The widget icon (`contents/icon.png`, widget list and Monitor notifications) is unchanged.

## v6.1.48
- Scanner: every device has a magnifier button (column "Ports", next to the Monitor button) that opens and closes its port scan; while the scan panel of a device is open, its button has an accent frame. Before, the panel opened only by clicking the row, which was easy to miss. Both buttons show a tooltip ("Scan ports", "Watch in Monitor" / "Stop watching").
- Port scan: the whole range 1-65535 is the default. The range field is shorter and sits in one row with the Scan ports button; the result line is below them.
- Diagnostics and Apps: values at the right edge ("Ethernet 1 Gbit/s", "14 ms", totals) no longer run under the scroll bar. The space kept for it was a fixed 10 px, Breeze's scroll bar is wider; now the bar's own width is kept free.

## v6.1.47
- Red is red again on dark themes. The rule that keeps text readable replaced a colour with plain white when it had too little contrast, and Breeze Dark's red falls just under that limit, so offline devices in Monitor and all error messages (public IP, Speed, port scan, missing tools) were white instead of red: an offline device looked the same as one not checked yet. Status colours (green, red) are now lightened step by step until readable and keep their hue; Breeze Dark's red becomes #e16975. Text colours are unchanged.

## v6.1.46
- Port scanner: one range field instead of the Common / 1–1024 / Range buttons. Default 1-1024, any range up to 1-65535; the 2048-port limit is gone.
- New scan engine: non-blocking TCP connects, up to 1000 at a time, in one Perl process (Perl comes from perl-base, an Essential package that is always installed on Debian/Ubuntu, so still no root and no extra packages). The full range 1-65535 takes about 1 s against a device that refuses closed ports and about 20 s against one whose firewall silently drops them. Before, every port started its own processes, which is why large ranges were slow and were capped.
- While scanning: "Checking 65535 ports…" with a progress bar. The result shows the scan time ("7 open · 65535 checked · 1.1 s"). A scan that does not finish is reported as such instead of leaving the Scan buttons disabled.

## v6.1.45
- Port scanner in the Network Scanner. Click a device in the scan results to open it, then scan its open TCP ports: "Common" (about 55 well-known service ports, a couple of seconds), "1–1024" (all well-known ports) or a custom range (e.g. 8000-9000, capped at 2048 ports). Open ports are shown as chips with the service name (22 ssh, 443 https, 8080 http-alt …), with a "N open · M checked" summary.
- No root, nmap, netcat or extra packages: it is a plain unprivileged TCP connect through bash's built-in /dev/tcp, run in parallel with a short per-port timeout. It only checks whether a port accepts a connection and sends no data. The host is validated as a bare IP address. Script: `contents/code/portscan.sh`.

## v6.1.44
- Local IPs redesigned for readability. Each address is on its own line instead of a single comma-separated line that wrapped (an interface with several networks — e.g. 10.0.8.15/21 plus three 192.168.x.15/24 — was one long block). The redundant duplicate prefix is gone: an address now reads "10.0.8.15/21" with the subnet mask "255.255.248.0" to the right, not "10.0.8.15 /21 · 255.255.248.0 (/21)".
- Each interface card has a header with the name and an "IPv4 / IPv6 / IPv4 + IPv6" badge, then the addresses grouped under an "IPv4" / "IPv6" label (with the count when there is more than one), then Gateway and DNS on their own labelled lines. Every value stays selectable for copying.

## v6.1.43
- Network Apps opens with the traffic leaders. One row per application: processes with the same name (three `curl`, Firefox's content processes, `warp-svc` + `warp-taskbar`) are one row with their speeds and connections added up; the expanded row lists the PIDs.
- Ranking by traffic in a period: Last hour, 24 hours (default) or Since boot; the choice is remembered. With equal traffic the application that is busy right now comes first, then the one that was active last. Each row shows its place, the total, a bar relative to the leader (blue received, red sent), ↓/↑ for the period and the current speed ("now", green) or the last activity ("last active 14:05"). Applications that are connected now but moved nothing in the period are listed below without a place ("No traffic in the last hour · last active 09:00"). A line above the list shows the period total and the number of applications. Up to 30 rows (was 20).
- Traffic is also kept per clock hour for the last 25 hours, so "Last hour" and "24 hours" survive Plasma restarts and reboots; "Since boot" starts from zero after a reboot as before. Hourly counting starts with this version: until a full period is counted, the line above the list says since when ("Last 24 hours (counted since 09:05)"). Activity means at least 2 KB in a 2-minute chunk, keep-alive packets do not count.

## v6.1.42
- A stretched widget uses its space: the Tools panel fills the whole widget (it was limited to 470×560 and the main view showed around it), the Public IP rows stay together at the top instead of spreading over the height, and the speed gauge is centred in a tall panel.
- VPN name: a plain tunnel is named after the VPN application that runs (RiseupVPN, CalyxVPN, Mullvad, NordVPN, ExpressVPN, Windscribe, Proton VPN, Amnezia VPN, OpenConnect …), for example "RiseupVPN · tun0".
- Websites: the same request also runs over IPv4 only. When the normal request connects much later, the time lost on failed IPv6 attempts is shown ("failed IPv6 attempts +200 ms") with a hint what to do.
- IPv6: only a global address counts as IPv6 from the network; a local-only (ULA) address is "Not provided" instead of a warning.
- DNS: the servers of the interface that carries the traffic (for example the VPN's own DNS) are listed first.
- Wi-Fi: the signal percentage is the one NetworkManager shows in the system tray; the live dBm value and the channel are shown next to it.
- Scanner and route: systemd-resolved's placeholder name `_gateway` is no longer shown as the router's name.

## v6.1.41
- VPN detection fixed for OpenVPN on current kernels: with data channel offload (the kernel `ovpn` driver) the interface is still called `tun0` but is not a tun device, so v6.1.40 showed "VPN Off" while RiseupVPN was connected. Any tunnel without a link layer is recognised now, and the interface that carries the internet traffic always counts. The VPN tile names the VPN (NetworkManager connection name, OpenVPN, WireGuard, Cloudflare WARP, Tailscale …). PPPoE as the only connection is not taken for a VPN. The header shield uses the same check.
- IPv6 behind a VPN: IPv6 blocked by the VPN is normal leak protection and shown as "Blocked by VPN" without a warning; IPv6 that leaves around the VPN is a warning ("IPv6 bypasses the VPN": websites can see the real address).
- Readability: secondary text is now close to the main text colour instead of the theme's dark grey; the smallest text grew from 7–8 px to 9 px, 9 px text to 10 px.
- Public IP: when ipwho.is does not answer, ipapi.co and then Cloudflare's trace page (address and country code) are used. The source is shown next to the update time; when every service fails, a plain message replaces "API error: invalid response" and the last data stays. Script: `contents/code/publicip.sh`.
- Local IPs: the loopback interface `lo` is no longer listed.
- Monitor: all devices are checked at the same time. A device that ignores ping but answers ARP (phones, Windows with a firewall) counts as online and is marked "ignores ping, answers ARP", so it no longer produces false "offline" notifications. Script: `contents/code/monitor.sh`.

## v6.1.40
- Diagnostics redesigned. It checks the whole chain — connection → router → DNS → internet → websites — and names the first broken link with a plain hint (for example "DNS does not work … Cloudflare DNS 1.1.1.1 works: set it as DNS server"), or shows "Everything works" with the connection quality (latency, jitter, packet loss). Warnings: weak Wi-Fi, packet loss, high or unstable latency, slow DNS, DNS answering for names that do not exist, broken IPv6, unsynchronized clock.
- Steps show real measurements. Connection: adapter, Wi-Fi network, band, signal (dBm and %), link rate, or Ethernet speed. Router: 5 pings and loss; a router that ignores ping but answers ARP counts as reachable. DNS: servers in use and the time of an uncached lookup; when DNS fails, DNS over HTTPS to 1.1.1.1 tells a DNS problem from a missing internet connection. Internet: 10 pings each to 1.1.1.1 and 8.8.8.8, TCP connect when ping is blocked. Websites: HTTPS request to Cloudflare with DNS, connect, TLS and reply times; a sign-in page (captive portal) is detected.
- Tiles: public IP (country, Cloudflare location, WARP), IPv6, VPN (name and whether internet traffic goes through it), path MTU. Route to 1.1.1.1: every router with its name and round-trip time.
- All checks run in parallel when the tab is opened (if the last run is older than 5 minutes) and with Run again; results appear as they arrive, about 2–3 s on a working network. Script: `contents/code/netdiag.sh`.
- Header indicators fixed. The internet dot turned red only without a default route: `curl -w` prints a time for failed requests too, so a dead internet behind a working router still showed green; now only a successful request counts. The VPN shield never lit for WireGuard, Cloudflare WARP or OpenVPN (tun): their interfaces report operstate `unknown`; now the UP/LOWER_UP flags plus an address decide.
- Less background work: every 30 s only the internet/VPN check runs. Before, a router ping, a DNS lookup, an IPv4 route check, an IPv6 request and a forced NetworkManager connectivity check ran too, and their results were not shown anywhere.
- No extra packages: settings moved from `Qt.labs.settings` (package qml6-module-qt-labs-settings, not installed on Kubuntu by default and deprecated) to `QtCore` Settings, which comes with Plasma; watched devices and app traffic totals are kept (same settings file). DNS servers in Local IPs come from resolvectl, NetworkManager or /etc/resolv.conf; Monitor notifications use notify-send or the desktop notification service over D-Bus (`contents/code/notify.sh`). The "Missing" hint lists only curl, iproute2 and iputils-ping.

## v6.1.39
- Network Apps: expanded details no longer repeat identical rows. Several connections to the same remote address and port (they differ only by the local port, which is not shown) are listed once with a blue `×N` after the address. TCP / UDP / Total still count every connection.

## v6.1.38
- Network Apps: every application shows its traffic since boot (↓ received / ↑ sent) next to the current speed. The KDE System Monitor helper runs in the background in back-to-back 2-minute chunks (the first one takes 20 s), totals are kept per application and saved with the boot id: they survive Plasma restarts and start from zero after a reboot. Counting starts when Plasma starts (at login); without root there is no way to see traffic from before that. Each restart of the helper misses one to two seconds, so totals can be 1–2% low. CPU cost measured at 100 Mbit/s: under 1% of one core.
- Network Apps: applications are ordered by traffic since boot; applications that used the network earlier but have no connections now are listed as "not connected" with their totals (up to 20 rows).
- Tools panel is fully opaque: at 99% the main view showed through, so text from the widget behind overlapped the Scanner list.
- IP History removed (tab, recording and the stored list).

## v6.1.37
- Network Scanner rebuilt, nmap is no longer needed. Every address is pinged once; to send the ping the kernel resolves the address with ARP, so devices that ignore ping (phones, Windows with a firewall) are found too. Cached ARP entries are re-checked, so devices that have left the network are not listed.
- Scanner rows show `Router` / `This device` and the reverse DNS name when the router provides one. Green dot: answers ping; amber dot: found via ARP only (Monitor uses ping and may show such a device offline).
- Previous scan results stay on screen until the new scan finishes; a progress bar runs during the scan (about 10 s for a /24). The default network comes from the Wi-Fi/Ethernet interface, not from a VPN tunnel; networks larger than /22 default to the /24 around this device; ranges up to 1024 addresses can be scanned.
- Speed Test redesigned: a gauge shows the live speed during the test, then Ping/Jitter, Download and Upload tiles and the Cloudflare server location.
- Speed Test method (Cloudflare endpoints, curl only): latency is the median time to first byte of 12 empty requests minus the server time from `Server-Timing`, jitter is the mean difference between consecutive samples; download uses 4 parallel streams for up to 8 s; upload uses 4 streams for up to 8 s and counts completed requests only.
- Scripts live in `contents/code/` (`netscan.sh`, `speedtest.sh`).

## v6.1.36
- Network Apps: each application shows its current download/upload speed (↓/↑) under its name.
- Speed is measured per process by KDE System Monitor's own helper `ksgrd_network_helper` (package `libksysguard-bin`, installed with Kubuntu's `plasma-systemmonitor`; the package itself grants it `cap_net_raw`). The widget only runs it; no sudo, setcap or extra packages. TCP and UDP (including QUIC), IPv4 and IPv6; only the current user's processes are attributed.
- The sample runs for 3 seconds on Apps/Tools open, on the Apps Refresh button and every 10 minutes while Apps is visible; it never runs in the background.
- If the helper is missing or cannot capture, speeds are hidden and the note under the list says why; connections keep working as before.

## v6.1.35
- Network Apps: expanded details show real data instead of `—` and `0`. `ss` omits the State column when the filter selects a single state (`state established` for TCP, connected sockets only for UDP), so fixed field positions pointed at the wrong fields. Endpoints are now located by content; IPv4, bracketed IPv6, IPv4-mapped IPv6, `%interface` scopes and wildcards are handled.
- Network Apps: expanded rows stay open across refreshes. State is kept per `process|PID`, several rows can be open at once; state of applications that disappear is dropped.
- Network Apps: removed the 3-second auto-refresh. The list refreshes when Apps or the Tools panel is opened, with the Apps Refresh button, and every 10 minutes while visible.
- Network Apps: new results replace the list in one step and only when they changed; if `ss` fails, the previous list stays on screen.
- Network Apps: connections are sorted by protocol, address and port, so an open list does not reshuffle between refreshes; row height follows its content, so long lists no longer overlap the next application.
- Network Apps: numeric columns aligned with the TCP / UDP / Total header.
- Footer version label matches the package version again.

## v6.1.34
- Network Apps: expanded row key moved from the delegate to the widget root (one row at a time); remote endpoint read from a different field index. Superseded by 6.1.35.

## v6.1.33
- Network Apps: attempted fix for row clicks/expansion. Superseded by 6.1.35.

## v6.1.32
- Network Apps keeps only information available through ordinary user-accessible Linux socket information.
- Per-application RX/TX byte totals are intentionally not shown because they are not reliably available to an unprivileged user for all processes and protocols.
- Fixed TCP/UDP remote endpoint parsing in the expanded application details.
- Expanded details now show the actual socket state when Linux reports one.
- No sudo, root access, capabilities, NetHogs, or additional packages are required.

## v6.1.30
- Network Apps now expands per-application connection details: PID, TCP/UDP/total counts, protocol, remote address, port, and connection activity/state.
- No root access, sudo, capabilities, or additional packages required.

## v6.1.29
- Reworked the Apps tool into **Network Apps**.
- Removed the NetHogs dependency and all root/capability requirements.
- Shows applications with active TCP/UDP network connections using the standard Linux `ss` socket information available to the user.
- Aggregates connections by process and displays TCP, UDP and total connection counts.
- Keeps the Apps tool fully self-contained: no extra package, `sudo`, capabilities or helper service is required.

## v6.1.28
- Added App Traffic tool using NetHogs for live per-process RX/TX bandwidth.
- Added automatic refresh every 3 seconds while the Apps tool is open.
- Added NetHogs dependency detection.
- Diagnostics now reports VPN state and measured latency in addition to interface, gateway, DNS, Internet, IPv4 and IPv6.
- Diagnostics uses Google connectivity probes, matching the main network check.
- Corrected the footer version to 6.1.28.

## v6.1.26
- Public IP History is now persistent across widget restarts and Plasma restarts.
- Keeps up to 30 recent public IP entries.
- History records only when the public IP changes; normal refreshes do not create duplicates.
- Timestamps use a stable `yyyy-MM-dd HH:mm:ss` format.
- No visual changes to the approved Tools layout.

## v6.1.25
- Corrected the displayed widget version in the footer.
- Fixed Diagnostics command execution and latency measurement in Plasma 6.
- No UI changes.
- Technical cleanup only: updated the footer version text to match the package version.
- No visual or functional changes.

## v6.1.21
- Increased the **Uptime** and **GitHub** text to match the traffic value text size.
- No other visual or functional changes.

## v6.1.20
- Redesigned the Speed Test screen with compact Download, Upload and Latency cards.
- Speed Test keeps previous results visible while a new test runs.
- Local IP rows now grow with their actual content and remain inside a scrollable area.
- Added a persistent Traffic bar below the Public IP / Local IPs tabs.
- Traffic shows received and sent bytes from non-loopback interfaces, using Linux network counters and displayed as since boot.
- Uses Cloudflare for latency, 25 MB download and 10 MB upload measurements.
- Scanner excludes IPv4 addresses assigned to the `lo` interface.
- Main widget layout aligned to the approved visual template.
- Network status indicator now refreshes independently every 30 seconds (instead of relying only on the 10-minute full refresh).
- Traffic is fixed at the bottom of the main view; network content uses the space above it.
- Traffic footer is a compact persistent bar with matching arrow, clock and GitHub icons; the previous red outline was removed.
- Uptime, GitHub and widget version are shown in the right side of the traffic footer.
- Reworked network status detection around NetworkManager connectivity state plus independent HTTPS reachability checks; Google/gstatic are followed by Microsoft connectivity test and Cloudflare fallback. A red state is shown only when there is no usable default route and NetworkManager is not reporting full connectivity, or when all external probes fail.
- VPN indicator is now separate from the Internet indicator and appears only while a VPN is actually active.
- VPN detection does not depend on interface names; it uses NetworkManager connection/device types plus an active, UP VPN interface with an assigned address.
- Internet indicator remains an independent green/red circle and no longer changes into a shield.
- Public IP details no longer force the update line to the bottom of the content area.

## v6.1.13
- Network Scanner results are presented as a fixed three-column table.
- Columns: **IP address**, **MAC address**, **Action**.
- IP and MAC cells stay aligned between the header and every row.
- Device status is represented by the indicator next to the IP; there is no separate status column.
- Scanner action uses `+` to add a device to Monitor and `−` to remove it.
- Tools continues to use the stable in-widget panel mechanism.
