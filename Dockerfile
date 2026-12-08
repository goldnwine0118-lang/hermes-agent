FROM nousresearch/hermes-agent:stable

# Hermes seeds missing files from these paths and syncs bundled skills on boot.
COPY hermes/config.free.yaml /opt/hermes/cli-config.yaml.example
COPY hermes/SOUL.md /opt/hermes/docker/SOUL.md
COPY hermes/skills/super-hermes/ /opt/hermes/skills/super-hermes/

CMD ["gateway", "run"]
