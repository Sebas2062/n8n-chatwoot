#!/usr/bin/env bash
# Genera .env si no existe (o si tiene valores placeholder) y levanta el stack.
# Uso: ./start.sh
set -euo pipefail

if [ ! -f .env ] || grep -q "CAMBIAR_ESTO_POR\|GENERADO_POR_INSTALL_SCRIPT" .env; then
    echo "[start] Generando .env con credenciales aleatorias..."
    cp .env.example .env

    sed -i "s|CAMBIAR_ESTO_POR_PASSWORD_SEGURO|$(openssl rand -hex 24)|g" .env
    sed -i "s|CAMBIAR_ESTO_POR_PASSWORD_REDIS|$(openssl rand -hex 24)|g"  .env
    sed -i "s|GENERADO_POR_INSTALL_SCRIPT|$(openssl rand -hex 64)|g"      .env

    echo "[start] .env creado. Edita CHATWOOT_DOMAIN y N8N_DOMAIN antes de continuar."
    echo "[start] Luego vuelve a ejecutar: ./start.sh"
    exit 0
fi

echo "[start] Iniciando servicios..."
docker compose up -d

echo ""
CHATWOOT_DOMAIN=$(grep "^CHATWOOT_DOMAIN" .env | cut -d= -f2)
N8N_DOMAIN=$(grep "^N8N_DOMAIN" .env | cut -d= -f2)
echo "  Chatwoot → https://${CHATWOOT_DOMAIN}"
echo "  n8n      → https://${N8N_DOMAIN}"
echo ""
echo "  Logs: docker compose logs -f"
