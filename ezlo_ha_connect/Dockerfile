# Ezlo HA Connect, built by Home Assistant's Supervisor on the Home Assistant
# machine (no image is published).
#
# QuicHarc isn't kept in this repository: the build downloads the pinned
# release from Ezlo's public QuicHarc repository and checks every file against
# SHA256SUMS. A file that differs, is missing or is extra fails the build, so
# the app can only ever install exactly that release.
# scripts/pin-quicharc.sh sets QUICHARC_VERSION and SHA256SUMS together.

# Alpine 3.22, pinned to its multi-arch index so the base can't change under us.
FROM alpine:3.22@sha256:49340b346798875b5592e5d420241f2f9cfba5f47e62ebb1446a1b34734e898f

ARG QUICHARC_VERSION=0.2.43
ARG QUICHARC_SOURCE=https://github.com/ezloteam/homeassistant-quicharc/archive/refs/tags

COPY SHA256SUMS install.sh /opt/ezlo-ha-connect/
RUN set -eu; \
    cd /tmp; \
    wget -q -O quicharc.tar.gz "$QUICHARC_SOURCE/v$QUICHARC_VERSION.tar.gz"; \
    mkdir release; \
    tar -xzf quicharc.tar.gz -C release; \
    mv release/*/custom_components/quicharc /opt/ezlo-ha-connect/quicharc; \
    rm -rf release quicharc.tar.gz; \
    cd /opt/ezlo-ha-connect/quicharc; \
    sha256sum -c -s ../SHA256SUMS; \
    test "$(find . -type f | wc -l)" -eq "$(wc -l < ../SHA256SUMS)"; \
    chmod 0755 /opt/ezlo-ha-connect/install.sh

CMD ["/opt/ezlo-ha-connect/install.sh"]
