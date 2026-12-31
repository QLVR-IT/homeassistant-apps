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
   mcp: false
   mcp_scope: write
   oidc: false
   oidc_only: false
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
| `mcp` | yes | Turn on the [MCP server](#ai-assistants-mcp), default `false` |
| `mcp_token` | no | Token for AI assistants, at least 32 characters |
| `mcp_public_url` | no | Public address of the MCP server, for signing in through Poznote |
| `mcp_scope` | yes | What assistants may do: `read`, `write` (default) or `admin` |
| `oidc` | yes | Turn on [signing in with OIDC](#single-sign-on-oidc), default `false` |
| `oidc_client_id` | no | Client ID from your identity provider, needed with `oidc` |
| `oidc_client_secret` | no | Client secret from your identity provider |
| `oidc_only` | yes | Don't allow signing in with a password, default `false` |

The app only uses `admin_password` while the first administrator has no password of
their own. After that, change your password in Poznote; changing the option then has
no effect.

You can change the ports under **Network** in the configuration of the app.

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

## AI assistants (MCP)

The MCP server lets AI assistants read and write your notes. It is off by default.
Choose one of these two ways to connect. The app doesn't start the MCP server without
one of them, because anyone on your network could then change your notes.

`mcp_scope` limits what every assistant can do:

- `read`: only read notes.
- `write`: also make changes that can be undone.
- `admin`: everything, also emptying the trash, sharing notes in public and changing
  settings.

### With a token

For assistants on your own network, such as Claude Code or VS Code.

1. Generate a token on any Linux machine:

   ```bash
   openssl rand -hex 32
   ```

2. Configure the app and restart it:

   ```yaml
   mcp: true
   mcp_token: <the generated token>
   mcp_scope: write
   ```

3. Add the address `http://homeassistant.local:8045/mcp` to your assistant, or `https`
   when `ssl` is on. It has to send the token in a header. For Claude Code:

   ```bash
   claude mcp add --transport http poznote http://homeassistant.local:8045/mcp \
     --header "Authorization: Bearer <the generated token>"
   ```

Everyone with this token can reach the notes of **all** users of Poznote. Without a
choice, an assistant uses the notes of the first administrator. Keep the token secret,
and use HTTPS if you don't trust everyone on your network.

### By signing in through Poznote

For chat apps on the internet, such as Claude and ChatGPT, and for several users.
Everyone signs in to Poznote and gives the assistant access to only their own notes.

1. Make both Poznote (port 8040) and the MCP server (port 8045) reachable from the
   internet with HTTPS, for example with a reverse proxy. Both need an address of their
   own, such as `notes.example.com` and `mcp.example.com`.
2. Configure the app and restart it:

   ```yaml
   mcp: true
   mcp_public_url: https://mcp.example.com
   mcp_scope: write
   ```

3. In Poznote, go to **Settings > Admin Tools > Admin Webhooks** and enter the public
   address of Poznote as **Instance URL**.
4. Add `https://mcp.example.com/mcp` as a connector in the chat app. Leave the client ID
   and secret empty.

With `mcp_public_url`, the app ignores `mcp_token`. You can disconnect assistants in
Poznote, under **Settings > My Account > Connected apps**.

## Single sign-on (OIDC)

Users can sign in with an identity provider that supports OpenID Connect. This needs
HTTPS, see above.

1. Create an application at your identity provider, with these addresses. Replace the
   first part with the address that you use for Poznote, including the port if there is
   one:
   - Redirect URI: `https://notes.example.com/oidc_callback.php`
   - Redirect URI after signing out: `https://notes.example.com/login.php`
2. Configure the app with the values from your identity provider and restart it:

   ```yaml
   oidc: true
   oidc_client_id: <client ID>
   oidc_client_secret: <client secret>
   oidc_only: false
   ```

3. Sign in to Poznote with your password, go to **Settings > Admin Tools > OIDC / SSO**,
   turn OIDC on and enter the **Issuer URL** of your identity provider. Here you also
   choose who may sign in, and whether Poznote creates new users by itself.
4. To use an existing account, give it the same email address as at the identity
   provider, under **Settings > Admin Tools > User Management**.

Only turn on `oidc_only` when signing in with OIDC works for an administrator. If the
identity provider fails later, turn it off again and sign in with your password.

## Backups

The notes, attachments and settings are part of every backup of Home Assistant that
includes this app. The app stops while the backup is made, so that the databases are
complete, and starts again after it.

Poznote can also make a backup file of your notes, under **Settings > Backup &
restore**. To move from Poznote in Docker to this app, follow the
[migration guide](https://github.com/QLVR-IT/homeassistant-apps/blob/main/poznote/MIGRATION.md).

Removing the app and its data also removes your notes.

## Limitations

- Poznote can't be shown in the sidebar of Home Assistant (ingress), because it only
  works at the root of an address. It doesn't use the users of Home Assistant either.
- The MCP server doesn't accept tokens of your own identity provider.
- Poznote can only write to its own data. For scheduled backups, use S3 or the backups
  of Home Assistant.

## Access

The app has no access to Home Assistant, the Supervisor or the host. It only asks for:

- **Port 8040**: the web interface and the API of Poznote.
- **Port 8045**: the MCP server. Nothing listens on this port while `mcp` is off.
- **The `ssl` folder**, read-only: the certificate for HTTPS. Poznote itself can't read
  this folder; the app gives it only the certificate and key that you chose.

An AppArmor profile limits the web server, PHP and the MCP server: they can only write to their own data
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
