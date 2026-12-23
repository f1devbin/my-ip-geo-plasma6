# My IP & Geo

A compact KDE Plasma 6 widget for your public IP address and location, your local network interfaces, and a set of network tools: a device scanner with a TCP port scan, connection diagnostics, a traceroute tool, an IPv4 subnet calculator, a speed test, per-application traffic and a device monitor.

It needs no root rights and nothing extra to install on Kubuntu: it only uses tools that are already there (curl, iproute2, ping, tracepath, bash, Perl).

**Version 6.1.63** · [Changelog](CHANGELOG.md) · [Download](https://github.com/f1devbin/my-ip-geo-plasma6/releases/latest) · [KDE Store](https://store.kde.org/p/2381682/)

<img src="screenshots/main.png" width="411" alt="Main view: public IP, location, provider, CPU / memory / swap, traffic, external drives">

## Features

**Public IP.** Address, country with flag, city and region, coordinates, provider, ASN and time zone. Data comes from ipwho.is, with ipapi.co and Cloudflare as fallbacks, and is refreshed every 10 minutes. The header shows the internet status (green or red dot) and a shield while a VPN carries the traffic.

**Local IPs.** Every network interface with its type, MAC address, all IPv4 and IPv6 addresses (one per line, with the subnet mask), gateway and DNS servers.

**System load.** CPU, memory, swap and the system disk as bars with their values, green / yellow / red by load, refreshed every 2 seconds (the disk every 30).

**Traffic.** Data received and sent since boot and the current speed of each (physical adapters), refreshed every 2 seconds.

**External drives.** Every partition of a USB or removable drive as a tile: name and label (sdb1 · KINGSTON), size and whether it is mounted. A click on a mounted drive opens it in the file manager; the tooltip shows the model, filesystem, mount point and free space. The system disk and internal disks are not listed.

**Settings** (the ⚙ button). Show or hide the system load, traffic and drives blocks. The widget height follows the shown blocks and the number of drives. The interface language can be set to **System**, English, Deutsch, Français, Español, Italiano, Português, 中文 or Русский; the change applies immediately, without restarting Plasma.

**Footer.** Uptime and a link to this repository.

**Network tools** (the ☰ button):

- **Scanner.** Finds every device on the local network (any network up to /20, the /24 around this computer by default), including devices that ignore ping (they are found through ARP), and shows router and reverse-DNS names. The magnifier button next to a device scans its TCP ports: the whole range 1-65535 by default, or any range you enter. The whole range takes about a second on a LAN, or about 20 seconds when the device's firewall silently drops closed ports.
- **Diagnostics.** Checks the chain connection → router → DNS → internet → websites and names the first broken link in plain words, or shows "Everything works" with latency, jitter and packet loss. Also shows the public IP and Cloudflare location, IPv6, VPN, path MTU and the route to 1.1.1.1 with the latency of each hop, and warns about weak Wi-Fi, packet loss, slow or hijacked DNS, broken IPv6 and sign-in pages (captive portals).
- **Traceroute.** Type an IP address (IPv4 or IPv6) or a DNS name and see every router on the way: each hop with its address, reverse name and round-trip time, plus the path MTU and whether the destination was reached. Uses `tracepath` (iputils-tracepath) without root rights; a run stops after 40 seconds, and "Stop" cancels it.
- **Subnet.** IPv4 subnet calculator: type an address and a prefix (`192.168.1.10/24`), a dotted mask (`192.168.1.10/255.255.255.0`) or just an address (read as /24) and see the network and broadcast address, netmask and wildcard mask, the first and last usable host, the number of addresses and usable hosts, the kind of address (private, loopback, link-local, carrier-grade NAT, multicast, public), its class and its binary form. A second field divides the network into equal subnets of any longer prefix and lists each subnet with its range and usable count, highlighting the one that contains the typed address. "Copy" puts the result on the clipboard. Computed in the widget: no commands and no network. IPv4 only.
- **Speed.** Download and upload over 4 parallel streams, ping and jitter, against Cloudflare's speed test servers.
- **Apps.** Which applications use the network: traffic leaders for the last hour, the last 24 hours or since boot, with the live speed and the connections of each application. Uses the helper of KDE System Monitor. The counting runs in the background and can be switched off with the checkbox at the bottom of the tab.
- **Monitor.** Watch devices by IP address. They are checked every 30 seconds (ping, or ARP for devices that ignore ping), and a desktop notification appears when a device goes offline or comes back. "Check now" runs the check at once.
- **Hardware.** What the computer is made of: model, motherboard, firmware, processor with its temperature, memory slots and modules (size, type, speed, part number), graphics and displays, disks with temperature and SMART health (through udisks), network adapters including mobile broadband modems, battery health and sound cards. "Copy" puts the whole report on the clipboard as text. Read without root rights; serial numbers and MAC addresses are not shown.

| | |
|---|---|
| <img src="screenshots/local-ips.png" width="400" alt="Local IPs"> | <img src="screenshots/scanner.png" width="400" alt="Scanner with port scan"> |
| <img src="screenshots/diagnostics.png" width="400" alt="Diagnostics"> | <img src="screenshots/diagnostics-details.png" width="400" alt="Diagnostics: public IP, IPv6, VPN, MTU, route"> |
| <img src="screenshots/speed.png" width="400" alt="Speed test"> | <img src="screenshots/apps.png" width="400" alt="Traffic per application"> |
| <img src="screenshots/monitor.png" width="400" alt="Monitor"> | <img src="screenshots/hardware.png" width="400" alt="Hardware: computer and processor"> |
| <img src="screenshots/hardware-memory.png" width="400" alt="Hardware: memory slots and modules"> | <img src="screenshots/hardware-storage.png" width="400" alt="Hardware: disks with temperature and health, network adapters"> |

The main screenshot shows the address of a VPN exit server. The other screenshots were taken on a test network; all addresses in them are documentation examples, and the Hardware screenshots show an example computer.

## Requirements

- KDE Plasma 6. Developed and tested on Kubuntu 26.04.
- Tools that Kubuntu installs by default: `bash`, `curl`, `ip` and `ss` (iproute2), `ping` (iputils-ping), `perl` (perl-base).
- Used when available: `tracepath` (iputils-tracepath, installed by default on Kubuntu) for Traceroute; NetworkManager or `iw` (Wi-Fi details), `resolvectl` (DNS servers), `notify-send` (notifications; D-Bus is used otherwise), `ksgrd_network_helper` from KDE System Monitor (traffic per application; installed with `plasma-systemmonitor`). `lspci` (pciutils) names graphics and network adapters in the Hardware tab.

No root rights, capabilities or background services.

## Install

**From the KDE Store.** Right-click the desktop → **Add Widgets…** → **Get New Widgets** → **Download New Plasma Widgets…**, search for **My IP and Geo** and click **Install**. The store page: [store.kde.org/p/2381682](https://store.kde.org/p/2381682/).

**After an update from the KDE Store, restart Plasma** so it loads the new QML files:

```bash
systemctl --user restart plasma-plasmashell.service
```

Signing out and back in does the same; a full reboot is not needed. Without the restart the widget keeps running the old version until the next login.

**From GitHub.**

1. Download `my-ip-geo-plasma6-v<version>.zip` from [Releases](https://github.com/f1devbin/my-ip-geo-plasma6/releases/latest).
2. Install it from a terminal:

   ```bash
   kpackagetool6 -t Plasma/Applet -i my-ip-geo-plasma6-v*.zip
   ```

   or right-click the desktop → **Add Widgets…** → **Get New Widgets** → **Install Widget From Local File…**
3. Add **My IP & Geo** to the panel or the desktop from **Add Widgets…**

Update to a newer version:

```bash
kpackagetool6 -t Plasma/Applet -u my-ip-geo-plasma6-v*.zip
systemctl --user restart plasma-plasmashell.service
```

Remove:

```bash
kpackagetool6 -t Plasma/Applet -r com.f1devbin.myipgeo
```

## Network access and privacy

There is no telemetry. The widget contacts these services, only for the features listed:

| Service | When | Why |
|---|---|---|
| ipwho.is; if it fails, ipapi.co, then Cloudflare (`www.cloudflare.com/cdn-cgi/trace`) | every 10 minutes and on refresh | public IP and location |
| the first that answers of `www.google.com/generate_204`, `www.gstatic.com/generate_204`, `www.msftconnecttest.com/connecttest.txt`, Cloudflare trace | every 30 seconds | internet status dot |
| 1.1.1.1 and 8.8.8.8 (ping, DNS over HTTPS, route), Cloudflare trace, `connectivitycheck.gstatic.com` | when Diagnostics runs | diagnostics and sign-in page check |
| the IP address or DNS name you enter for Traceroute, and the routers on the way | when Traceroute is started | route, round-trip time and path MTU |
| `speed.cloudflare.com` | when a speed test is started | speed test |

The scanner, the port scan, the local interfaces, the subnet calculator, the traffic per application and the monitor stay on your computer and your local network; Traceroute contacts only the address you enter. Settings are stored in `~/.config/kde.org/plasmashell.conf`.

## Building from source

```bash
./build.sh        # checks the version everywhere, the scripts, builds dist/*.zip and dist/*.plasmoid
tests/run.sh      # unit tests (Node.js, bash): the functions of the shipped main.qml and the helper scripts
tests/runtime-check.sh   # the widget running in Plasma 6 on a virtual display: QML errors, CPU, memory, processes
tools/efficiency-audit.sh --bench   # read-only audit: source size, translation/test coverage, process budgets
```

Install a local build with `kpackagetool6 -t Plasma/Applet -i dist/my-ip-geo-plasma6-v*.zip` (or `-u` to update).

Layout: `package/` is the Plasma package: `metadata.json`; `contents/ui/main.qml` (state, logic, main view and header) with one file per tools tab next to it (`ScannerTab.qml`, `SubnetTab.qml`, `DiagnosticsTab.qml`, `TraceTab.qml`, `SpeedTab.qml`, `AppsTab.qml`, `MonitorTab.qml`, `HardwareTab.qml`, `SettingsPanel.qml`); `contents/ui/i18n.js` (the UI translations); the helper scripts in `contents/code/`. Tests are auto-discovered from `tests/test_*.js` and `tests/test_*.sh`. Agent workflows live in `.opencode/` (agents, slash commands and skills, see `AGENTS.md`): `/audit-efficiency`, `/fix-efficiency`, `/localize` and `/verify-release`. None of them publish without an explicit request.

GitHub Actions runs the unit tests and the run-time check on every push and pull request, and a 30-minute run-time check every week. A release is one step: Actions → Release → Run workflow with the new version; it moves the "Unreleased" changelog section to that version, tests, builds, tags and publishes the package. After that the new `.plasmoid` is uploaded to the [KDE Store page](https://store.kde.org/p/2381682/) (Edit Product → Files, and the version in Basics), so Plasma's "Get New Widgets" offers the update.

## License

MIT, see [LICENSE](LICENSE).

---

## По-русски

Виджет KDE Plasma 6: внешний IP и геолокация, сетевые интерфейсы, сканер сети, диагностика соединения, трассировка маршрута, калькулятор подсетей, speedtest и статус VPN.

Язык интерфейса переключается в настройках виджета (⚙): **Система**, English, Deutsch, Français, Español, Italiano, Português, 中文 или Русский. Язык меняется сразу, перезапуск Plasma не нужен.

**После обновления из KDE Store перезапустите Plasma**, чтобы он загрузил новые QML-файлы:

```bash
systemctl --user restart plasma-plasmashell.service
```

Можно также выйти из сеанса и войти снова; полная перезагрузка не требуется. Без перезапуска виджет продолжит работать в старой версии до следующего входа.
