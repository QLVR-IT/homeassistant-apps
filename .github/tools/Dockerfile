# All tools and images that CI uses, so that Dependabot can update them. The
# final stage contains the linters, the other stages are used by the tests.

FROM koalaman/shellcheck:v0.12.0 AS shellcheck
FROM hadolint/hadolint:v2.20.0 AS hadolint
FROM ghcr.io/zizmorcore/zizmor:1.34.0 AS zizmor

# Same release as the agent
FROM zabbix/zabbix-server-pgsql:alpine-8.0.1 AS zabbix

# Identity provider to test signing in with OIDC
FROM ghcr.io/navikt/mock-oauth2-server:2.1.10 AS oidc

FROM python:3.15.3-slim AS python

FROM python AS lint
# hadolint ignore=DL3008
RUN apt-get update \
    && apt-get install --yes --no-install-recommends git \
    && rm -rf /var/lib/apt/lists/* \
    && git config --system --add safe.directory /repo
COPY --from=shellcheck /bin/shellcheck /usr/local/bin/
COPY --from=hadolint /bin/hadolint /usr/local/bin/
COPY --from=zizmor /usr/bin/zizmor /usr/local/bin/
COPY requirements.txt lint.sh /opt/lint/
RUN pip install --no-cache-dir --requirement /opt/lint/requirements.txt
WORKDIR /repo
CMD ["/opt/lint/lint.sh"]
