# AdGuardHome Sync — Home Assistant app
# BUILD_ARCH is supplied by the Home Assistant builder actions and by the
# Supervisor when it builds the app locally (aarch64 or amd64).
ARG BUILD_ARCH=amd64
FROM ghcr.io/hassio-addons/base/${BUILD_ARCH}:16.3.2

ARG BUILD_ARCH
# Version of bakito/adguardhome-sync embedded in the image (tracked by Renovate,
# released here only after a 7-day observation period).
ARG ADGUARDHOME_SYNC_VERSION="0.10.4"

LABEL \
  io.hass.type="addon" \
  io.hass.arch="${BUILD_ARCH}" \
  maintainer="SDR - Système Domotique Résilient" \
  org.opencontainers.image.title="AdGuardHome Sync" \
  org.opencontainers.image.description="Synchronize AdGuard Home configuration to replica instances" \
  org.opencontainers.image.licenses="MIT" \
  org.opencontainers.image.source="https://github.com/systemedomotiqueresilient/ha-apps"

# nginx (Ingress proxy and information page) and curl (origin probe)
RUN apk --no-cache add nginx curl \
    && mkdir -p /run/nginx

# adguardhome-sync binary for the target architecture
RUN \
  case "${BUILD_ARCH}" in \
    aarch64) ARCH="arm64" ;; \
    amd64)   ARCH="amd64" ;; \
    *)       echo "Unsupported architecture: ${BUILD_ARCH}" && exit 1 ;; \
  esac \
  && curl -fsSL \
    "https://github.com/bakito/adguardhome-sync/releases/download/v${ADGUARDHOME_SYNC_VERSION}/adguardhome-sync_${ADGUARDHOME_SYNC_VERSION}_linux_${ARCH}.tar.gz" \
    | tar -xz -C /usr/local/bin adguardhome-sync \
  && chmod +x /usr/local/bin/adguardhome-sync

COPY rootfs /
RUN chmod a+x \
    /etc/services.d/adguardhome-sync/run \
    /etc/services.d/nginx/run \
    /etc/services.d/origin-watchdog/run \
    /etc/services.d/replica-watchdog/run
