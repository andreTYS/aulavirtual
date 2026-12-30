#!/usr/bin/env bash
# Backup diario de Aula Virtual (base de datos + archivos subidos).
#
# No requiere ninguna contraseña en este script: lee
# MYSQL_ROOT_PASSWORD directamente desde el entorno del propio
# contenedor de BD (la misma variable que ya usa docker-compose.yml).
#
# Uso en el VPS (ejecutar UNA VEZ para registrar la tarea):
#   crontab -e
#   0 3 * * * /opt/stacks/aulavirtual/scripts/backup.sh >> /var/log/aulavirtual-backup.log 2>&1
#
# Ajusta las rutas de abajo si tu stack vive en otra carpeta.

set -euo pipefail

CONTENEDOR_DB="aulavirtual-db"
UPLOADS_DIR="/opt/sites/aulavirtual.iestpbf.edu.pe/public_html/uploads"
DESTINO="/opt/backups/aulavirtual"
DIAS_RETENCION=14

mkdir -p "$DESTINO"
FECHA="$(date +%Y-%m-%d_%H%M)"

# --- Base de datos ---
ARCHIVO_DB="$DESTINO/db_${FECHA}.sql.gz"
docker exec "$CONTENEDOR_DB" sh -c 'exec mariadb-dump -uroot -p"$MYSQL_ROOT_PASSWORD" aulavirtual' | gzip > "$ARCHIVO_DB"
echo "Backup de BD guardado en $ARCHIVO_DB"

# --- Archivos subidos (no viven en la BD) ---
if [ -d "$UPLOADS_DIR" ]; then
    ARCHIVO_UPLOADS="$DESTINO/uploads_${FECHA}.tar.gz"
    tar -czf "$ARCHIVO_UPLOADS" -C "$(dirname "$UPLOADS_DIR")" "$(basename "$UPLOADS_DIR")"
    echo "Backup de uploads guardado en $ARCHIVO_UPLOADS"
fi

# --- Rotación: conserva solo los últimos N días ---
find "$DESTINO" -type f \( -name 'db_*.sql.gz' -o -name 'uploads_*.tar.gz' \) -mtime +"$DIAS_RETENCION" -delete
