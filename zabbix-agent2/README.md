# Home Assistant App: Zabbix Agent 2

[![Version][version-shield]][changelog] ![Project stage][stage-shield] [![License][license-shield]][license]

[![CI][ci-shield]][ci] ![Supports aarch64][aarch64-shield] ![Supports amd64][amd64-shield] [![Last commit][commit-shield]][commits]

Monitor your Home Assistant host with Zabbix 8.0 LTS.

![Zabbix dashboard with the state, version, load and problems of Home Assistant][screenshot]

## About

[Zabbix][zabbix] is an open source monitoring platform. This app runs the
official Zabbix agent 2 on your Home Assistant host and reports to your own
Zabbix server or proxy.

You see how the machine is doing, and also whether Home Assistant itself responds,
needs an update or has an app that stopped.

[:book: Read the full app documentation][docs]

## Features

- Reports the CPU, memory, disk and network usage of the host, with the Linux
  templates that come with Zabbix.
- Monitors Home Assistant itself with the [included template][template]:
  availability, updates, apps that stopped unexpectedly and problems found by the
  Supervisor.
- Supports passive and active checks.
- Can encrypt the connection with a pre-shared key (PSK).
- Runs as an unprivileged user with an AppArmor profile. It can read the state of
  Home Assistant, but not change it.
- Gets updates of the agent and security fixes as new versions of the app.

You need a Zabbix 8.0 server or proxy; this app does not contain one.

## Support

Got a question or found a bug? [Open an issue on GitHub][issues]. Issues are
public, so leave out passwords, addresses and host names.

## License

This app is available under the [MIT License][license]. Zabbix agent 2 has its own
license: [AGPL-3.0][zabbix-license].

[aarch64-shield]: https://img.shields.io/badge/aarch64-yes-green.svg
[amd64-shield]: https://img.shields.io/badge/amd64-yes-green.svg
[changelog]: https://github.com/QLVR-IT/homeassistant-apps/blob/main/zabbix-agent2/CHANGELOG.md
[ci-shield]: https://github.com/QLVR-IT/homeassistant-apps/actions/workflows/ci.yaml/badge.svg?branch=main
[ci]: https://github.com/QLVR-IT/homeassistant-apps/actions/workflows/ci.yaml
[commit-shield]: https://img.shields.io/github/last-commit/QLVR-IT/homeassistant-apps?path=zabbix-agent2
[commits]: https://github.com/QLVR-IT/homeassistant-apps/commits/main/zabbix-agent2
[docs]: https://github.com/QLVR-IT/homeassistant-apps/blob/main/zabbix-agent2/DOCS.md
[issues]: https://github.com/QLVR-IT/homeassistant-apps/issues
[license-shield]: https://img.shields.io/badge/license-MIT-blue.svg
[license]: https://github.com/QLVR-IT/homeassistant-apps/blob/main/LICENSE
[screenshot]: https://raw.githubusercontent.com/QLVR-IT/homeassistant-apps/main/zabbix-agent2/images/screenshot.png
[stage-shield]: https://img.shields.io/badge/project%20stage-stable-brightgreen.svg
[template]: https://github.com/QLVR-IT/homeassistant-apps/blob/main/zabbix-agent2/DOCS.md#monitor-home-assistant-itself
[version-shield]: https://img.shields.io/badge/dynamic/yaml?url=https%3A%2F%2Fraw.githubusercontent.com%2FQLVR-IT%2Fhomeassistant-apps%2Fmain%2Fzabbix-agent2%2Fconfig.yaml&query=%24.version&prefix=v&label=version&color=blue
[zabbix-license]: https://www.zabbix.com/license
[zabbix]: https://www.zabbix.com
