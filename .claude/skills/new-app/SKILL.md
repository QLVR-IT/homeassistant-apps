---
name: new-app
description: Add a new Home Assistant app (add-on) to this repository, from design to CI. Use when creating, scaffolding or porting an app, or when wrapping existing software or a Docker image as an app.
argument-hint: "[app name]"
---

# Add a new app

The [Home Assistant app guidelines](https://contributors.home-assistant.io/apps/) decide how an app is built. Use these examples next to them, and follow the guidelines where an example differs:

- [hassio-addons/app-example](https://github.com/hassio-addons/app-example): a complete, maintained app that the guidelines explain step by step in [Build a real app](https://contributors.home-assistant.io/apps/build-a-real-app/). Look here first for services, scripts, options and linting. Its release process is specific to that project. Keep its MIT notice when copying substantial parts.
- `zabbix-agent2/` in this repository: for our own style, tests and automatic updates. Don't copy its permissions, which are specific to that app.

## 1. Settle the design

Find out, and ask Stefan only what the issue and the upstream documentation don't answer:

- What does the app do, and does an existing app already do it well?
- Where does the software come from: an official image, an Alpine package or a release download? Does it support `amd64` and `aarch64`, and does its licence allow this use?
- Does it have a web interface? Then use ingress.
- Which data has to survive a restart or update?
- Which access does it really need?

Read these pages before writing files, plus the guide for anything special such as hardware or ingress:

- [Configuration](https://contributors.home-assistant.io/apps/reference/configuration/) and [options](https://contributors.home-assistant.io/apps/guides/options/)
- [Dockerfile](https://contributors.home-assistant.io/apps/guides/dockerfile/) and [S6 overlay](https://contributors.home-assistant.io/apps/guides/s6-overlay/)
- [Security](https://contributors.home-assistant.io/apps/guides/security/) and [security rating](https://contributors.home-assistant.io/apps/reference/security-rating/)
- [Presentation](https://contributors.home-assistant.io/apps/guides/presentation/)

Home Assistant silently ignores unknown keys, so a typo or an outdated key goes unnoticed.

## 2. Create the files

| File | Notes |
| --- | --- |
| `config.yaml` | `name`, `version`, `slug`, `description` and `arch` are required. Put the version in quotes. |
| `Dockerfile` | Exact versions in `FROM`, no `latest`. Must build on both architectures. No own `ENTRYPOINT`. |
| `rootfs/` | Services in `etc/s6-overlay/s6-rc.d/<service>/`, enabled by an empty file in `etc/s6-overlay/user-bundles.d/user/contents.d/`. |
| `translations/en.yaml`, `nl.yaml` | A name and description for every option, and for every port under `network`. |
| `README.md` | Introduction for the app store and GitHub, in the style described below. |
| `images/screenshot.png` | Shows what the app does, for the README. |
| `DOCS.md` | Installation, every option with an example, limitations, where to get help, the licence, and why the app needs any extra access. |
| `CHANGELOG.md` | Newest version on top, in the format from the `release-app` skill. |
| `icon.png`, `logo.png` | Icon 128 x 128, logo about 250 x 100. Ask Stefan for them; don't use a trademark without checking its terms. |
| `apparmor.txt` | Preferred. Contains one profile, named after the slug. Test it: a profile that is too strict breaks the app. |

Points to get right:

- **Slug**: choose it carefully, it can't change after the release.
- **Options**: validate them at startup and stop with a clear message. Optional ones end in `?` in `schema`.
- **Services**: scripts are executable, start with `#!/command/with-contenv bashio`, and start the program in the foreground with `exec`. Every service depends on `base`, directly or through another service. Put setup and option checks in a oneshot.
- **Data**: only `/data` and mapped folders survive an update. Exclude caches with `backup_exclude`, and use `backup: cold` for a database that can't be copied while it runs.
- **Ingress**: accept connections only from `172.30.32.2`, use relative URLs and don't ask for a login. See the [ingress guide](https://contributors.home-assistant.io/apps/guides/ingress/).
- **Failure**: add a `finish` script that stops the container when the program crashes and keeps the exit code of the first service that failed.
- **Licence**: only copy code from another project if its licence allows it, and keep its notice.

### README of the app

Follow `zabbix-agent2/README.md`, which has the style of the Home Assistant Community Apps. In this order:

1. Title `# Home Assistant App: <name>`.
2. Badges directly below it: version (read from `config.yaml` on `main`), project stage (the same as `stage` in `config.yaml`), license, CI, supported architectures and last commit. Keep the badges of one row on one line, or some viewers put them below each other.
3. One sentence that says what the app does.
4. A screenshot or other image that shows the result, with an alt text. Make it with invented data in a test environment: no real addresses, host names or data of clients. Keep it below 300 kB.
5. `## About`: what the software is, what the app adds and the link `:book: Read the full app documentation`.
6. `## Features`: only what the app really does.
7. `## Installation`: the button that adds the repository and a few short steps up to a working app. Add a subheading for what the user has to do outside Home Assistant, such as importing and updating a template. Leave all options and details to `DOCS.md`.
8. `## Support` and `## License`.

Use full URLs for links and images, because relative ones don't work in Home Assistant, and put them at the end of the file. No sponsor buttons or images, such as GitHub Sponsors or Patreon.

## 3. Add it to the automation

CI finds every folder with a `config.yaml` by itself. Run `.github/scripts/check-apps.sh` to see what is missing, and add:

- `.github/tests/<app>.sh <image> [AppArmor profile]`: a test that proves the app does its job, not only that it starts. `fake-supervisor.py` in the same folder answers for the Supervisor and takes the options of the app as JSON in `OPTIONS`. With an AppArmor profile, the test has to try to write `/etc/not-allowed` under the profile of the main process, because `check-apparmor-log.sh` uses that to prove that the profile works.
- `.github/dependabot.yml`: a `docker` entry of its own for the new folder, so that the app gets its own pull requests. Add an `ignore` rule if the software has to stay on a certain release.
- `Dockerfile`: a comment `# changelog: <name>` directly above a `FROM` gives that image a readable name in the changelog.
- `Dockerfile`: Alpine packages with a minimum version in quotes, `"<package>>=<version>"`. Only packages named like this are checked for security fixes, so also name libraries that matter and would otherwise come along as a dependency.

Also create the label for issues about the app, with the name of its folder, if it doesn't exist yet. `check-apps.sh` doesn't check this:

```bash
gh api repos/QLVR-IT/homeassistant-apps/labels -f name=<app> -f color=5319E7 -f description="<name> app"
```

`release.yaml` then turns updates of the images into new versions of the app.

## 4. Test and finish

1. Go through the guideline pages from step 1 again and compare them with the result. Report every deviation in the pull request.
2. Run the commands from `CLAUDE.md`. Build for the other architecture with `docker build --platform linux/arm64`, or leave that to GitHub Actions and say so.
3. Test a wrong configuration, a restart and a failing main process.
4. Add the app to the root `README.md`: a block under "Apps" with the version badge, which reads `config.yaml` on `main`, and the links to the documentation (with `:book:`) and changelog, and a row in the license table. Add to `CLAUDE.md` only what can't be learned from the code.
5. Ask Stefan to test it on a real Home Assistant before the merge: copy the folder to `local_apps` with the Samba or SSH app, then choose **Check for updates** in the app store. List in the pull request what to check, and which permissions the app has and why.
