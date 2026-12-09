ARG HERMES_IMAGE=nousresearch/hermes-agent:stable
FROM node:24-bookworm-slim AS osm
RUN npm install --prefix /opt/osint/npm --omit=dev --ignore-scripts osm-mcp@0.3.2

FROM ${HERMES_IMAGE}
COPY --from=osm /usr/local/bin/node /opt/osint/node
COPY --from=osm /opt/osint/npm /opt/osint/npm
RUN apt-get update && apt-get install -y --no-install-recommends libimage-exiftool-perl python3-venv \
    && rm -rf /var/lib/apt/lists/* \
    && /usr/bin/python3 -m venv /opt/osint/venv \
    && /opt/osint/venv/bin/pip install --no-cache-dir phonenumbers==9.0.45 gdeltdoc==1.12.0
COPY --chmod=755 osint/hermes-osint /usr/local/bin/hermes-osint

# Hermes seeds missing files from these paths and syncs bundled skills on boot.
COPY hermes/config.free.yaml /opt/hermes/cli-config.yaml.example
COPY hermes/SOUL.md /opt/hermes/docker/SOUL.md
COPY hermes/skills/super-hermes/ /opt/hermes/skills/super-hermes/

CMD ["gateway", "run"]
