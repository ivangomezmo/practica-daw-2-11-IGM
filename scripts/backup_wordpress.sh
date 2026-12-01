
#!/bin/bash

# ==================================================
# Copia de seguridad de WordPress
# Ubuntu Server 24.04 LTS
# ==================================================

set -e

echo "=========================================="
echo " CREANDO COPIA DE SEGURIDAD DE WORDPRESS"
echo "=========================================="

# Comprobar permisos de administrador
if [ "$EUID" -ne 0 ]; then
    echo "ERROR: Ejecuta este script con sudo."
    exit 1
fi

# Localizar y cargar el archivo .env
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ENV_FILE="$SCRIPT_DIR/.env"

if [ ! -f "$ENV_FILE" ]; then
    echo "ERROR: No se encuentra scripts/.env"
    exit 1
fi

source "$ENV_FILE"

# Comprobar variables obligatorias
: "${WORDPRESS_DB_NAME:?Falta WORDPRESS_DB_NAME}"
: "${WORDPRESS_DB_USER:?Falta WORDPRESS_DB_USER}"
: "${WORDPRESS_DB_PASSWORD:?Falta WORDPRESS_DB_PASSWORD}"
: "${WORDPRESS_DB_HOST:?Falta WORDPRESS_DB_HOST}"

# Comprobar contraseña
if [[ ! "$WORDPRESS_DB_PASSWORD" =~ ^[A-Za-z0-9._-]+$ ]]; then
    echo "ERROR: La contraseña contiene caracteres no permitidos."
    exit 1
fi

# Determinar la ubicación de WordPress
WP_ROOT="${WORDPRESS_ROOT:-/var/www/html}"

case "$WP_ROOT" in
    /var/www/html|/var/www/html/wordpress)
        ;;
    *)
        echo "ERROR: WORDPRESS_ROOT no tiene una ruta válida."
        exit 1
        ;;
esac

# Comprobar instalación de WordPress
if [ ! -f "$WP_ROOT/wp-config.php" ]; then
    echo "ERROR: No se encuentra wp-config.php en $WP_ROOT"
    exit 1
fi

if [ ! -d "$WP_ROOT/wp-content" ]; then
    echo "ERROR: No se encuentra el directorio wp-content."
    exit 1
fi

# Crear directorio de copia
BACKUP_DIR="/var/backups/wordpress"
DATE="$(date +%Y%m%d_%H%M%S)"
DEST="$BACKUP_DIR/$DATE"

umask 077
mkdir -p "$DEST"

# Crear archivo temporal protegido para MySQL
MYSQL_CNF="$(mktemp)"
chmod 600 "$MYSQL_CNF"

trap 'rm -f "$MYSQL_CNF"' EXIT

cat > "$MYSQL_CNF" <<EOF
[client]
user=$WORDPRESS_DB_USER
password=$WORDPRESS_DB_PASSWORD
host=$WORDPRESS_DB_HOST
EOF

echo "[1/4] Creando copia de la base de datos..."

mysqldump \
    --defaults-extra-file="$MYSQL_CNF" \
    --single-transaction \
    --quick \
    --no-tablespaces \
    "$WORDPRESS_DB_NAME" > "$DEST/wordpress.sql"

echo "[2/4] Copiando archivos de WordPress..."

tar -czf "$DEST/wp-content.tar.gz" \
    -C "$WP_ROOT" wp-content

echo "[3/4] Guardando configuración de origen..."

cp "$ENV_FILE" "$DEST/origen.env"
chmod 600 "$DEST/origen.env"

echo "$WP_ROOT" > "$DEST/origen_path.txt"

echo "[4/4] Generando sumas de comprobación..."

cd "$DEST"

sha256sum \
    wordpress.sql \
    wp-content.tar.gz \
    origen.env \
    origen_path.txt > SHA256SUMS

chmod 600 wordpress.sql wp-content.tar.gz origen.env origen_path.txt SHA256SUMS

echo "=========================================="
echo " COPIA DE SEGURIDAD COMPLETADA"
echo "=========================================="
echo "Ubicación: $DEST"
echo "WordPress: $WP_ROOT"
echo "Archivos protegidos correctamente."
