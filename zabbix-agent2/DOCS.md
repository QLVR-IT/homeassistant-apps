# Home Assistant App: Zabbix Agent 2

## Installation

1. In Home Assistant, go to **Settings > Apps > App store**, open the menu in the
   top right corner and select **Repositories**.
2. Add `https://github.com/QLVR-IT/homeassistant-apps`.
3. Select **Zabbix Agent 2** and then **Install**. Home Assistant builds the app on
   your device, which can take a few minutes.

You need a Zabbix 8.0 server or proxy that can reach Home Assistant, or that Home
Assistant can reach.

## Setup

1. Generate a pre-shared key on any Linux machine:

   ```bash
   openssl rand -hex 32
   ```

2. Configure the app and start it:

   ```yaml
   server: 192.0.2.10
   serveractive: 192.0.2.10
   hostname: HomeAssistant
   tlspsk_identity: homeassistant
   tlspsk_secret: <the generated key>
   debug_level: 3
   allow_remote_commands: false
   ```

3. In Zabbix, go to **Data collection > Hosts** and create a host:
   - **Host name**: the same value as `hostname`, case sensitive.
   - **Templates**: `Linux by Zabbix agent` (passive) or
     `Linux by Zabbix agent active` (active). Do not link both.
   - **Interfaces**: an agent interface with the IP address of Home Assistant
     and port `10050`. Only needed for passive checks.
   - **Encryption**: select PSK for connections to and from the host, and enter
     the same identity and key.

Passive checks need TCP port 10050 open from Zabbix to Home Assistant. Active
checks need TCP port 10051 open from Home Assistant to Zabbix.

## Monitor Home Assistant itself

The app also reports whether Home Assistant responds, available updates for Home
Assistant, the operating system, the Supervisor and apps, apps that stopped
unexpectedly, and problems found by the Supervisor.

1. Download [zabbix-template.yaml](https://raw.githubusercontent.com/QLVR-IT/homeassistant-apps/main/zabbix-agent2/zabbix-template.yaml).
2. In Zabbix, go to **Data collection > Templates**, select **Import** and choose
   the file.
3. Link the template `Home Assistant by Zabbix agent active` to the host, next to
   the Linux template.

To update the template, import the newest file in the same way, with **Update
existing** and **Create new** selected. The changelog mentions when the template
changed.

This template uses active checks, so `serveractive` must be set. An app counts as
stopped unexpectedly if it failed, or if it is stopped while **Start on boot** is
enabled. Exclude apps with the macro `{$HA.APP.NOT_MATCHES}`.

The data is refreshed every minute. The app can only read information from the
Supervisor; it cannot change anything.

## Options

| Option | Required | Description |
| --- | --- | --- |
| `server` | yes | Addresses that may query the agent (passive checks) |
| `serveractive` | no | Address the agent sends data to (active checks) |
| `hostname` | yes | Host name as configured in Zabbix |
| `tlspsk_identity` | no | PSK identity |
| `tlspsk_secret` | no | PSK, 32 to 512 hexadecimal characters |
| `debug_level` | yes | Log level from 0 to 5, default 3 |
| `allow_remote_commands` | yes | Allow `system.run` items, default `false` |

Use an IP address if Home Assistant cannot resolve the DNS name of your server.
Without a PSK the connection is not encrypted.

## Limitations

- The agent runs in a container as an unprivileged user. It reports the CPU,
  memory, load and network interfaces of the host, but process items only cover
  the container itself.
- The `/` filesystem of the container is stored on the data disk of Home
  Assistant, so its usage reflects that disk.
- `system.sw.packages.get` and the speed of network interfaces are disabled.
- An AppArmor profile limits the agent. It cannot read the options of the app, and
  it can only write to `/tmp`. This also applies to commands started with
  `allow_remote_commands`.
- Docker, systemd and S.M.A.R.T. items are not available, because they would
  require elevated access to the host.

## Access

The app asks for two kinds of access that Home Assistant shows on the app page:

- **Host network** (`host_network`): the agent reports the network interfaces of
  the host, and accepts passive checks on TCP port 10050. Only the addresses in
  `server` may query it.
- **Supervisor API** (`hassio_api`): reads the state of Home Assistant, the
  Supervisor and apps. The app has the default role, which cannot change
  anything. The agent itself, which talks to the network, does not get the token
  for this API.

## Support

Ask questions and report bugs in the
[issues on GitHub](https://github.com/QLVR-IT/homeassistant-apps/issues). Include
the version of the app and its log, but remove addresses and host names first.
These issues are public.

## License

This app is available under the
[MIT License](https://github.com/QLVR-IT/homeassistant-apps/blob/main/LICENSE).
It contains Zabbix agent 2, which has its own license:
[AGPL-3.0](https://www.zabbix.com/license).
