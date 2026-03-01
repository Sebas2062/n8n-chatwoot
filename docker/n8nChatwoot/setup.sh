#!/usr/bin/env bash
# ═══════════════════════════════════════════════════════════════════════════════
# setup.sh — Init container para n8n + Chatwoot
#
# Se ejecuta UNA sola vez antes de que arranquen los servicios principales.
# Es idempotente: si la base de datos ya existe, no hace nada destructivo.
# ═══════════════════════════════════════════════════════════════════════════════
set -euo pipefail

log() { echo "[setup] $*"; }

# ─── Esperar a que PostgreSQL acepte conexiones ───────────────────────────────
log "Esperando conexión con PostgreSQL..."
until pg_isready -h "${POSTGRES_HOST}" -U "${POSTGRES_USERNAME}" -d "${POSTGRES_DATABASE}" -q; do
    sleep 2
done
log "PostgreSQL listo."

# ─── Preparar base de datos de Chatwoot ──────────────────────────────────────
# db:chatwoot_prepare = db:create + db:schema:load + db:seed (idempotente)
log "Preparando base de datos de Chatwoot..."
bundle exec rails db:chatwoot_prepare
log "Base de datos de Chatwoot lista."

log "Inicializacion completada. Los servicios pueden arrancar."
