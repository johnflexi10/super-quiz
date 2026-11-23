FROM heroiclabs/nakama:3.22.0

COPY local.yml /nakama/data/local.yml
COPY modules /nakama/data/modules

EXPOSE 7349 7350 7351

# Compatible with Railway (${{Postgres.DATABASE_URL}}), Fly.io and Render.
# Automatically strips postgresql:// or postgres:// prefix for Nakama's --database.address flag.
ENTRYPOINT ["/bin/sh", "-ecx", "\
  RAW_DB=\"${NAKAMA_DB_URL:-$DATABASE_URL}\"; \
  if [ -z \"$RAW_DB\" ]; then echo 'ERROR: Set DATABASE_URL (e.g. ${{Postgres.DATABASE_URL}})'; exit 1; fi; \
  DB_ADDR=\"${RAW_DB#postgresql://}\"; \
  DB_ADDR=\"${DB_ADDR#postgres://}\"; \
  SERVER_KEY=\"${NAKAMA_SERVER_KEY:-superquiz_client_key}\"; \
  SOCK_PORT=\"${PORT:-7350}\"; \
  /nakama/nakama migrate up --database.address \"$DB_ADDR\" && \
  exec /nakama/nakama \
    --config /nakama/data/local.yml \
    --database.address \"$DB_ADDR\" \
    --socket.server_key \"$SERVER_KEY\" \
    --socket.port \"$SOCK_PORT\" \
"]
