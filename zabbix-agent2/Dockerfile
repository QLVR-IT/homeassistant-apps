# Official Zabbix agent 2 build, only used as the source of the binary.
# Keep its Alpine release in line with that of the base image below.
# changelog: Zabbix Agent 2
FROM zabbix/zabbix-agent2:alpine-8.0.1 AS zabbix

FROM ghcr.io/hassio-addons/base:22.0.0

# A minimum version, because Alpine removes old ones: an exact version would break
# the build on the devices of users. packages.yaml raises it for security fixes.
RUN \
    apk add --no-cache \
        "ca-certificates>=20261020-r0" \
        "pcre2>=10.46-r0" \
    && addgroup -S zabbix \
    && adduser -S -D -H -h /var/lib/zabbix -s /sbin/nologin -G zabbix zabbix \
    && mkdir -p /etc/zabbix

COPY --from=zabbix /usr/sbin/zabbix_agent2 /usr/sbin/zabbix_agent2

# Fail the build when the binary does not match the libraries of the base image
RUN /usr/sbin/zabbix_agent2 --version

COPY rootfs /

LABEL \
    org.opencontainers.image.title="Home Assistant App: Zabbix Agent 2" \
    org.opencontainers.image.description="Monitor your Home Assistant host with Zabbix" \
    org.opencontainers.image.source="https://github.com/QLVR-IT/homeassistant-apps"
