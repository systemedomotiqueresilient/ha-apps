# SDR — Home Assistant apps

Home Assistant apps (formerly add-ons) published by **SDR – Système Domotique Résilient**: local-first home automation, no cloud dependency, nothing imposed.

> **Experimental.** These apps are personal projects, tested on my own installations before publication. They are shown in the Home Assistant app store only when **Advanced mode** is enabled in your user profile. Test them carefully before relying on them.

## Add this repository

[![Add repository to my Home Assistant](https://my.home-assistant.io/badges/supervisor_add_addon_repository.svg)](https://my.home-assistant.io/redirect/supervisor_add_addon_repository/?repository_url=https%3A%2F%2Fgithub.com%2Fsystemedomotiqueresilient%2Fha-apps)

Or by hand: **Settings → Apps → App store → ⋮ → Repositories**, then add:

```
https://github.com/systemedomotiqueresilient/ha-apps
```

## Apps

### [AdGuardHome Sync](./adguardhome-sync)

![aarch64](https://img.shields.io/badge/aarch64-yes-green.svg) ![amd64](https://img.shields.io/badge/amd64-yes-green.svg) ![Experimental](https://img.shields.io/badge/stage-experimental-orange.svg) ![Security rating 8](https://img.shields.io/badge/security%20rating-8-green.svg)

Keeps several [AdGuard Home](https://github.com/AdguardTeam/AdGuardHome) instances in sync: the configuration of a main instance (origin) is copied to your replicas. Runs [bakito/adguardhome-sync](https://github.com/bakito/adguardhome-sync), with an origin watchdog that pauses the sync while the origin is unavailable, and a replica watch that alerts you when a replica stops answering.

## Update policy

Each app embeds third-party software. To avoid shipping a fresh bug to everyone, **a new upstream version is integrated only after a 7-day observation period** following its release (tracked automatically by Renovate). Security fixes, or fixes for problems that directly affect users of these apps, may be integrated sooner; the app changelog says so.

## En français

Applications Home Assistant du projet **SDR – Système Domotique Résilient**. Ajoute le dépôt ci-dessus dans **Paramètres → Applications → Boutique → ⋮ → Dépôts**. Les options des applications sont traduites en français ; la documentation détaillée est en anglais. Ces applications sont expérimentales : teste-les d'abord sur une instance non essentielle. Les issues sont bienvenues ; les pull requests seulement après l'accord explicite du mainteneur dans une issue (voir [CONTRIBUTING.md](CONTRIBUTING.md)).

## Contributing

Issues are welcome. Pull requests only after the maintainer's explicit approval in an issue: see [CONTRIBUTING.md](CONTRIBUTING.md).

## License

MIT — see [LICENSE](LICENSE). Third-party software keeps its own license: see [CREDITS.md](CREDITS.md).
