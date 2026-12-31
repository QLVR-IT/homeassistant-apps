# Home Assistant App: Poznote

[![Version][version-shield]][changelog] ![Project stage][stage-shield] [![License][license-shield]][license]

[![CI][ci-shield]][ci] ![Supports aarch64][aarch64-shield] ![Supports amd64][amd64-shield] [![Last commit][commit-shield]][commits]

Take notes, manage tasks and write documentation on your own server.

![A note about the home network in Poznote, with a table and a task list][screenshot]

## About

[Poznote][poznote] is an open source app for notes and documentation. You write in
Markdown, organize notes in folders and workspaces, and find them back with search
and tags.

This app runs Poznote on your Home Assistant device. Your notes stay there, and are
part of the backups of Home Assistant.

[📖 Read the full app documentation][docs]

## Features

- Notes in Markdown with attachments, task lists, reminders, diagrams and drawings.
- Several users, each with their own notes, and optional two-factor authentication.
- Shares notes and folders with a link.
- Has a REST API, for example for automations.
- Optional MCP server, so AI assistants such as Claude, ChatGPT and VS Code can read
  and write your notes.
- Optional single sign-on with OpenID Connect (OIDC), for example with Authentik,
  Keycloak or Microsoft Entra ID.
- Asks you for a password before the first start, so the public default password of
  Poznote never works for the first administrator.
- Supports HTTPS with the certificate of Home Assistant.
- Runs as an unprivileged user with an AppArmor profile, and has no access to Home
  Assistant itself.
- Gets updates of Poznote and security fixes as new versions of the app.

Poznote opens in its own browser tab and has its own users. It can't be shown in
the sidebar of Home Assistant.

## Installation

[![Add repository to my Home Assistant][repository-shield]][repository]

1. Click the button above, or go to **Settings > Apps > App store**, open the menu
   in the top right corner, select **Repositories** and add
   `https://github.com/QLVR-IT/homeassistant-apps`.
2. Select **Poznote** in the app store and then **Install**. Home Assistant builds
   the app on your device, which can take a few minutes.
3. Choose a password under **Configuration** and start the app.
4. Select **Open web UI** and sign in as `admin_change_me` with that password.
   Poznote then lets you choose your own username.

The connection is not encrypted until you [turn on HTTPS][https].

### Move from Docker

Do you already run Poznote with Docker? Follow the guide to
[move your notes to this app][migration].

## Support

Got a question or found a bug? [Open an issue on GitHub][issues]. Issues are
public, so leave out passwords, addresses and the contents of your notes.

## License

This app is available under the [MIT License][license]. Poznote has its own
license, which is also the [MIT License][poznote-license].

[aarch64-shield]: https://img.shields.io/badge/aarch64-yes-green.svg
[amd64-shield]: https://img.shields.io/badge/amd64-yes-green.svg
[changelog]: https://github.com/QLVR-IT/homeassistant-apps/blob/main/poznote/CHANGELOG.md
[ci-shield]: https://github.com/QLVR-IT/homeassistant-apps/actions/workflows/ci.yaml/badge.svg?branch=main
[ci]: https://github.com/QLVR-IT/homeassistant-apps/actions/workflows/ci.yaml
[commit-shield]: https://img.shields.io/github/last-commit/QLVR-IT/homeassistant-apps?path=poznote
[commits]: https://github.com/QLVR-IT/homeassistant-apps/commits/main/poznote
[docs]: https://github.com/QLVR-IT/homeassistant-apps/blob/main/poznote/DOCS.md
[https]: https://github.com/QLVR-IT/homeassistant-apps/blob/main/poznote/DOCS.md#https
[issues]: https://github.com/QLVR-IT/homeassistant-apps/issues
[license-shield]: https://img.shields.io/badge/license-MIT-blue.svg
[license]: https://github.com/QLVR-IT/homeassistant-apps/blob/main/LICENSE
[migration]: https://github.com/QLVR-IT/homeassistant-apps/blob/main/poznote/MIGRATION.md
[poznote-license]: https://github.com/timothepoznanski/poznote/blob/main/LICENCE
[poznote]: https://poznote.com
[repository-shield]: https://img.shields.io/badge/Add%20repository%20to%20my-Home%20Assistant-41BDF5?logo=home-assistant&style=for-the-badge
[repository]: https://my.home-assistant.io/redirect/supervisor_add_addon_repository/?repository_url=https%3A%2F%2Fgithub.com%2FQLVR-IT%2Fhomeassistant-apps
[screenshot]: https://raw.githubusercontent.com/QLVR-IT/homeassistant-apps/main/poznote/images/screenshot.png
[stage-shield]: https://img.shields.io/badge/project%20stage-stable-brightgreen.svg
[version-shield]: https://img.shields.io/badge/dynamic/yaml?url=https%3A%2F%2Fraw.githubusercontent.com%2FQLVR-IT%2Fhomeassistant-apps%2Fmain%2Fpoznote%2Fconfig.yaml&query=%24.version&prefix=v&label=version&color=blue
