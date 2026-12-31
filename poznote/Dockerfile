# Official Poznote build, only used as the source of the PHP code and its settings.
# Poznote needs PHP 8.5: keep the PHP packages below in line with this image.
# changelog: Poznote
FROM ghcr.io/timothepoznanski/poznote:7.9.0 AS poznote

# Official build of the MCP server, with its own Python. Its Alpine release has to
# match that of the base image below, and its version that of Poznote above.
# changelog: Poznote MCP server
FROM ghcr.io/timothepoznanski/poznote-mcp:7.9.0 AS mcp

FROM ghcr.io/hassio-addons/base:22.0.1

# A minimum version, because Alpine removes old ones: an exact version would break
# the build on the devices of users. packages.yaml raises it for security fixes.
# The PHP extensions are built together with php85 and always have its version.
# hadolint ignore=DL3018
RUN \
    apk add --no-cache \
        libbz2 \
        libffi \
        "nginx>=1.30.9-r0" \
        "php85>=8.5.14-r0" \
        php85-ctype \
        php85-curl \
        php85-dom \
        php85-fileinfo \
        php85-fpm \
        php85-iconv \
        php85-mbstring \
        php85-openssl \
        php85-pdo_sqlite \
        php85-posix \
        php85-session \
        php85-simplexml \
        php85-sodium \
        php85-sqlite3 \
        php85-tokenizer \
        php85-xml \
        php85-xmlreader \
        php85-xmlwriter \
        php85-zip \
        "sqlite-libs>=3.54.1-r2" \
        xz-libs \
    && adduser -S -D -H -h /var/www -s /sbin/nologin -u 82 -G www-data www-data \
    && rm -f /etc/nginx/http.d/* /etc/php85/php-fpm.d/*

# Owned by root, so that Poznote can't change its own code
COPY --from=poznote --chown=root:root /var/www/html /var/www/html
COPY --from=poznote /usr/local/bin/init.sh /usr/local/bin/poznote-init
COPY --from=poznote /etc/nginx/http.d/default.conf /etc/nginx/http.d/poznote.conf
COPY --from=poznote /usr/local/etc/php/php.ini /etc/php85/conf.d/99_poznote.ini
COPY --from=poznote /usr/local/etc/php-fpm.d/www.conf /etc/php85/php-fpm.d/poznote.conf
COPY --from=mcp /usr/local/bin/python3.12 /usr/local/bin/python3.12
COPY --from=mcp /usr/local/lib /usr/local/lib
COPY rootfs /

# Fail the build when the MCP server does not match the libraries of the base image
RUN POZNOTE_MCP_AUTH_TOKEN="test" /usr/local/bin/python3.12 -B -m poznote_mcp.server --help > /dev/null

# Change the settings of Poznote where this app differs: an unprivileged user, a
# port chosen at startup and errors in the log of the app. The checks fail the
# build when a new version of Poznote no longer has these lines.
RUN \
    sed -i 's|^    listen 80;$|    include /run/poznote/listen.conf;|' /etc/nginx/http.d/poznote.conf \
    && sed -i 's|unix:/run/php-fpm.sock|unix:/run/poznote/php-fpm.sock|' /etc/nginx/http.d/poznote.conf \
    && sed -i 's|^listen = .*|listen = /run/poznote/php-fpm.sock|' /etc/php85/php-fpm.d/poznote.conf \
    && sed -i -E '/^(user|group|listen\.owner|listen\.group) = /d' /etc/php85/php-fpm.d/poznote.conf \
    && sed -i '/^error_log = /d' /etc/php85/conf.d/99_poznote.ini \
    && grep -q 'include /run/poznote/listen.conf;' /etc/nginx/http.d/poznote.conf \
    && grep -q 'unix:/run/poznote/php-fpm.sock' /etc/nginx/http.d/poznote.conf \
    && ! grep -qE '^ *listen [0-9]' /etc/nginx/http.d/poznote.conf \
    && grep -q '^listen = /run/poznote/php-fpm.sock' /etc/php85/php-fpm.d/poznote.conf \
    && rm -rf /var/www/html/data \
    && ln -s /data/poznote /var/www/html/data \
    && chown -h www-data:www-data /var/www/html/data \
    && php-fpm85 --test --allow-to-run-as-root

HEALTHCHECK --start-period=2m --timeout=10s CMD ["/usr/lib/poznote/healthcheck"]

LABEL \
    org.opencontainers.image.title="Home Assistant App: Poznote" \
    org.opencontainers.image.description="Take notes, manage tasks and write documentation on your own server" \
    org.opencontainers.image.source="https://github.com/QLVR-IT/homeassistant-apps" \
    org.opencontainers.image.licenses="MIT"
