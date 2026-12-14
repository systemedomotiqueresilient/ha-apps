# AdGuardHome Sync — Documentation

> **Experimental app.** This is a personal project, published as is. Test it on one replica before trusting it with all your DNS servers.

This app runs [adguardhome-sync](https://github.com/bakito/adguardhome-sync) (by bakito) inside Home Assistant. It copies the configuration of a main AdGuard Home instance (the **origin**) to one or more other instances (the **replicas**): filter lists, DNS rewrites, DNS settings, clients, blocked services, DHCP, and more.

## Requirements

- A working AdGuard Home **origin** instance.
- At least one AdGuard Home **replica** instance.
- Both must have completed their initial setup wizard (unless `auto_setup` is enabled).
- The app reaches the instances over HTTP(S) from Home Assistant: their web interface port must be reachable from your Home Assistant host.

---

## Configuration

### General

| Option | Type | Default | Description |
|---|---|---|---|
| `log_level` | list | `info` | Log verbosity: `debug`, `info`, `warn`, `error`. `debug` also shows every origin check made by the watchdog |
| `run_sync_on_startup` | bool | `true` | Run a sync as soon as the app starts |
| `sync_interval` | list | `every_hour` | How often the sync runs (see below) |
| `continue_on_error` | bool | `false` | Keep syncing the other replicas when one of them fails |
| `http_client_timeout` | integer (s) | `60` | Maximum duration of a request to the origin or a replica (5 to 3600 s). Prevents a sync from hanging for hours on an instance that stopped answering |
| `admin_notify_target` | text | *(empty)* | Optional. Phone to notify when the sync pauses and resumes: a `notify.xxx` entity or a `notify.mobile_app_xxx` service. See "Notifications" |
| `print_config_only` | bool | `false` | Debug mode: print the generated configuration and do not sync |

### Sync interval (`sync_interval`)

| Value | Frequency |
|---|---|
| `every_15min` | Every 15 minutes |
| `every_30min` | Every 30 minutes |
| `every_hour` | Every hour *(default)* |
| `every_2hours` | Every 2 hours |
| `every_6hours` | Every 6 hours |
| `every_12hours` | Every 12 hours |
| `every_day` | Once a day (midnight) |
| `disabled` | No scheduled sync (manual sync from the web UI only) |

### Origin watchdog (`watchdog`)

| Option | Type | Default | Description |
|---|---|---|---|
| `watchdog.enabled` | bool | `true` | Pause the sync automatically while the origin is unavailable |
| `watchdog.failures_before_pause` | integer | `5` | Consecutive failed checks (one per minute) before pausing |
| `watchdog.successes_before_resume` | integer | `2` | Consecutive successful checks before resuming |
| `watchdog.resume_check_minutes` | integer | `5` | Minutes between two checks during a pause |

### Origin (`origin`)

| Option | Type | Description |
|---|---|---|
| `origin.url` | URL | **Required.** URL of the origin instance, e.g. `http://192.0.2.10:3000` |
| `origin.username` | text | Username |
| `origin.password` | password | Password |
| `origin.insecure_skip_verify` | bool | Skip TLS certificate verification |
| `origin.auto_setup` | bool | Run the AdGuard Home setup wizard automatically if needed |

Use the IP address of the instance rather than a host name: if DNS is broken, the app must still reach your instances.

### Replicas (`replicas`)

A list of instances to keep in sync. Each entry accepts the same fields as `origin` (`url` is required).

### Web interface

| Option | Type | Default | Description |
|---|---|---|---|
| `api_dark_mode` | bool | `true` | Dark theme for the web interface |

The adguardhome-sync dashboard opens from the Home Assistant sidebar (Ingress), behind Home Assistant authentication. Direct access on port 8080 is **off by default**, because that port has no authentication: anyone on your network could trigger a sync. Enable it in the **Network** section of the app configuration only if you need it.

### What is synced

| Option | Default | Description |
|---|---|---|
| `sync_general_settings` | `true` | General settings |
| `sync_filters` | `true` | Filter lists |
| `sync_services` | `true` | Blocked services |
| `sync_client_settings` | `true` | Client settings |
| `sync_query_log_config` | `true` | Query log settings |
| `sync_stats_config` | `true` | Statistics settings |
| `sync_dns_server_config` | `true` | DNS server settings |
| `sync_dns_access_lists` | `true` | DNS access lists |
| `sync_dns_rewrites` | `true` | DNS rewrites |
| `sync_dhcp_server_config` | `true` | DHCP server settings |
| `sync_dhcp_static_leases` | `true` | Static DHCP leases |
| `sync_theme` | `true` | Web interface theme |
| `sync_tls_config` | `false` | TLS settings. Off by default: certificates usually differ between instances, and this would overwrite them |

---

## Automatic pause when the origin is unavailable

A watchdog checks the origin every minute. The origin counts as available only if its web interface answers **and** its DNS server is running: after a restart, AdGuard Home can take a long time to load large filter lists, and the web interface answers before DNS does.

- **Pause**: after 5 consecutive failures (configurable), the sync stops. Replicas are not touched: they keep their last configuration and keep answering your network.
- **Start-up**: if the origin is unavailable when the app starts (3 attempts, 10 s apart), the app starts directly in pause.
- **Resume**: after 2 consecutive successes, 5 minutes apart (configurable), the sync restarts on its own, with an immediate full sync.
- **Web interface**: during a pause, an information page explains why (origin unreachable, credentials rejected, DNS not running) instead of a 502 error.

To disable the watchdog, turn off `watchdog.enabled`.

### Notifications and events

- A **persistent notification** appears in Home Assistant when the sync pauses, and is dismissed when it resumes.
- A **phone notification** is sent at the start and at the end of a pause:
  - to `admin_notify_target` if it is set;
  - otherwise, the app looks for the "admin phone" sensor shared by the author's other integrations (Système Domotique Résilient), read-only. If they point to different phones, nothing is sent and the log asks you to fill in `admin_notify_target`;
  - with neither, only the persistent notification is created.
- One outage is notified **only once**, even if the app restarts while it lasts.
- If Home Assistant takes more than 30 seconds to confirm a phone notification, the log says "slow": the notification usually arrives anyway, a little late.
- Two Home Assistant **events** can be used in your automations: `adguardhome_sync_paused` (with `reason`: `unreachable`, `auth`, `dns_not_running`…) and `adguardhome_sync_resumed`.

Log messages are currently written in French; notifications follow the language of your Home Assistant (English or French).

---

## Debug mode (`print_config_only`)

Prints the configuration generated for adguardhome-sync once, **without syncing**, to check that your options are passed correctly. Passwords, tokens and cookies are masked in the output. The watchdog and the web interface do not run in this mode: turn the option off and restart the app to sync again.

---

## Using the Home Assistant AdGuard Home app as a replica

1. In the AdGuard Home app configuration, open the **Network** section and expose the web interface port (e.g. `3001`).
2. Use `http://<your-home-assistant-ip>:3001` as the replica URL.
3. This port is protected by Home Assistant authentication: enter a **Home Assistant** username and password.
   - Use a dedicated Home Assistant user **without two-factor authentication**.
   - If IP banning is enabled in Home Assistant, repeated failures can ban the address of the sync: check `ip_bans.yaml` and the Home Assistant log.
   - Do not set a cookie for this replica: it would take precedence over the username and password.

   Source: the adguardhome-sync maintainer's answer in bakito/adguardhome-sync#984.

---

## Security

- Security rating **8/8**: strict AppArmor profile, Ingress, no host network, default Supervisor API role.
- `homeassistant_api` is only used to send notifications and events, and to read the "admin phone" sensors (read-only).
- Passwords are passed to adguardhome-sync through environment variables and to the origin probe through standard input: they never appear in the process list.

## Support

This app is a personal project: issues are welcome on the [GitHub repository](https://github.com/systemedomotiqueresilient/ha-apps/issues), with no guaranteed response time. Problems with adguardhome-sync itself belong to the [upstream project](https://github.com/bakito/adguardhome-sync); please check first that they also happen outside this app.
