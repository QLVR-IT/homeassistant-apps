# [3.2.0] - 2026-12-31

## New

- Add an AppArmor profile, which limits what the agent can read, write and run.
  Remote commands are limited by it too: they can only write to `/tmp`

# [3.1.0] - 2026-12-24

## New

- Monitor Home Assistant itself: availability, updates, stopped apps and problems
- Add a template for Zabbix 8.0, see the documentation

## Fix

- Accept valid PSK secrets: version 3.0.0 rejected all of them

# [3.0.0] - 2026-12-24

## Breaking changes

- Update Zabbix Agent 2 to version 8.0.1 (LTS)
- Remote commands (`system.run`) are now disabled by default. Enable
  `allow_remote_commands` if you use them
- Remove access to the hardware, Docker API, D-Bus, host processes, Supervisor
  API and Home Assistant API. Docker and systemd items no longer work

## New

- Run the agent as an unprivileged user
- Encryption is optional: leave both PSK options empty to disable it
- Validate the PSK at startup and hide it in the user interface
- Active checks are optional
- Dutch and English descriptions for all options

## Update

- Update to Home Assistant Community App: Base Image 22.0.0
- Replace `build.yaml` with the Dockerfile, as required by current Supervisor versions
- Stop the app when the agent fails, so the Home Assistant watchdog can restart it

# [2.4.0] - 2026-01-07

## Update

- Update to Home Assistant Community Add-on: Base Image 19.0.0

# [2.3.0] - 2025-10-16

## Update

- Update to Home Assistant Community Add-on: Base Image 18.2.1

# [2.2.0] - 2025-09-24

## Update

- Update Zabbix Agent2 to version 7.4 from official Zabbix Agent2 Apline image

# [2.1.4] - 2025-09-18

## Update

- Install Zabbix Agent2 version 7.2 from official Zabbix Agent2 Apline image
- All the rest based on Home Assistant Community Add-on: Base Image 18.1.1

# [2.0.0] - 2025-05-23

## New

- First version based on Home Assistant default Alpine image
