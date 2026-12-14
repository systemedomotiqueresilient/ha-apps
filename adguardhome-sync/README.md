# Home Assistant app: AdGuardHome Sync

![aarch64](https://img.shields.io/badge/aarch64-yes-green.svg) ![amd64](https://img.shields.io/badge/amd64-yes-green.svg) ![Experimental](https://img.shields.io/badge/stage-experimental-orange.svg)

Synchronize the configuration of a main [AdGuard Home](https://github.com/AdguardTeam/AdGuardHome) instance (the **origin**) to one or more **replicas**: filter lists, DNS rewrites, DNS settings, clients, blocked services, DHCP, theme.

Powered by [bakito/adguardhome-sync](https://github.com/bakito/adguardhome-sync).

## Features

- Scheduled sync (every 15 minutes to once a day) and sync on start-up
- adguardhome-sync dashboard in the Home Assistant sidebar (Ingress)
- Per-feature sync switches, multiple replicas
- **Origin watchdog**: the sync pauses while the origin is unavailable (web interface down or DNS not running), replicas stay untouched, and it resumes on its own
- Persistent notification, optional phone notification, and Home Assistant events for your automations
- Security rating 8/8 (strict AppArmor profile, no host network)

See the **Documentation** tab for all options.
