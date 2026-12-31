# QLVR-IT Home Assistant Apps

[![License: MIT][license-badge]](./LICENSE)

Apps (formerly add-ons) for [Home Assistant](https://www.home-assistant.io), maintained by QLVR-IT.

## Installation

[![Add repository to my Home Assistant][repository-badge]][repository-url]

Or add the repository [manually](https://www.home-assistant.io/common-tasks/os/apps/#adding-an-app-repository) with this URL:

```txt
https://github.com/QLVR-IT/homeassistant-apps
```

The apps then appear in the app store of Home Assistant.

## Apps

### [Zabbix Agent 2](./zabbix-agent2)

![Latest version][zabbix-agent2-version]

Monitor Home Assistant and the machine it runs on with Zabbix 8.0 LTS.

[:book: Documentation](./zabbix-agent2/DOCS.md) · [Changelog](./zabbix-agent2/CHANGELOG.md)

### [Poznote](./poznote)

![Latest version][poznote-version]

Take notes, manage tasks and write documentation on your own server.

[:book: Documentation](./poznote/DOCS.md) · [Changelog](./poznote/CHANGELOG.md)

## Support

Found a bug or have a question? [Open an issue](https://github.com/QLVR-IT/homeassistant-apps/issues). Issues are public, so leave out passwords, addresses and host names.

## License

The contents of this repository are available under the [MIT License](./LICENSE). The software that an app installs keeps its own license:

| App | Software | License |
| --- | --- | --- |
| Poznote | [Poznote](https://poznote.com) | [MIT](https://github.com/timothepoznanski/poznote/blob/main/LICENCE) |
| Zabbix Agent 2 | [Zabbix agent 2](https://www.zabbix.com) | [AGPL-3.0](https://www.zabbix.com/license) |

Product names and logos belong to their owners. This project is not affiliated with or endorsed by them.

[license-badge]: https://img.shields.io/badge/license-MIT-blue
[poznote-version]: https://img.shields.io/badge/dynamic/yaml?url=https%3A%2F%2Fraw.githubusercontent.com%2FQLVR-IT%2Fhomeassistant-apps%2Fmain%2Fpoznote%2Fconfig.yaml&query=%24.version&prefix=v&label=version&color=blue
[repository-badge]: https://img.shields.io/badge/Add%20repository%20to%20my-Home%20Assistant-41BDF5?logo=home-assistant&style=for-the-badge
[repository-url]: https://my.home-assistant.io/redirect/supervisor_add_addon_repository/?repository_url=https%3A%2F%2Fgithub.com%2FQLVR-IT%2Fhomeassistant-apps
[zabbix-agent2-version]: https://img.shields.io/badge/dynamic/yaml?url=https%3A%2F%2Fraw.githubusercontent.com%2FQLVR-IT%2Fhomeassistant-apps%2Fmain%2Fzabbix-agent2%2Fconfig.yaml&query=%24.version&prefix=v&label=version&color=blue
