# n8n + Chatwoot con Cloudflare Tunnel

Stack de Docker Compose que despliega **n8n** (automatización de flujos) y **Chatwoot** (soporte al cliente) en un mismo servidor, expuestos públicamente via **Cloudflare Tunnel** sin necesidad de IP pública ni certificados SSL.

## Arquitectura

```
Internet → Cloudflare Tunnel → nginx (80) → chatwoot:3000
                                           → n8n:5678
```

- **PostgreSQL** (pgvector/pgvector:pg16) — base de datos compartida
- **Redis** — cola y caché compartidos
- **Chatwoot** — web + worker (Sidekiq)
- **n8n** — motor de automatización
- **nginx** — proxy inverso interno por subdominio
- **cloudflared** — túnel HTTPS hacia Cloudflare

## Requisitos previos

| Requisito | Detalle |
|-----------|---------|
| Docker + Docker Compose v2 | `docker compose version` |
| Cuenta de Cloudflare | Plan gratuito funciona |
| Dominio en Cloudflare | Con DNS gestionado por Cloudflare |
| `openssl` | Para generar credenciales |

## Configuración paso a paso

### 1. Clonar el repositorio

```bash
git clone https://github.com/Sebas2062/n8n-chatwoot.git
cd n8n-chatwoot
```

### 2. Crear el túnel en Cloudflare

1. Ve a [one.dash.cloudflare.com](https://one.dash.cloudflare.com) → **Networks** → **Tunnels**
2. Clic en **Create a tunnel** → elige **Cloudflared** → ponle un nombre (ej. `mi-servidor`)
3. Copia el **token** que aparece en la pantalla de instalación
4. En la sección **Public Hostnames** agrega dos entradas:

   | Subdominio | Servicio |
   |------------|---------|
   | `chat` | `http://nginx:80` |
   | `n8n`  | `http://nginx:80` |

   > Asegúrate de que el dominio coincida con el que tienes en Cloudflare (ej. `tudominio.com`).

> **Importante:** Si tenías registros A/AAAA para estos subdominios, elimínalos antes de guardar. Cloudflare creará registros CNAME automáticamente.

### 3. Generar el archivo `.env`

Ejecuta el script de inicio una primera vez para generar las credenciales:

```bash
chmod +x start.sh
./start.sh
```

Esto creará un `.env` con contraseñas aleatorias y saldrá pidiéndote que edites los dominios.

### 4. Editar el archivo `.env`

Abre `.env` y ajusta al menos estos valores:

```dotenv
# Tus subdominios (deben coincidir con los que configuraste en Cloudflare)
CHATWOOT_DOMAIN=chat.tudominio.com
N8N_DOMAIN=n8n.tudominio.com

# Token del túnel de Cloudflare
CLOUDFLARE_TUNNEL_TOKEN=eyJhIjoiXXXX...

# (Opcional) Zona horaria y locale
TIMEZONE=America/Bogota
DEFAULT_LOCALE=es
```

Las contraseñas (`DB_PASS`, `REDIS_PASSWORD`, `SECRET_KEY_BASE`) ya fueron generadas automáticamente.

### 5. Levantar el stack

```bash
./start.sh
```

En el primer arranque el contenedor `setup` prepara las bases de datos (puede tardar 1-2 minutos). Los demás servicios esperan a que termine.

```
Chatwoot → https://chat.tudominio.com
n8n      → https://n8n.tudominio.com
```

## Comandos útiles

```bash
# Ver logs en tiempo real
docker compose logs -f

# Ver logs de un servicio
docker compose logs -f chatwoot
docker compose logs -f n8n

# Estado de los contenedores
docker compose ps

# Detener todo
docker compose down

# Detener y eliminar volúmenes (⚠️ borra todos los datos)
docker compose down -v

# Reiniciar un servicio
docker compose restart n8n
```

## Actualizar imágenes

```bash
docker compose pull
docker compose up -d
```

## Variables de entorno

| Variable | Descripción | Valor por defecto |
|----------|-------------|-------------------|
| `CHATWOOT_DOMAIN` | Subdominio de Chatwoot | — (obligatorio) |
| `N8N_DOMAIN` | Subdominio de n8n | — (obligatorio) |
| `CLOUDFLARE_TUNNEL_TOKEN` | Token del túnel | — (obligatorio) |
| `DB_USER` | Usuario de PostgreSQL | `appuser` |
| `DB_PASS` | Contraseña de PostgreSQL | — (generada) |
| `REDIS_PASSWORD` | Contraseña de Redis | — (generada) |
| `SECRET_KEY_BASE` | Clave secreta de Chatwoot | — (generada) |
| `TIMEZONE` | Zona horaria | `America/Bogota` |
| `DEFAULT_LOCALE` | Idioma de Chatwoot | `es` |
| `ENABLE_ACCOUNT_SIGNUP` | Registro público en Chatwoot | `false` |
| `MAILER_SENDER_EMAIL` | Email remitente | `noreply@example.com` |
| `SMTP_ADDRESS` | Servidor SMTP (opcional) | — |
| `SMTP_PORT` | Puerto SMTP | `587` |
| `SMTP_USERNAME` | Usuario SMTP | — |
| `SMTP_PASSWORD` | Contraseña SMTP | — |

## Estructura del proyecto

```
.
├── docker-compose.yml        # Orquestación principal
├── start.sh                  # Script de inicio (genera .env y levanta)
├── .env.example              # Plantilla de variables
├── .gitignore                # Excluye .env y certificados
└── docker/
    └── nginx/
        └── default.conf      # Proxy inverso por subdominio
```

## Notas de seguridad

- El archivo `.env` está en `.gitignore` — **nunca lo subas al repositorio**
- El registro público en Chatwoot está deshabilitado por defecto (`ENABLE_ACCOUNT_SIGNUP=false`)
- El tráfico es HTTPS gracias al túnel de Cloudflare; nginx solo escucha en HTTP internamente
- Cambia todas las credenciales del `.env` si compartes el servidor

## Despliegue en la nube (AWS)

Para un servidor en producción se recomienda:

- **Instancia:** t3.medium (2 vCPU, 4 GB RAM)
- **SO:** Ubuntu Server 24.04 LTS
- **Disco:** 20 GiB gp3
- **Región:** sa-east-1 (São Paulo) para latencia mínima en Latinoamérica

```bash
# En la instancia nueva (Ubuntu)
sudo apt update && sudo apt install -y docker.io docker-compose-v2 git
sudo usermod -aG docker $USER
newgrp docker

git clone https://github.com/Sebas2062/n8n-chatwoot.git
cd n8n-chatwoot
chmod +x start.sh
./start.sh   # genera .env
nano .env    # edita dominios y token
./start.sh   # levanta el stack
```

> Recuerda detener la instancia cuando no la uses para evitar cargos innecesarios. Los datos persisten en los volúmenes de Docker siempre que no se elimine la instancia.
