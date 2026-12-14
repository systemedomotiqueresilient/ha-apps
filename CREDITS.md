# Credits

## AdGuardHome Sync

- **[adguardhome-sync](https://github.com/bakito/adguardhome-sync)** by bakito and contributors — the program that does the actual synchronisation. Licensed under the Apache License 2.0. This repository only packages it as a Home Assistant app; the binary is downloaded unmodified from its GitHub releases when the image is built.
- **[AdGuard Home](https://github.com/AdguardTeam/AdGuardHome)** by AdGuard — the DNS server being synchronised.
- **[Home Assistant Community Apps base image](https://github.com/hassio-addons/addon-base)** — Alpine Linux, s6-overlay and bashio.

The packaging, origin watchdog, notifications, information page and AppArmor profile are original work published under the MIT License (see `LICENSE`).
