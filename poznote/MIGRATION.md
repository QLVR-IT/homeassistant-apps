# Move from Docker to the Poznote app

This guide moves your notes from Poznote in Docker to the Poznote app for Home
Assistant. You make a backup file of every user and restore it in the app. Your old
installation doesn't change, so you can always go back to it.

## What moves

| Moves with the backup | You set up again |
| --- | --- |
| Notes, task lists and drawings | Users, their passwords and two-factor authentication |
| Attachments | Settings under **Settings > Admin Tools** |
| Workspaces, folders and tags | Settings from the `.env` file, such as OIDC and MCP |
| The trash | Workspaces shared with other users |
| Links to shared notes, with their password | Webhooks, app passwords and connected AI assistants |
| Personal settings | Git token and AI keys |
| | Background images, and your own fonts and CSS |

These things change or don't move:

- **Earlier revisions of notes stay behind.** You only get the current version. Copy
  an old revision that you still need to a note first.
- **Rich text notes from Poznote 6 or older become Markdown.** Complex formatting can
  look different.
- Poznote can't show the password of an existing shared link anymore. The password
  itself keeps working.

## Before you start

1. Install the app, choose a password and start it. See the
   [installation][installation].
2. Compare the versions of Poznote in both installations, under **Settings > About**.
   The app must have the same version or a newer one. If your Docker installation is
   newer, wait for an update of the app.
3. Ask everyone to stop using the old installation. Changes that they make after the
   backup don't move.
4. Make a copy of the whole old installation. Go to the folder with
   `docker-compose.yml` and run:

   ```bash
   docker compose stop
   sudo tar -czf poznote-full-backup.tar.gz data .env
   docker compose start
   ```

   Keep this file in a safe place: it contains all notes and secrets.

## 1. Make a backup of every user

In the **old** installation:

1. Sign in as an administrator.
2. Go to **Settings > Backup & restore** and select **Backup to a Poznote ZIP file**.
3. Choose a user under **Select user profile**.
4. Select **Create complete backup (ZIP)** and wait for the download. Don't use
   **Structured Export**, because the app can't restore everything from it.
5. Repeat this for every user, and remember which file belongs to whom.

## 2. Create the users

Skip this step if you are the only user.

In the **app**, go to **Settings > Admin Tools > User Management** and add every user.
Give each of them a password right away: until then, Poznote accepts a public default
password for that account.

If you use OIDC, also give every user the same email address as at the identity
provider.

## 3. Restore the backups

> **Warning:** restoring replaces all notes of that user in the app. Only do this
> with a user that has no notes in the app that you want to keep.

Every user restores their own file, or you do it for them with their password. In the
**app**:

1. Sign in as the user. Skip the welcome page if you see it.
2. Go to **Settings > Backup & restore** and select **Restore from a Poznote ZIP
   backup**.
3. Choose the file of this user, select **Start complete restore (Standard)** and
   confirm it.
4. Wait for **Restore completed successfully**. It shows how many notes and
   attachments were restored.

## 4. Move the settings

Settings from the `.env` file become options of the app:

| In `.env` | Option of the app |
| --- | --- |
| `HTTP_WEB_PORT`, `POZNOTE_MCP_PORT` | The ports under **Network** |
| `POZNOTE_OIDC_CLIENT_ID` | `oidc` and `oidc_client_id` |
| `POZNOTE_OIDC_CLIENT_SECRET` | `oidc_client_secret` |
| `POZNOTE_OIDC_DISABLE_NORMAL_LOGIN` | `oidc_only` |
| `POZNOTE_MCP_AUTH_TOKEN` | `mcp` and `mcp_token` |
| `POZNOTE_MCP_PUBLIC_URL` | `mcp` and `mcp_public_url` |
| `POZNOTE_MCP_SCOPE` | `mcp_scope` |

The app doesn't have the other settings. The [documentation][docs] explains the
options, and the settings for OIDC that you make in Poznote itself. Leave `oidc_only`
off until signing in with OIDC works.

## 5. Move the address

Links to shared notes, browsers, phones and AI assistants still use the old address.

- **You have your own address**, such as `notes.example.com`: let your reverse proxy
  forward it to port 8040 of Home Assistant, and the address of the MCP server to
  port 8045. The links that you shared then keep working.
- **You used the address of the old server**: the address changes. Share your links
  again, and change the address in your bookmarks, browser extension and AI
  assistants. With OIDC, also change the redirect URIs at your identity provider.

Everyone has to sign in again, and connect AI assistants that sign in through Poznote
again.

## 6. Check and clean up

1. Open a few notes of every user, with attachments and drawings, and a shared link.
2. Make a backup of the app in Home Assistant.
3. Stop the old installation with `docker compose stop`. Don't delete it yet: keep the
   `data` folder until you are sure that nothing is missing.

## If something goes wrong

- **The restore stops with an error**: read the message. Poznote checks the file
  before it replaces anything. Try again with a new backup file.
- **You restored the wrong file**: restore the right one for the same user. It replaces
  everything again.
- **Notes are missing**: start the old installation again with `docker compose start`
  and make a new backup.

Still stuck? [Open an issue on GitHub][issues]. Issues are public, so leave out
passwords, addresses and the contents of your notes.

[docs]: https://github.com/QLVR-IT/homeassistant-apps/blob/main/poznote/DOCS.md
[installation]: https://github.com/QLVR-IT/homeassistant-apps/blob/main/poznote/README.md#installation
[issues]: https://github.com/QLVR-IT/homeassistant-apps/issues
