# QLVR-IT Home Assistant-apps

Een verzameling apps (voorheen add-ons) voor Home Assistant.

[![Voeg deze repository toe aan Home Assistant.](https://my.home-assistant.io/badges/supervisor_add_addon_repository.svg)](https://my.home-assistant.io/redirect/supervisor_add_addon_repository/?repository_url=https%3A%2F%2Fgithub.com%2FQLVR-IT%2Fhomeassistant-apps)

## Apps

### [Zabbix Agent 2](./zabbix-agent2)

Monitor je Home Assistant-host met Zabbix 8.0 LTS.

## Een nieuwe versie uitbrengen

1. Verhoog `version` in `config.yaml` van de app.
2. Beschrijf de wijzigingen in `CHANGELOG.md`.
3. Merge naar `main`. GitHub Actions bouwt en publiceert dan de image.

Een versie die al gepubliceerd is, wordt niet overschreven.
