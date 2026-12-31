# 3.2.1 (2026-12-31)

## What’s changed

## ⬆️ Dependency updates

- ⬆️ Update pcre2 to version 10.49-r0 to fix security issues @[github-actions[bot]](https://github.com/apps/github-actions) ([#27](https://github.com/QLVR-IT/homeassistant-apps/pull/27))

# 3.2.0 (2026-12-31)

## What’s changed

## ✨ New features

- Add an AppArmor profile, which limits what the agent can read, write and run. Remote commands are limited by it too: they can only write to `/tmp` @Stefan-de-Wit ([#13](https://github.com/QLVR-IT/homeassistant-apps/pull/13))

# 3.1.0 (2026-12-24)

## What’s changed

## ✨ New features

- Monitor Home Assistant itself: availability, updates, stopped apps and problems @Stefan-de-Wit ([#5](https://github.com/QLVR-IT/homeassistant-apps/pull/5))
- Add a template for Zabbix 8.0, see the documentation @Stefan-de-Wit ([#5](https://github.com/QLVR-IT/homeassistant-apps/pull/5))

## 🐛 Bug fixes

- 🐛 Accept valid PSK secrets: version 3.0.0 rejected all of them @Stefan-de-Wit ([#5](https://github.com/QLVR-IT/homeassistant-apps/pull/5))

# 3.0.0 (2026-12-24)

## What’s changed

## 🚨 Breaking changes

- Update Zabbix Agent 2 to version 8.0.1 (LTS) @Stefan-de-Wit ([#3](https://github.com/QLVR-IT/homeassistant-apps/pull/3))
- Remote commands (`system.run`) are now disabled by default. Enable `allow_remote_commands` if you use them @Stefan-de-Wit ([#3](https://github.com/QLVR-IT/homeassistant-apps/pull/3))
- Remove access to the hardware, Docker API, D-Bus, host processes, Supervisor API and Home Assistant API. Docker and systemd items no longer work @Stefan-de-Wit ([#3](https://github.com/QLVR-IT/homeassistant-apps/pull/3))

## ✨ New features

- Encryption is optional: leave both PSK options empty to disable it @Stefan-de-Wit ([#3](https://github.com/QLVR-IT/homeassistant-apps/pull/3))
- Active checks are optional @Stefan-de-Wit ([#3](https://github.com/QLVR-IT/homeassistant-apps/pull/3))
- Dutch and English descriptions for all options @Stefan-de-Wit ([#3](https://github.com/QLVR-IT/homeassistant-apps/pull/3))

## 🚀 Enhancements

- Run the agent as an unprivileged user @Stefan-de-Wit ([#3](https://github.com/QLVR-IT/homeassistant-apps/pull/3))
- Validate the PSK at startup and hide it in the user interface @Stefan-de-Wit ([#3](https://github.com/QLVR-IT/homeassistant-apps/pull/3))
- Stop the app when the agent fails, so the Home Assistant watchdog can restart it @Stefan-de-Wit ([#3](https://github.com/QLVR-IT/homeassistant-apps/pull/3))

## 🧰 Maintenance

- Replace `build.yaml` with the Dockerfile, as required by current Supervisor versions @Stefan-de-Wit ([#3](https://github.com/QLVR-IT/homeassistant-apps/pull/3))

## ⬆️ Dependency updates

- ⬆️ Update ghcr.io/hassio-addons/base Docker tag to v22.0.0 @Stefan-de-Wit ([#3](https://github.com/QLVR-IT/homeassistant-apps/pull/3))

# 2.4.0 (2026-01-07)

## What’s changed

## ⬆️ Dependency updates

- ⬆️ Update ghcr.io/hassio-addons/base Docker tag to v19.0.0

# 2.3.0 (2025-10-16)

## What’s changed

## ⬆️ Dependency updates

- ⬆️ Update ghcr.io/hassio-addons/base Docker tag to v18.2.1

# 2.2.0 (2025-09-24)

## What’s changed

## ⬆️ Dependency updates

- ⬆️ Update Zabbix Agent 2 to version 7.4, from the official Alpine image

# 2.1.4 (2025-09-18)

## What’s changed

## 🚀 Enhancements

- Install Zabbix Agent 2 version 7.2 from the official Alpine image
- Base the app on the Home Assistant Community Add-on base image 18.1.1

# 2.0.0 (2025-05-23)

## What’s changed

## ✨ New features

- First version, based on the default Alpine image of Home Assistant
