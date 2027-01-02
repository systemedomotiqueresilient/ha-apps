# Changelog

## 0.7.0

- Embeds **adguardhome-sync 0.10.4** (was 0.10.3), integrated after the 7-day observation period. Upstream fixes: a disabled filter stays disabled when added to a replica; custom rules compared line by line; the Ecosia safe search setting is now synced; no crash when an instance returns fewer than 24 statistics values.
- **Replica watch** (`replica_watch`): each replica is checked every 5 minutes, and an alert is sent after 6 failures in a row (30 minutes). One alert per outage, even if the app restarts, then a notice when the replica is back. The alert is **graded**: critical (persistent notification, phone, event) if the replica is one of the DNS servers your network hands out (IPv4 and IPv6, read from the Supervisor API `/network/info`), simple (persistent notification, event) otherwise. New events `adguardhome_sync_replica_down` / `adguardhome_sync_replica_up`.
- **DHCP server per replica** (`dhcp_server`: `unchanged` / `enabled` / `disabled`) and **DHCP interface** (`interface_name`), passed to adguardhome-sync. They only apply when DHCP settings are synced. More than one `enabled` replica is refused: the app explains why in its log, a notification and its information page, and does not sync.
- Optional **name** for the origin and each replica (`name`), shown in the log, notifications and information page, and sent in events (`origin_name`). Never sent to AdGuard Home.
- `hassio_api: true` (default role), only to read the DNS servers handed out by your network. Security rating unchanged (8).
- Ingress: the proxy now forwards `X-Forwarded-Prefix`, the header Home Assistant sends since 2026.12, with a fallback on `X-Ingress-Path` for older versions.
- French texts use the informal "tu" form.
- Tested on a Raspberry Pi 4 (aarch64) from 2026-12-24 to 2027-01-02 with one origin and four replicas, through three pre-releases: a replica stopped for 2 hours (critical alert, then notice on return), a refused DHCP configuration, nightly origin pauses, strict AppArmor profile with no denied access.

## 0.6.1

- Embeds **adguardhome-sync 0.10.3** (was 0.10.2), integrated after the 7-day observation period. No functional change announced upstream: build provenance attestation (SLSA) for the released binaries, release pipeline fixes and dependency updates.
- Tested on a Raspberry Pi 4 (aarch64) for 24 hours with one origin and four replicas: hourly syncs, nightly pause and resume, strict AppArmor profile with no denied access, security rating unchanged (8).

## 0.6.0 — first public release

Published as **experimental**: tested for weeks on two Home Assistant installations (Raspberry Pi 4 and x86-64 virtual machine), with one origin and four replicas, but not yet by other users. Test it on a replica first.

- **Security rating 8/8**: strict AppArmor profile (`apparmor.txt`), Ingress, no host network, default Supervisor API role. Also tested with the Linux capability restrictions introduced in Supervisor 2026.12 (`NET_RAW`, `AUDIT_WRITE`, `MKNOD`, `SETFCAP` dropped): none of them is needed.
- **Pre-built images** for `aarch64` and `amd64` on GitHub Container Registry (no local build on your device). Older architectures (`armhf`, `armv7`, `i386`) are no longer supported by Home Assistant and are dropped.
- **Option labels and descriptions** in English and French.
- **Notifications**: a phone notification that Home Assistant confirms slowly (more than 30 s) is reported as "slow", not as failed; one outage is notified only once, even if the app restarts during it.
- Debug mode (`print_config_only`): the generated configuration is printed once, with passwords, tokens and cookies masked.
- Embeds **adguardhome-sync 0.10.2**.

## Earlier versions (private)

Versions 0.1.0 to 0.5.1 were developed and used privately before this repository was published. Highlights:

- **0.5.x** — automatic pause when the origin is unavailable (its web interface must answer **and** its DNS server must be running), automatic resume, persistent notification, optional phone notification, `adguardhome_sync_paused` / `adguardhome_sync_resumed` events, information page in the web UI during a pause, request timeout option (`http_client_timeout`).
- **0.4.x** — adguardhome-sync 0.9.6 then 0.10.1 (AdGuard Home 1.0 schema). The "blocked services schedule rewritten on every sync" issue was reported upstream (bakito/adguardhome-sync#1014) and fixed in adguardhome-sync 0.10.2.
- **0.1 – 0.3** — first packaging of adguardhome-sync as a Home Assistant app: Ingress web UI, sync interval menu, per-feature sync switches, multiple replicas.
