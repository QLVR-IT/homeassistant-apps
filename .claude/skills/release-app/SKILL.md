---
name: release-app
description: Prepare a new version of an app in this repository by raising the version, writing the changelog and marking breaking versions. Use when a change to an app is ready for its pull request, or when Stefan asks for a release or version bump.
argument-hint: "[app folder]"
---

# Prepare a release

Merging to `main` publishes the version, so this prepares a pull request and never merges it. Skip pull requests from Dependabot: `release.yaml` handles those. It makes a new minor or major version of an image a minor release, and everything else a patch. Only step in when an update needs a major version: raise it by hand in that pull request, and the automation leaves it alone.

1. **Collect the changes** to this app: run `git fetch origin` and `git diff origin/main...HEAD -- <app folder>`. Also check whether `main` already raised the version in the meantime.
2. **Choose the version**, counting from the one on `main`:
   - major: users have to act, or something stops working, such as a removed or renamed option, a changed default or a new major version of the software with breaking changes
   - minor: new function, or a new minor or major base image
   - patch: fix or small update
3. **Raise `version`** in `config.yaml`, in quotes. One new version per pull request, not per commit.
4. **For a major version**, add it to `breaking_versions` and keep the older ones. Home Assistant then doesn't install it automatically.
5. **Write the changelog entry** at the top of `CHANGELOG.md`, in the style of the [community apps](https://github.com/hassio-addons/repository/blob/master/example/CHANGELOG.md). Unlike there, keep all older versions:

   ```markdown
   # 1.2.0 (YYYY-MM-DD)

   ## What’s changed

   ## ✨ New features

   - Describe the change @Stefan-de-Wit ([#12](https://github.com/QLVR-IT/homeassistant-apps/pull/12))
   ```

   Use these categories, in this order, and leave out empty ones: `🚨 Breaking changes`, `✨ New features`, `🐛 Bug fixes`, `🚀 Enhancements`, `🧰 Maintenance`, `📖 Documentation`, `🌎 Translations`, `⬆️ Dependency updates`. Start lines about bugs and dependencies with their emoji too.

   When users have to do something themselves, such as importing a changed template again, say so in the changelog.

   Write the version without brackets or a `v`. Home Assistant searches for `# 1.2.0` to show only what is new since the installed version. The number of the pull request is known after opening it, so add it in a second commit.

   Describe what the user notices, not how the code changed. With a breaking change, say what the user has to do.
6. **Check that existing settings keep working.** A new required option without a default stops the app from starting after the update. Clean up a removed option at startup, as described in the [options guide](https://contributors.home-assistant.io/apps/guides/options/).
7. **Compare the documentation** with the change: `DOCS.md`, `README.md` and every file in `translations/`.
8. **Compare the changed parts with the [guidelines](https://contributors.home-assistant.io/apps/)**. Report a deviation that was already there, but fix it separately.
9. **Run the commands from `CLAUDE.md`** and report the results in the pull request.

If a released version turns out to be broken, release a new, higher version with the fix or with the change reverted. Home Assistant doesn't offer a lower version as an update.
