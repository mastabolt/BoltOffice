# SPDX-License-Identifier: MPL-2.0
# Keep the original engine, entrypoint, user, healthcheck and capabilities.
FROM collabora/code:26.04.5.2.1@sha256:c7415b963e32eb0986a562583f154d36d3d7a461e1ddfb660a95e87094328acb AS upstream
FROM ubuntu:24.04 AS branding
COPY --from=upstream /usr/share/coolwsd/browser/dist/ /tmp/stock-dist/
COPY docker/boltoffice/branding.css docker/boltoffice/branding.js /tmp/boltoffice/
RUN set -eu; \
    cd /tmp/stock-dist; \
    test -f branding.css; test -f branding.js; \
    mkdir -p /tmp/overlay; \
    for css in branding.css */branding.css; do \
      test -f "$css" || continue; \
      js="${css%.css}.js"; test -f "$js"; \
      test ! -e "$css.br"; test ! -e "$js.br"; \
      test ! -e "$css.gz"; test ! -e "$js.gz"; \
      mkdir -p "/tmp/overlay/$(dirname "$css")"; \
      { cat "$css"; printf '\n'; cat /tmp/boltoffice/branding.css; } > "/tmp/overlay/$css"; \
      { cat "$js"; printf '\n;\n'; cat /tmp/boltoffice/branding.js; } > "/tmp/overlay/$js"; \
    done; \
    test -s /tmp/overlay/branding.css; test -s /tmp/overlay/branding.js; \
    chmod -R a+rX /tmp/overlay
FROM upstream
COPY --from=branding /tmp/overlay/ /usr/share/coolwsd/browser/dist/
LABEL org.opencontainers.image.title="BoltOffice" \
      org.opencontainers.image.source="https://github.com/mastabolt/BoltOffice" \
      org.opencontainers.image.description="Pinned CODE engine with downstream BoltOffice toolbar branding"
