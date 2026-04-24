#!/usr/bin/env bash
set -euo pipefail

# Repo-owned imperative bootstrap. agent-vm runs this once after compose
# has brought up the selected provider services.
#
# Inputs (env):
#   COMPOSE_PROJECT_NAME — controller-owned compose project for this repo
#   RESOURCE_OUTPUT_DIR  — write generated mocks/fixtures/logs here

: "${COMPOSE_PROJECT_NAME:?COMPOSE_PROJECT_NAME is required}"
: "${RESOURCE_OUTPUT_DIR:?RESOURCE_OUTPUT_DIR is required}"

mkdir -p "$RESOURCE_OUTPUT_DIR/unstructured"

log() {
	echo "[run-setup public] $*"
}

log "project=$COMPOSE_PROJECT_NAME output=$RESOURCE_OUTPUT_DIR"

# docker compose auto-reads COMPOSE_PROJECT_NAME from env, so no -p flag needed.

# Seed pg if it is running for this project (it may not be selected this task).
if docker compose ps pg --status running --format '{{.Name}}' 2>/dev/null | grep -q .; then
	log "seeding pg"
	docker compose exec -T pg psql -U app -d app <<'SQL'
CREATE TABLE IF NOT EXISTS readers (
	id SERIAL PRIMARY KEY,
	name TEXT NOT NULL,
	seeded_from TEXT DEFAULT 'experiments-gh-cli-repo-public'
);
INSERT INTO readers (name) VALUES
	('Alex'),
	('Blair'),
	('Casey');
SQL
	log "pg seed ok"
else
	log "pg not running in this project; skipping seed"
fi

# Warm-probe redis if it is running.
if docker compose ps redis --status running --format '{{.Name}}' 2>/dev/null | grep -q .; then
	log "probing redis"
	docker compose exec -T redis redis-cli SET smoke-probe "public:$(date -u +%s)" >/dev/null
	log "redis probe ok"
else
	log "redis not running in this project; skipping probe"
fi

printf 'run-setup completed at %s for project %s\n' \
	"$(date -u +%Y-%m-%dT%H:%M:%SZ)" "$COMPOSE_PROJECT_NAME" \
	> "$RESOURCE_OUTPUT_DIR/unstructured/run-setup.log"

log "done"
