# Home Assistant App: Poznote

## Installation

1. In Home Assistant, go to **Settings > Apps > App store**, open the menu in the
   top right corner and select **Repositories**.
2. Add `https://github.com/QLVR-IT/homeassistant-apps`.
3. Select **Poznote** and then **Install**. Home Assistant builds the app on your
   device, which can take a few minutes.

## Setup

1. Choose a password of at least 8 characters under **Configuration**:

   ```yaml
   admin_password: <your password>
   ssl: false
   certfile: fullchain.pem
   keyfile: privkey.pem
   ```

2. Start the app and select **Open web UI**, or go to
   `http://homeassistant.local:8040`.
3. Sign in as `admin_change_me` with your password. Poznote welcomes you and lets
   you choose your language and your own username.

Everything else is in the settings of Poznote itself, such as users, reminders by
email and two-factor authentication. The
[documentation of Poznote](https://github.com/timothepoznanski/poznote#readme)
explains them.

### Add users

Administrators add users in Poznote under **Settings > Admin Tools > User
Management**. Give a new user a password right away: until then, Poznote accepts a
public default password for that account.

## Options

| Option | Required | Description |
| --- | --- | --- |
| `admin_password` | yes | First password of the administrator, at least 8 characters |
| `ssl` | yes | Use HTTPS, default `false` |
| `certfile` | yes | Certificate in the `ssl` folder, only used with `ssl` |
| `keyfile` | yes | Private key in the `ssl` folder, only used with `ssl` |

The app only uses `admin_password` while the first administrator has no password of
their own. After that, change your password in Poznote; changing the option then has
no effect.

You can change the port under **Network** in the configuration of the app.

## HTTPS

Without HTTPS, anyone on your network could read your password and notes. Browsers
also need it for some functions, such as reading notes offline, installing Poznote
as an app, notifications and dictation.

- **With a certificate of Home Assistant**, for example from the Let's Encrypt app:

  ```yaml
  ssl: true
  certfile: fullchain.pem
  keyfile: privkey.pem
  ```

  Restart the app after the certificate is renewed.
- **With a reverse proxy**: leave `ssl` off and forward to port 8040. Pass the
  headers `Host` and `X-Forwarded-Proto`.

Think twice before you make Poznote reachable from the internet. If you do, use
HTTPS, strong passwords and two-factor authentication.

## Backups

The notes, attachments and settings are part of every backup of Home Assistant that
includes this app. The app stops while the backup is made, so that the databases are
complete, and starts again after it.

Poznote can also export your notes, under **Settings > Backup / Export**. Use such an
export to move from another installation of Poznote to this app.

Removing the app and its data also removes your notes.

## Limitations

- Poznote can't be shown in the sidebar of Home Assistant (ingress), because it only
  works at the root of an address. It doesn't use the users of Home Assistant either.
- The MCP server of Poznote, for AI assistants, is separate software and not included.
- Settings that Poznote only reads from environment variables are not available. The
  most important are the client ID and secret for signing in with OIDC.
- Poznote can only write to its own data. For scheduled backups, use S3 or the backups
  of Home Assistant.

## Access

The app has no access to Home Assistant, the Supervisor or the host. It only asks for:

- **Port 8040**: the web interface and the API of Poznote.
- **The `ssl` folder**, read-only: the certificate for HTTPS. Poznote itself can't read
  this folder; the app gives it only the certificate and key that you chose.

An AppArmor profile limits the web server and PHP: they can only write to their own data
and temporary files, and can't read the options of the app.

## Support

Ask questions and report bugs about the app in the
[issues on GitHub](https://github.com/QLVR-IT/homeassistant-apps/issues). Include the
version of the app and its log, but remove addresses and names first. These issues are
public.

Report bugs in Poznote itself to
[Poznote](https://github.com/timothepoznanski/poznote/issues).

## License

This app is available under the
[MIT License](https://github.com/QLVR-IT/homeassistant-apps/blob/main/LICENSE). It
contains Poznote by Timothé Poznanski, also available under the
[MIT License](https://github.com/timothepoznanski/poznote/blob/main/LICENCE). The icon and
logo come from the same project.
